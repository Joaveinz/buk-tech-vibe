extends Node2D
## The playable world on this computer: ground, animals, gates, pickups and every player.
## It predicts my own movement with the same rules the server uses (WorldMap.step),
## and treats the server's position as the truth if the two ever disagree.

const Avatar := preload("res://scripts/world/avatar.gd")
const AnimalNode := preload("res://scripts/world/animal_node.gd")
const GateNode := preload("res://scripts/world/gate_node.gd")
const PickupNode := preload("res://scripts/world/pickup_node.gd")
const GroveTree := preload("res://scripts/world/grove_tree.gd")
const Hud := preload("res://scripts/ui/hud.gd")

const TALK_RANGE := 110.0
const PICKUP_RANGE := 40.0
const GATE_HINT_RANGE := 90.0

var main: Node
var client: GameClient
var map: WorldMap
var ground: TileMapLayer
var entities: Node2D
var camera: Camera2D
var hud: Hud
var grove: Node2D
var avatars: Dictionary = {}      # peer id -> Avatar
var animals: Dictionary = {}      # placement id -> AnimalNode
var gate_nodes: Array = []
var pickups: Dictionary = {}      # "firefly:3" -> PickupNode
var my_pos := Vector2.ZERO
var click_target := Vector2.ZERO
var has_click_target := false
var bot_driven := false           # a bot script supplies the movement, not the keyboard
var _last_dir := Vector2.ZERO
var _still_time := 0.0
var _send_timer := 0.0
var _pending_pickups: Dictionary = {}
var _area := ""
var _t := 0.0
var _web_timer := 0.0
var _state_seen := false   # first state is the welcome; do not play pickup sounds for old progress
var _step_timer := 0.0
var _last_step_pos := Vector2.ZERO


func _ready() -> void:
	client = Net.client
	bot_driven = main != null and main.args.has("bot")
	map = WorldMap.new(Content.world, Content.lessons)
	_build_ground()
	entities = Node2D.new()
	entities.y_sort_enabled = true
	add_child(entities)
	_build_gates()
	_build_animals()
	_build_pickups()
	grove = GroveTree.new()
	grove.position = map.grove_tree
	entities.add_child(grove)
	camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 9.0
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = map.size.x * WorldMap.TILE
	camera.limit_bottom = map.size.y * WorldMap.TILE
	add_child(camera)
	my_pos = client.spawn_pos
	camera.global_position = my_pos
	hud = Hud.new()
	hud.setup(self)
	add_child(hud)
	client.roster_changed.connect(_on_roster)
	client.snapshot_received.connect(_on_snapshot)
	client.state_changed.connect(_on_state)
	client.chat_received.connect(_on_chat)
	client.emote_received.connect(_on_emote)
	client.hint_received.connect(func(_f, _l, _i): Sfx.play("hint"))
	client.lesson_result.connect(_on_lesson_result)
	Net.disconnected.connect(_on_disconnected)
	_on_roster()
	_on_state()


func _exit_tree() -> void:
	if Net.disconnected.is_connected(_on_disconnected):
		Net.disconnected.disconnect(_on_disconnected)


# ------------------------------------------------------------------ building

func _build_ground() -> void:
	ground = TileMapLayer.new()
	ground.tile_set = TileArt.make_tileset()
	for y in map.size.y:
		for x in map.size.x:
			var t := map.cell_type(Vector2i(x, y))
			ground.set_cell(Vector2i(x, y), 0, Vector2i(TileArt.column_for(t, x, y), 0))
	add_child(ground)


func _build_gates() -> void:
	for g in map.gates:
		var node := GateNode.new()
		node.setup(g)
		add_child(node)
		move_child(node, entities.get_index())   # under the players, so people walk over and through obstacles
		gate_nodes.append(node)


func _build_animals() -> void:
	for p in map.placements.values():
		var node := AnimalNode.new()
		node.setup(p)
		entities.add_child(node)
		animals[p["id"]] = node


