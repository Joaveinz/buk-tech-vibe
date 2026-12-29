extends Node
## Run all tests:  godot --headless --path game res://tests/run_tests.tscn
## Parts: data checks, rule checks on the world and the server, and a live test where real
## server and bot processes talk over WebSocket. Exit code 0 only if everything passed.

const PORT := 19300
var failures := 0
var checks := 0
var tmp := ""
var godot := ""
var project := ""


func _ready() -> void:
	godot = OS.get_executable_path()
	project = ProjectSettings.globalize_path("res://")
	tmp = OS.get_environment("TEST_TMP")
	if tmp == "":
		tmp = "/tmp/opencode/game-tests"
	DirAccess.make_dir_recursive_absolute(tmp)
	_main()


func _main() -> void:
	var only: String = OS.get_environment("TEST_ONLY")
	if only == "" or only == "data":
		_test_data()
	if only == "" or only == "rules":
		_test_world_rules()
		_test_snapshot()
		_test_drawing()
		_test_activation()
		await _test_molly()
		_test_server_rules()
	if only == "" or only == "live":
		await _test_live()
	print("\n%d checks, %d failed" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)


func ok(cond: bool, name: String, detail := "") -> void:
	checks += 1
	if not cond:
		failures += 1
	print("%s %s %s" % ["PASS" if cond else "FAIL", name, detail if not cond else ""])


# ---------------------------------------------------------------- data

func _test_data() -> void:
	print("\n== data ==")
	var problems: Array = Content.validate()
	ok(problems.is_empty(), "structure files agree with each other", str(problems))
	for lang in Content.available_languages():
		var lp: Array = Content.validate_language(lang)
		ok(lp.is_empty(), "language '%s' is complete" % lang, str(lp))
	ok(Content.main_lessons().size() == 11, "main chain has 11 lessons", str(Content.main_lessons().size()))
	var animals := {}
	for p in Content.world["placements"]:
		animals[p["animal"]] = true
	ok(animals.size() >= 9, "at least 9 different species", str(animals.size()))
	# Every lesson can be finished: walk the chain, opening gates as lessons are done.
	var world := WorldMap.new(Content.world, Content.lessons)
	var done := {}
	var progress := true
	while progress:
		progress = false
		var seen := world.reachable(done)
		for id in Content.available_lessons(done):
			var tile: Array = Content.placement(Content.lessons[id]["at"])["tile"]
			if seen.has(Vector2i(tile[0], tile[1])):
				done[id] = true
				progress = true
	ok(done.size() == Content.lesson_order.size(), "every lesson is reachable by walking", "done %d of %d" % [done.size(), Content.lesson_order.size()])
	# Every pickup is reachable in the final state.
	var everything := world.reachable(done)
	var unreachable := 0
	for list in [world.fireflies, world.acorns]:
		for p in list:
			if not everything.has(WorldMap.to_cell(p)):
				unreachable += 1
	for l in Content.lessons.values():
		for part in l.get("challenge", {}).get("parts", []):
			if not everything.has(Vector2i(part["at"][0], part["at"][1])):
				unreachable += 1
	ok(unreachable == 0, "all pickups are reachable", str(unreachable))
	ok(world.fireflies.size() == int(Content.world["firefly_count"]), "all fireflies placed", str(world.fireflies.size()))


# ---------------------------------------------------------------- world rules

func _test_world_rules() -> void:
	print("\n== world rules ==")
	var world := WorldMap.new(Content.world, Content.lessons)
	var gi := -1
	for i in world.gates.size():
		if world.gates[i]["id"] == "fog":
			gi = i
	var gate_rect: Rect2i = world.gates[gi]["rect"]
	var west := Vector2((gate_rect.position.x - 1) * 32 + 16, (gate_rect.position.y + 1) * 32 + 16)
	# Walk east for 10 seconds with and without the lesson.
	var p := west
	for i in 600:
		p = world.step(p, Vector2.RIGHT, 1.0 / 60.0, {})
	ok(p.x < gate_rect.position.x * 32, "closed gate stops a player without the lesson", "x=%.0f" % p.x)
	p = west
	for i in 600:
		p = world.step(p, Vector2.RIGHT, 1.0 / 60.0, {"opencode": true})
	ok(p.x > gate_rect.end.x * 32, "open gate lets a player with the lesson through", "x=%.0f" % p.x)
	ok(not world.is_legal(Vector2(1169, 1040), {}), "a position behind a closed gate is not legal")
	ok(world.is_legal(Vector2(1169, 1040), {"opencode": true}), "the same position is legal with the lesson")
	var walls := Vector2(5 * 32, 5 * 32)
	ok(not world.is_legal(walls, {}), "forest is not standing room")
	var q := world.step(world.spawn, Vector2(1000, 0), 0.016, {})
	ok(q.distance_to(world.spawn) <= WorldMap.SPEED * 0.016 + 0.01, "huge direction vectors are clamped")
	var fast := world.spawn
	for i in 60:
		fast = world.step(fast, Vector2(1000, 0), 1.0 / 60.0, {})
	ok(fast.x - world.spawn.x <= WorldMap.SPEED * 1.01, "one second of movement never exceeds the speed limit")
	var all_gates_locked := true
	for i in world.gates.size():
		if world.gate_open(i, {}):
			all_gates_locked = false
	ok(all_gates_locked, "every gate is closed for a new player")


