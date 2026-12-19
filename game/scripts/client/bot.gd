extends Node
## A scripted player for tests and demos. It joins like any client and uses the same
## GameClient calls, so the server cannot tell it apart from a person.
## A script is a JSON list of steps, see docs/CONTENT.md and tests/bots/*.json.
## Walking always follows the position the SERVER reports, so tests measure what the server allows.

var main: Node
var args: Dictionary
var steps: Array = []
var results: Array = []
var last_result := {}       # last s_lesson_result: {lesson, ok, code}
var hold_dir := Vector2.ZERO
var _input_acc := 0.0
var _idle_cheat := Vector2.ZERO


func setup(main_node: Node, a: Dictionary) -> void:
	main = main_node
	args = a


func _ready() -> void:
	var f := FileAccess.open(args["bot"], FileAccess.READ)
	steps = JSON.parse_string(f.get_as_text())
	_run()


func _process(delta: float) -> void:
	# Keep sending the current direction like a held key would.
	_input_acc += delta
	if _input_acc >= 0.05 and Net.client != null and Net.mode != Net.Mode.NONE:
		_input_acc = 0.0
		Net.client.send_input(hold_dir)


func pos() -> Vector2:
	var c := Net.client
	if c != null and c.remote.has(c.my_id):
		return c.remote[c.my_id]["pos"]
	return Vector2.ZERO


func _check(name: String, ok: bool, detail := "") -> void:
	results.append({"name": name, "ok": ok, "detail": detail})
	print("%s %s %s" % ["PASS" if ok else "FAIL", name, detail])


func _run() -> void:
	var address: String = args.get("join", "127.0.0.1")
	for step in steps:
		var verb: String = step["do"]
		match verb:
			"join":
				await _join(address, step)
			"leave":
				hold_dir = Vector2.ZERO
				Net.stop()
				await get_tree().create_timer(0.3).timeout
			"wait":
				await get_tree().create_timer(float(step["s"])).timeout
			"walk":
				await _walk(step)
			"lesson":
				await _lesson(step["id"], step.get("at_start", false))
			"say":
				Net.client.say(step["text"])
			"emote":
				Net.client.emote(int(step["i"]))
			"hand":
				Net.client.raise_hand(step["up"])
			"finish":
				await _try_finish(step)
			"cheat":
				await _cheat(step)
			"assert_pos":
				var p := pos()
				var ok: bool = p.x >= step.get("min_x", -1e9) and p.x <= step.get("max_x", 1e9) and p.y >= step.get("min_y", -1e9) and p.y <= step.get("max_y", 1e9)
				_check(step.get("name", "position"), ok, "pos=%s" % p)
			"assert_done":
				var has: bool = Net.client.done().has(step["lesson"])
				_check(step.get("name", "done " + step["lesson"]), has == step["value"], "done=%s" % has)
			"assert_roster":
				var count := 0
				for e in Net.client.roster.values():
					count += 1
				_check(step.get("name", "roster"), count >= int(step["min"]), "players seen=%d" % count)
			"world":
				main.show_world()
				await get_tree().create_timer(0.5).timeout
			"shot":
				await get_tree().create_timer(0.3).timeout
				if main.current != null and main.current.has_method("save_screenshot"):
					main.current.save_screenshot(step["file"])
			"ui":
				if main.current != null and main.current.has_method("bot_ui"):
					main.current.bot_ui(step)
			"quit":
				break
	var out: String = args.get("bot-out", "")
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(JSON.stringify(results))
	var failed := results.filter(func(r): return not r["ok"]).size()
	Net.stop()
	get_tree().quit(1 if failed > 0 else 0)


func _join(address: String, step: Dictionary) -> void:
	var ident = main.identity
	if step.has("name"):
		ident.data["name"] = step["name"]
	ident.data["os"] = step.get("os", "linux")
	var err := Net.join(address)
	if err != OK:
		_check("join start", false, str(err))
		return
	Net.client.rejected.connect(func(r): print("rejected: ", r))
	Net.client.lesson_result.connect(func(l, ok, code): last_result = {"lesson": l, "ok": ok, "code": code})
	var t := 0.0
	var flag := [false]   # a lambda copies plain variables, so share the flag through an Array
	Net.connected.connect(func(): flag[0] = true, CONNECT_ONE_SHOT)
	while not flag[0] and t < 8.0:
		await get_tree().create_timer(0.1).timeout
		t += 0.1
	if not flag[0]:
		_check("connect", false, "timeout")
		return
	var d: Dictionary = ident.data
	Net.send_join(d["id"], d["name"], int(d["color"]), d["os"], step.get("mentor_code", ""))
	t = 0.0
	while Net.client != null and Net.client.my_id == 0 and t < 5.0:
		await get_tree().create_timer(0.1).timeout
		t += 0.1
	await get_tree().create_timer(0.3).timeout
	_check(step.get("name", "join"), Net.client != null and Net.client.my_id != 0, "id=%d pos=%s" % [Net.client.my_id if Net.client else 0, pos()])