func _build_pickups() -> void:
	for i in map.fireflies.size():
		_add_pickup("firefly", str(i), map.fireflies[i], "")
	for i in map.acorns.size():
		_add_pickup("acorn", str(i), map.acorns[i], "")
	for id in Content.lesson_order:
		var ch: Dictionary = Content.lessons[id].get("challenge", {})
		if ch.get("type", "") != "collect":
			continue
		for part in ch["parts"]:
			var label: String = Content.lesson_text(id).get("challenge", {}).get("parts", {}).get(part["id"], {}).get("label", "")
			_add_pickup("part", "%s:%s" % [id, part["id"]], WorldMap.cell_center(Vector2i(part["at"][0], part["at"][1])), label)


func _add_pickup(kind: String, key: String, pos: Vector2, label: String) -> void:
	var n := PickupNode.new()
	n.kind = kind
	n.key = key
	n.label = label
	n.position = pos
	add_child(n)
	pickups["%s:%s" % [kind, key]] = n


# ------------------------------------------------------------------ per frame

func _read_dir() -> Vector2:
	if bot_driven or hud.blocks_input():
		return Vector2.ZERO
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")


func _physics_process(delta: float) -> void:
	_t += delta
	var dir := _read_dir()
	if dir != Vector2.ZERO:
		has_click_target = false
	elif has_click_target and not bot_driven and not hud.blocks_input():
		var d := click_target - my_pos
		if d.length() < 8.0:
			has_click_target = false
		else:
			dir = d.normalized()
	if bot_driven:
		_follow_server()
	else:
		my_pos = map.step(my_pos, dir, delta, client.done(), client.is_mentor)
		_reconcile()
		_send_timer += delta
		if dir != _last_dir or _send_timer >= 0.2:
			client.send_input(dir)
			_last_dir = dir
			_send_timer = 0.0
	if avatars.has(client.my_id):
		var me: Node2D = avatars[client.my_id]
		me.position = my_pos
		me.moving = dir != Vector2.ZERO or (bot_driven and client.remote.has(client.my_id) and client.remote[client.my_id]["dir"] != Vector2.ZERO)
		if dir.x != 0.0:
			me.facing = 1 if dir.x > 0 else -1
	_step_timer -= delta
	if _step_timer <= 0.0 and my_pos.distance_to(_last_step_pos) > 1.0:
		Sfx.play("step", randf_range(0.8, 1.2))
		_step_timer = 0.3
	_last_step_pos = my_pos
	_update_effects()
	camera.position = my_pos
	_update_nearby()
	_publish_for_tests(delta)
	queue_redraw()


## Browser builds publish a small read-only status object so automated tests can see what happened.
func _publish_for_tests(delta: float) -> void:
	if not Web.available():
		return
	_web_timer += delta
	if _web_timer < 0.25:
		return
	_web_timer = 0.0
	var server_pos := Vector2.ZERO
	if client.remote.has(client.my_id):
		server_pos = client.remote[client.my_id]["pos"]
	Web.publish({"id": client.my_id, "x": my_pos.x, "y": my_pos.y, "server_x": server_pos.x, "server_y": server_pos.y,
		"done": client.done().keys(), "players": client.roster.size(), "area": map.area_at(my_pos),
		"names": client.roster.values().map(func(e): return e["name"]), "lesson_open": hud.lesson_open()})


func _follow_server() -> void:
	if client.remote.has(client.my_id):
		my_pos = client.remote[client.my_id]["pos"]


func _reconcile() -> void:
	if not client.remote.has(client.my_id):
		return
	# The server's position reaches me late, sometimes by more than a second on a slow link, so while
	# a key is held it can look far BEHIND me even though nothing is wrong. Correcting then made the
	# player jump back again and again. So: never correct while moving unless the gap is enormous
	# (a real teleport), and when I stop, glide to the server's position (it always wins).
	var sp: Vector2 = client.remote[client.my_id]["pos"]
	var gap := my_pos.distance_to(sp)
	var moving: bool = _last_dir != Vector2.ZERO
	if gap > 900.0:
		my_pos = sp
	elif not moving:
		_still_time += get_physics_process_delta_time()
		# Wait a moment after stopping so the server has caught up with my last steps.
		if _still_time > 0.6 and gap > 4.0:
			my_pos = my_pos.lerp(sp, 0.12) if gap < 80.0 else sp
	else:
		_still_time = 0.0