func _test_snapshot() -> void:
	print("\n== Snapshot ==")
	var sent := [[2147483600, Vector2(1846.8, 1040.0), Vector2(1, -1)], [7, Vector2(0, 0), Vector2.ZERO]]
	var data := Snapshot.pack(sent)
	var got := Snapshot.unpack(data)
	ok(data.size() == 20 and got.size() == 2, "ten bytes per player")
	ok(got[0][0] == 2147483600 and got[0][1].distance_to(sent[0][1]) < 0.2 and got[0][2].is_equal_approx(Vector2(1, -1)), "a player survives packing")


func _test_drawing() -> void:
	var node := Node2D.new()
	add_child(node)
	var bounds := Rect2(-50, -40, 100, 80)
	node.position = Vector2(-30, 100)
	ok(Art.in_view(node, bounds), "partially visible artwork still animates")
	node.position.x = -60
	ok(not Art.in_view(node, bounds), "offscreen artwork skips redraw")
	node.scale = Vector2(2, 2)
	ok(Art.in_view(node, bounds), "scaled artwork resumes redraw on entering the view")
	node.hide()
	ok(not Art.in_view(node, bounds), "hidden pickups skip redraw")
	node.free()
	var shape := Art.ellipse(Vector2(10, 20), 4, 2, 8)
	Art.ellipse(Vector2.ZERO, 1, 1, 8)
	ok(shape.size() == 8 and shape[0].is_equal_approx(Vector2(14, 20)) and shape[2].is_equal_approx(Vector2(10, 22)), "cached circles preserve ellipse size and position")


# ---------------------------------------------------------------- server rules without a network

class Outbox extends RefCounted:
	var sent: Array = []
	func collect(peer: int, method: String, args: Array) -> void:
		sent.append([peer, method, args])
	func last(method: String) -> Array:
		for i in range(sent.size() - 1, -1, -1):
			if sent[i][1] == method:
				return sent[i]
		return []


func _make_server(save: String) -> Array:
	var s := GameServer.new()
	s.setup(save, "secretword")
	var box := Outbox.new()
	s.sender = Callable(box, "collect")
	s.kicker = func(_p): pass
	return [s, box]


func _join(s: GameServer, peer: int, pid: String, code := "") -> void:
	s.on_peer_connected(peer)
	s.on_join(peer, pid, "Tester%d" % peer, 1, "linux", code, GameServer.PROTOCOL)


func _test_activation() -> void:
	var url := "https://cards.example.org"
	ok(Web.activation_url(url + "/") == url, "HTTPS activation address")
	ok(Web.activation_url(url + "/activate/") == url + "/activate", "activation address with a path")
	for value in ["http://192.168.1.10:9182", "file:///tmp", url + "?code=abc", url + "/../admin", "https://a@b.io", 7]:
		ok(Web.activation_url(value).is_empty(), "unsafe activation address rejected")


class LessonClient extends GameClient:
	var requested := ""
	func finish(lesson: String) -> void:
		requested = lesson


func _button(body: Control, text: String) -> Button:
	for b in body.find_children("*", "Button", true, false):
		if b.text == text:
			return b
	return null