## Walk straight towards a target (pixels or [tile_x, tile_y] with "tile": true).
func _walk(step: Dictionary) -> void:
	var target := Vector2(step["to"][0], step["to"][1])
	if step.get("tile", true):
		target = WorldMap.cell_center(Vector2i(step["to"][0], step["to"][1]))
	var timeout: float = step.get("timeout", 20.0)
	var t := 0.0
	var last_pos := pos()
	var still := 0.0
	var reached := false
	while t < timeout:
		var p := pos()
		if p.distance_to(target) < 12.0:
			reached = true
			break
		hold_dir = (target - p).normalized()
		await get_tree().create_timer(0.05).timeout
		t += 0.05
		if p.distance_to(last_pos) < 0.5:
			still += 0.05
			if still > 1.2:
				break   # pushed against a wall or a gate
		else:
			still = 0.0
			last_pos = p
	hold_dir = Vector2.ZERO
	await get_tree().create_timer(0.15).timeout
	if step.has("expect"):
		_check(step.get("name", "walk"), reached == (step["expect"] == "reach"), "reached=%s pos=%s" % [reached, pos()])


## Does a whole lesson the honest way: ticks the steps, passes the challenge, finishes.
func _lesson(id: String, _unused := false) -> void:
	var l: Dictionary = Content.lessons[id]
	var c := Net.client
	var tile: Array = Content.placement(l["at"])["tile"]
	await _walk({"to": [tile[0], tile[1] + 1], "tile": true, "timeout": 40.0})
	for i in int(l.get("steps", 0)):
		c.set_step(id, i, true)
		await get_tree().create_timer(0.08).timeout
	var ch: Dictionary = l.get("challenge", {})
	match ch.get("type", "none"):
		"quiz":
			c.submit(id, ch["questions"].map(func(q): return q["answer"]))
		"order":
			var ans: Array = []
			for i in int(ch["count"]):
				ans.append(i)
			c.submit(id, ans)
		"terminal":
			c.submit(id, ch["commands"].map(func(cmd): return cmd["sample"]))
		"collect":
			for part in ch["parts"]:
				await _walk({"to": part["at"], "tile": true, "timeout": 30.0})
				c.pickup("part", "%s:%s" % [id, part["id"]])
				await get_tree().create_timer(0.2).timeout
	await _walk({"to": [tile[0], tile[1] + 1], "tile": true, "timeout": 40.0})
	await get_tree().create_timer(0.3).timeout
	c.finish(id)
	await get_tree().create_timer(0.4).timeout
	_check("lesson " + id, c.done().has(id), "result=%s" % last_result)


func _try_finish(step: Dictionary) -> void:
	last_result = {}
	Net.client.finish(step["lesson"])
	await get_tree().create_timer(0.5).timeout
	var done: bool = Net.client.done().has(step["lesson"])
	_check(step.get("name", "finish " + step["lesson"]), done == step["expect_done"], "result=%s" % last_result)


func _cheat(step: Dictionary) -> void:
	var c := Net.client
	match step["what"]:
		"huge_input":
			# Ask for a hundred times the normal speed for one second.
			var start := pos()
			hold_dir = Vector2(step.get("x", 100.0), step.get("y", 0.0))
			await get_tree().create_timer(1.0).timeout
			hold_dir = Vector2.ZERO
			var moved := pos().distance_to(start)
			_check("speed limit holds", moved <= WorldMap.SPEED * 1.4, "moved %.0f px in 1 s" % moved)
		"far_pickup":
			var before: int = c.state["fireflies"].size()
			c.pickup(step["kind"], str(step["key"]))
			await get_tree().create_timer(0.4).timeout
			_check("far pickup refused", c.state["fireflies"].size() == before, "fireflies=%d" % c.state["fireflies"].size())
		"set_step":
			c.set_step(step["lesson"], 0, true)
			await get_tree().create_timer(0.4).timeout
			var ticked: Array = c.state["steps"].get(step["lesson"], [])
			_check("locked lesson step refused", ticked.is_empty(), "steps=%s" % [ticked])
		"hint_other":
			c.send_hint(int(step["target"]), step["lesson"], 0)