## While a player stands inside an obstacle they may pass, their avatar shows the skill.
func _update_effects() -> void:
	for id in avatars:
		var a: Node2D = avatars[id]
		var done_set: Dictionary = client.done()
		if id != client.my_id:
			done_set = {}
			for lid in client.roster.get(id, {}).get("done", []):
				done_set[lid] = true
		a.effect = ""
		for i in map.gates.size():
			var r: Rect2i = map.gates[i]["rect"]
			var px := Rect2(r.position * WorldMap.TILE, r.size * WorldMap.TILE).grow(6)
			if px.has_point(a.position) and map.gate_open(i, done_set):
				a.effect = map.gates[i]["kind"]


func _update_nearby() -> void:
	var near_animal := ""
	var best := TALK_RANGE
	for id in animals:
		var d: float = my_pos.distance_to(animals[id].position)
		animals[id].highlight = false
		animals[id].facing = 1 if my_pos.x >= animals[id].position.x else -1
		if d < best:
			best = d
			near_animal = id
	if near_animal != "":
		animals[near_animal].highlight = not hud.lesson_open()
	hud.set_near_animal(near_animal)
	var near_gate := -1
	for i in map.gates.size():
		var r: Rect2i = map.gates[i]["rect"]
		var px := Rect2(r.position * WorldMap.TILE, r.size * WorldMap.TILE).grow(GATE_HINT_RANGE)
		if px.has_point(my_pos) and not map.gate_open(i, client.done()):
			near_gate = i
	hud.set_near_gate(near_gate)
	var area := map.area_at(my_pos)
	if area != "" and area != _area:
		_area = area
		hud.show_area(area)
	for key in pickups:
		var p: Node2D = pickups[key]
		# Ask again after a second if the server said no (its view of my position can lag behind mine).
		var asked: float = _pending_pickups.get(key, -10.0)
		if p.visible and not p.collected and _t - asked > 1.0 and my_pos.distance_to(p.position) < PICKUP_RANGE:
			_pending_pickups[key] = _t
			client.pickup(p.kind, p.key)


func _draw() -> void:
	# a golden arrow around me pointing to the next thing to do
	var target := hud.compass_target() if hud != null else Vector2.ZERO
	if target == Vector2.ZERO or my_pos.distance_to(target) < 220.0:
		return
	var dir := (target - my_pos).normalized()
	var base := my_pos + dir * 84.0 + Vector2(0, -20)
	var side := dir.orthogonal()
	var pts := PackedVector2Array([base + dir * 14.0, base - dir * 8.0 + side * 10.0, base - dir * 8.0 - side * 10.0])
	Art.shape(self, pts, Color(1, 0.82, 0.25, 0.9 + 0.1 * sin(_t * 6.0)), 2.5)


# ------------------------------------------------------------------ input

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and hud.chat_input.has_focus():
		hud.chat_input.release_focus()   # clicking the world leaves the chat box
	if hud.blocks_input():
		return
	if event.is_action_pressed("interact"):
		hud.interact()
	elif event.is_action_pressed("hand"):
		hud.toggle_hand()
	elif event.is_action_pressed("cycle_hat"):
		hud.cycle_hat()
	elif event.is_action_pressed("mute"):
		hud.toggle_sound()
	elif event.is_action_pressed("glossary"):
		hud.toggle_glossary()
	elif event.is_action_pressed("chat"):
		hud.focus_chat()
	for i in 6:
		if event.is_action_pressed("emote_%d" % (i + 1)):
			client.emote(i)
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_click(get_global_mouse_position())
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera.zoom = (camera.zoom * 1.1).clamp(Vector2(0.7, 0.7), Vector2(1.6, 1.6))
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera.zoom = (camera.zoom / 1.1).clamp(Vector2(0.7, 0.7), Vector2(1.6, 1.6))


func _click(at: Vector2) -> void:
	for id in animals:
		if at.distance_to(animals[id].position - Vector2(0, 30)) < 40.0:
			if my_pos.distance_to(animals[id].position) <= TALK_RANGE:
				hud.open_for_placement(id)
				return
			click_target = animals[id].position
			has_click_target = true
			return
	click_target = at
	has_click_target = true