func _test_molly() -> void:
	print("\n== Molly's lesson ==")
	var world := preload("res://scripts/world/world.gd").new()
	var client := LessonClient.new()
	world.client = client
	world.map = WorldMap.new(Content.world, Content.lessons)
	client.state = {"activation_url": "https://cards.example.org/activate", "steps": {},
		"done": {}, "parts": {"openfolder": ["config"]}}
	for id in Content.main_lessons():
		if id == "openfolder":
			break
		client.state.done[id] = true
	var hud := preload("res://scripts/ui/hud.gd").new()
	hud.setup(world)
	add_child(hud)
	var panel = hud.lesson_panel
	var t := Content.lesson_text("openfolder")
	var molly: Vector2 = world.map.placements["molly"]["pos"]
	panel.open("openfolder")
	ok(panel.page == 0 and hud.compass_target() == molly, "an early scroll doesn't skip Molly")
	panel.show_page(1)
	ok(hud.quest_sub.text.contains("1/3") and hud.compass_target() == WorldMap.cell_center(Vector2i(70, 58)), "track remaining scrolls")
	panel.close()
	panel.open("openfolder")
	ok(panel.page == 1, "resume the checklist after meeting Molly even before ticking a step")
	ok(_button(panel.body, t.activate) == null, "card stays hidden until the project is open")
	var confirmation := "[  ] " + Content.step_text("openfolder", 4, "windows")
	ok(_button(panel.body, confirmation).disabled, "open the project before confirming activation")
	var save := tmp + "/activation.json"
	var store := ProgressStore.new(save)
	store.get_or_create("test").steps.openfolder = [0, 1, 2]
	ok(store.save_file(), "save project steps")
	client.state.steps = ProgressStore.new(save).records["test"].steps
	client.state_changed.emit()
	for i in 4:
		await get_tree().process_frame
	var card := _button(panel.body, t.activate)
	ok(card != null and panel.scroll.get_global_rect().encloses(card.get_global_rect()), "card visible without scrolling after restoring step three")
	var action := _button(panel.body, t.challenge.action)
	ok(action != null and panel.scroll.get_global_rect().encloses(action.get_global_rect()), "scroll challenge fits below the card")
	client.state.activation_url = ""
	client.state_changed.emit()
	ok(_button(panel.body, t.activate) == null and not _button(panel.body, confirmation).disabled, "mentor can supply a missing activation link")
	ok(panel.body.get_children().any(func(c): return c is Label and c.text == t.card_mentor), "show mentor instructions without a link")
	panel.close()
	client.state.parts.openfolder.append_array(["agents", "docs"])
	client.state_changed.emit()
	ok(hud.compass_target() == molly and hud.quest_sub.text == Content.ui("return_to", ["Molly"]), "return to Molly after all scrolls")
	panel.open("openfolder")
	ok(panel.page == 1 and _button(panel.body, t.challenge.action) == null and client.requested == "", "no more scrolls needed")
	client.state.steps.openfolder.append(3)
	client.state_changed.emit()
	ok(client.requested == "", "four saved steps and all scrolls still require a camp card")
	client.state.steps.openfolder.append(4)
	client.state_changed.emit()
	ok(client.requested == "openfolder", "finish after confirming card activation")
	client.state.done.openfolder = true
	client.state_changed.emit()
	client.lesson_result.emit("openfolder", true, "")
	await get_tree().process_frame
	ok(panel.body.get_child(0).text == Content.ui("lesson_done") and panel.scroll.scroll_vertical == 0, "reward appears first")
	ok(hud.compass_target() == world.map.placements["gus"]["pos"], "guide the player to Gus")
	_button(panel.body, Content.ui("review")).pressed.emit()
	ok(_button(panel.body, t.challenge.action) == null, "review never sends players after collected scrolls")
	hud.free()
	client.free()
	world.free()