# ------------------------------------------------------------------ network events

func _on_roster() -> void:
	if avatars.size() > 0 and client.roster.size() > avatars.size():
		Sfx.play("join")
	for id in client.roster:
		var e: Dictionary = client.roster[id]
		var a: Node2D = avatars.get(id)
		if a == null:
			a = Avatar.new()
			a.peer = id
			a.is_me = id == client.my_id
			a.position = my_pos if a.is_me else (client.remote[id]["pos"] if client.remote.has(id) else map.spawn)
			a.target = a.position
			entities.add_child(a)
			avatars[id] = a
		a.display_name = e["name"]
		a.color = e["color"]
		a.hat = e["hat"]
		a.finished = e["finished"]
		a.hand = e["hand"]
		a.mentor = e["mentor"]
	for id in avatars.keys():
		if not client.roster.has(id):
			avatars[id].queue_free()
			avatars.erase(id)
	grove.blossoms = int(client.team.get("blossoms", 0))
	grove.lanterns = int(client.team.get("lanterns", 0))


func _on_snapshot() -> void:
	for id in client.remote:
		if avatars.has(id) and id != client.my_id:
			avatars[id].target = client.remote[id]["pos"]


func _on_lesson_result(_lesson: String, ok: bool, _code: String) -> void:
	if ok:
		Sfx.play("fanfare")


func _on_state() -> void:
	var done := client.done()
	for i in gate_nodes.size():
		var open := map.gate_open(i, done)
		if open and not gate_nodes[i].is_open and _state_seen:
			Sfx.play("gate")
			var gt: Dictionary = Content.t_world.get("gates", {}).get(map.gates[i]["id"], {})
			hud.toast(Content.ui("skill_gained", [gt.get("skill", "?"), gt.get("name", "")]), UiKit.ACCENT)
		gate_nodes[i].set_open(open)
	var st := client.state
	for key in pickups:
		var p: Node2D = pickups[key]
		var got := false
		var visible_now := true
		match p.kind:
			"firefly":
				got = int(p.key) in st.get("fireflies", [])
			"acorn":
				got = int(p.key) in st.get("acorns", [])
			"part":
				var bits: PackedStringArray = p.key.split(":")
				got = bits[1] in st.get("parts", {}).get(bits[0], [])
				for r in Content.lessons[bits[0]].get("requires", []):
					if not done.has(r):
						visible_now = false
		if got and not p.collected and _state_seen:
			Sfx.play("part" if p.kind == "part" else "pickup")
		p.collected = got
		p.visible = visible_now and not got
		if got:
			_pending_pickups.erase(key)
	for id in animals:
		animals[id].marker = _marker_for(id)
	_state_seen = true


func _marker_for(placement_id: String) -> String:
	for lid in Content.lesson_order:
		if Content.lessons[lid]["at"] != placement_id:
			continue
		if client.done().has(lid):
			return "done"
		for r in Content.lessons[lid].get("requires", []):
			if not client.done().has(r):
				return "locked"
		var started: bool = not client.state.get("steps", {}).get(lid, []).is_empty() or not client.state.get("parts", {}).get(lid, []).is_empty()
		return "doing" if started else "new"
	return ""


func _on_chat(peer: int, text: String) -> void:
	if peer != client.my_id:
		Sfx.play("chat")
	if avatars.has(peer):
		avatars[peer].say(text)


func _on_emote(peer: int, index: int) -> void:
	Sfx.play("pop", 1.0 + index * 0.06)
	if avatars.has(peer):
		avatars[peer].do_emote(index)


func _on_disconnected() -> void:
	hud.toast(Content.ui("lost_connection"), UiKit.BAD)
	await get_tree().create_timer(2.0).timeout
	Net.stop()
	if main != null:
		main.show_title()


func save_screenshot(file: String) -> void:
	get_viewport().get_texture().get_image().save_png(file)


## Lets a bot script open dialogs for screenshots and tests.
func bot_ui(step: Dictionary) -> void:
	hud.bot_ui(step)