func _test_server_rules() -> void:
	print("\n== server rules ==")
	var save := tmp + "/rules.json"
	DirAccess.remove_absolute(save)
	var made := _make_server(save)
	var s: GameServer = made[0]
	var box: Outbox = made[1]
	_join(s, 2, "playeraaaaaaaa01")
	_join(s, 3, "playerbbbbbbbb02")
	var a: GameServer.Player = s.players[2]
	var b: GameServer.Player = s.players[3]
	s.activation_url = "https://cards.example.org"
	ok(s.public_state(a)["activation_url"] == s.activation_url and not a.rec.has("activation_url"), "activation link stays out of saves")
	ok(a.pos == s.world.spawn, "new player spawns at the nest")
	# Without finishing welcome, opencode is locked.
	a.pos = s.world.placements["ember_nest"]["pos"]
	s.on_set_step(2, "opencode", 0, true)
	ok(a.rec["steps"].get("opencode", []).is_empty(), "cannot tick a step of a locked lesson")
	s.on_finish(2, "opencode")
	ok(not a.rec["done"].has("opencode"), "cannot finish a locked lesson")
	# Too far from the animal.
	a.pos = s.world.spawn + Vector2(0, 600)
	s.on_finish(2, "welcome")
	ok(not a.rec["done"].has("welcome"), "cannot finish while far from the animal")
	# Challenge must really be passed.
	a.pos = s.world.placements["ghostbird_nest"]["pos"]
	s.on_finish(2, "welcome")
	ok(not a.rec["done"].has("welcome"), "cannot finish a collect lesson without its parts")
	for part in Content.lessons["welcome"]["challenge"]["parts"]:
		var saved := a.pos
		a.pos = WorldMap.cell_center(Vector2i(part["at"][0], part["at"][1]))
		s.on_pickup(2, "part", "welcome:" + part["id"])
		a.pos = saved
	s.on_finish(2, "welcome")
	ok(a.rec["done"].has("welcome"), "welcome finishes once the parts are collected")
	ok(not b.rec["done"].has("welcome"), "player B is untouched by player A's progress")
	# Quiz with wrong then right answers.
	a.pos = s.world.placements["ember_nest"]["pos"]
	for i in 5:
		s.on_set_step(2, "opencode", i, true)
	s.on_finish(2, "opencode")
	ok(not a.rec["done"].has("opencode"), "cannot finish a quiz lesson without passing the quiz")
	s.on_submit(2, "opencode", [0, 0])
	ok(not a.rec["challenge_ok"].has("opencode"), "wrong quiz answers are refused")
	s.on_submit(2, "opencode", [1, 0])
	s.on_finish(2, "opencode")
	ok(a.rec["done"].has("opencode"), "right quiz answers finish the lesson")
	# Terminal commands.
	ok(s._command_matches("git   clone https://github.com/Joaveinz/buk-tech-vibe.git", Content.lessons["clone"]["challenge"]["commands"][0]["accept"]), "terminal accepts the clone command (extra spaces fine)")
	ok(s._command_matches("GIT Clone HTTPS://GitHub.com/joaveinz/BUK-tech-vibe.git", Content.lessons["clone"]["challenge"]["commands"][0]["accept"]), "terminal ignores upper and lower case")
	ok(not s._command_matches("git clone https://evil.example/x.git", Content.lessons["clone"]["challenge"]["commands"][0]["accept"]), "terminal refuses another address")
	# Unticking is allowed.
	s.on_set_step(2, "opencode", 0, false)
	ok(0 not in a.rec["steps"]["opencode"] and a.rec["done"].has("opencode"), "a step can be unticked without losing the finished lesson")
	# Fireflies must be close.
	s.on_pickup(3, "firefly", "0")
	ok(b.rec["fireflies"].is_empty(), "far pickups are refused")
	b.pos = s.world.fireflies[0]
	s.on_pickup(3, "firefly", "0")
	ok(b.rec["fireflies"] == [0], "near pickups are accepted")
	# Chat: clean, length limited, rate limited.
	box.sent.clear()
	s.on_chat(2, "Hello\nthere " + "x".repeat(200))
	var chat := box.last("s_chat")
	ok(chat.size() > 0 and chat[2][1].length() <= GameServer.MAX_CHAT and "\n" not in chat[2][1], "chat is cleaned and limited to %d characters" % GameServer.MAX_CHAT)
	box.sent.clear()
	for i in 10:
		s.on_chat(2, "spam")
	ok(box.sent.filter(func(m): return m[1] == "s_chat").size() <= 4, "chat is rate limited")
	# Hints: only from someone who finished the lesson, only to a raised hand.
	box.sent.clear()
	s.on_hint(3, 2, "welcome", 0)
	ok(box.last("s_hint").is_empty(), "a hint from someone who has not finished the lesson is refused")
	s.on_hand(2, true)
	s.on_hint(3, 2, "welcome", 0)
	ok(box.last("s_hint").is_empty(), "B cannot send hints for a lesson B has not finished")
	s.on_hand(3, true)
	s.on_hint(2, 3, "welcome", 0)
	ok(not box.last("s_hint").is_empty() and not b.rec["done"].has("welcome"), "a hint is delivered and changes nothing in B's progress")
	# Mentor code.
	_join(s, 4, "mentorcccccccc03", "wrong")
	ok(not s.players[4].mentor, "a wrong mentor code gives no powers")
	_join(s, 5, "mentordddddddd04", "secretword")
	ok(s.players[5].mentor, "the right mentor code gives free roaming")
	# Identity: joining twice with the same id replaces the old connection.
	_join(s, 6, "playeraaaaaaaa01")
	ok(not s.players.has(2) and s.players.has(6) and s.players[6].rec["done"].has("opencode"), "same identity reconnects and keeps progress")
	# Saved position behind a gate the player never opened is replaced by the spawn.
	s.store.records["playerbbbbbbbb02"]["pos"] = [1169.0, 1040.0]
	s.on_peer_disconnected(3)
	_join(s, 7, "playerbbbbbbbb02")
	ok(s.players[7].pos == s.world.spawn, "a saved position behind a closed gate sends the player to the spawn")
	var player: GameServer.Player = s.players[7]
	player.pos = s.world.placements["molly"]["pos"]
	player.rec.done.clone = true
	player.rec.parts.openfolder = ["agents", "config", "docs"]
	player.rec.steps.openfolder = [0, 1, 2, 3]
	s.on_finish(7, "openfolder")
	ok(not player.rec.done.has("openfolder"), "server refuses to finish Molly without the card step")
	s.on_set_step(7, "openfolder", 4, true)
	s.on_finish(7, "openfolder")
	ok(player.rec.done.has("openfolder"), "server accepts the card confirmation and all other requirements")
	s.free()


# ---------------------------------------------------------------- live test with real processes

func _start(args: Array) -> int:
	return OS.create_process(godot, ["--headless", "--path", project, "--"] + args)


func _bot(script: String, name: String, ident: String) -> int:
	return _start(["--bot", project + "tests/bots/" + script, "--bot-out", tmp + "/" + name + ".json",
		"--join", "127.0.0.1:%d" % PORT, "--identity", tmp + "/" + ident + ".json"])


func _wait_for(pids: Array, timeout: float) -> void:
	var t := 0.0
	while t < timeout:
		var any := false
		for pid in pids:
			if OS.is_process_running(pid):
				any = true
		if not any:
			return
		await get_tree().create_timer(0.5).timeout
		t += 0.5
	for pid in pids:
		OS.kill(pid)
	ok(false, "bot processes finished in time")


func _read_results(name: String, label: String) -> void:
	var path := tmp + "/" + name + ".json"
	if not FileAccess.file_exists(path):
		ok(false, label + ": bot wrote no results")
		return
	var res: Array = JSON.parse_string(FileAccess.open(path, FileAccess.READ).get_as_text())
	for r in res:
		ok(r["ok"], "%s: %s" % [label, r["name"]], str(r["detail"]))


func _test_live() -> void:
	print("\n== live: one server, several clients ==")
	for f in ["progress.json", "alice1.json", "bob1.json", "alice2.json", "bob2.json", "bob3.json", "alice_id.json", "bob_id.json"]:
		DirAccess.remove_absolute(tmp + "/" + f)
	var save := tmp + "/progress.json"
	var server := _start(["--server", "--port", str(PORT), "--save", save])
	await get_tree().create_timer(3.0).timeout
	var alice := _bot("alice_gate.json", "alice1", "alice_id")
	var bob := _bot("bob_gate.json", "bob1", "bob_id")
	await _wait_for([alice, bob], 150.0)
	_read_results("alice1", "alice")
	_read_results("bob1", "bob")
	# Restart the server: progress must survive. Also plant an illegal saved position for bob.
	OS.kill(server)
	await get_tree().create_timer(1.0).timeout
	var data: Dictionary = JSON.parse_string(FileAccess.open(save, FileAccess.READ).get_as_text())
	var bob_id: String = JSON.parse_string(FileAccess.open(tmp + "/bob_id.json", FileAccess.READ).get_as_text())["id"]
	var alice_id: String = JSON.parse_string(FileAccess.open(tmp + "/alice_id.json", FileAccess.READ).get_as_text())["id"]
	ok(data["players"][alice_id]["done"].has("opencode"), "alice's progress is in the save file")
	ok(not data["players"][bob_id]["done"].has("opencode"), "bob's progress is separate and empty")
	data["players"][bob_id]["pos"] = [1169.0, 1040.0]
	var f := FileAccess.open(save, FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()
	server = _start(["--server", "--port", str(PORT), "--save", save])
	await get_tree().create_timer(3.0).timeout
	var alice2 := _bot("alice_again.json", "alice2", "alice_id")
	var bob2 := _bot("bob_again.json", "bob2", "bob_id")
	await _wait_for([alice2, bob2], 60.0)
	_read_results("alice2", "alice after restart")
	_read_results("bob2", "bob after restart")
	OS.kill(server)
