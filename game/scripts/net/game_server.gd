class_name GameServer
extends Node
## The authority. Clients only say what they WANT (a direction, a chat line, "I finished this").
## The server decides what happens, using that player's own saved progress.
## Messages go out through `sender` so tests can run this class without a network.

const SNAPSHOT_HZ := 15.0
const SAVE_EVERY := 5.0
const ROSTER_EVERY := 0.5   ## the roster is large, so changes are collected and sent at most this often
const INPUT_TIMEOUT := 1.0      ## no input for this long means "stand still" (clients repeat every 0.2 s)
const NEAR_ANIMAL := 150.0      ## how close you must be to work on a lesson
const NEAR_PICKUP := 96.0      ## generous: the server sees a player a little behind where their screen shows them
const JOIN_TIMEOUT := 6.0
const MAX_PLAYERS := 60
const MAX_CHAT := 80
const MAX_NAME := 16
const PROTOCOL := 2
const EMOTES := 6
const HATS_FROM_PICKUPS := {"acorn": 3, "firefly": 12}   # pickups needed for the cosmetic hats

class Player extends RefCounted:
	var peer := 0
	var id := ""
	var rec: Dictionary = {}
	var pos := Vector2.ZERO
	var dir := Vector2.ZERO
	var last_input := 0.0
	var hand := false
	var mentor := false
	var chat_tokens := 3.0
	var last_hint := -10.0

var world: WorldMap
var store: ProgressStore
var mentor_code := ""
var activation_url := ""
var sender: Callable = Callable()        ## (peer_id: int, method: String, args: Array)
var kicker: Callable = Callable()        ## (peer_id: int)
var players: Dictionary = {}             ## peer id -> Player
var pending: Dictionary = {}             ## peer id -> seconds since connecting
var clock := 0.0
var _snap_acc := 0.0
var _save_acc := 0.0
var _roster_dirty := false
var _roster_wait := 0.0
var _dirty := false


func setup(save_path: String, code: String = "") -> void:
	world = WorldMap.new(Content.world, Content.lessons)
	store = ProgressStore.new(save_path)
	mentor_code = code
	activation_url = Web.activation_url(OS.get_environment("VIBE_ACTIVATION_URL"))


func _physics_process(delta: float) -> void:
	tick(delta)


func tick(delta: float) -> void:
	clock += delta
	for peer in pending.keys():
		pending[peer] += delta
		if pending[peer] > JOIN_TIMEOUT:
			pending.erase(peer)
			_kick(peer)
	for p: Player in players.values():
		var dir: Vector2 = p.dir if clock - p.last_input < INPUT_TIMEOUT else Vector2.ZERO
		p.pos = world.step(p.pos, dir, delta, p.rec["done"], p.mentor)
		p.chat_tokens = minf(3.0, p.chat_tokens + delta / 1.5)
	_snap_acc += delta
	if _snap_acc >= 1.0 / SNAPSHOT_HZ:
		_snap_acc = 0.0
		_send_snapshot()
	_roster_wait -= delta
	if _roster_dirty and _roster_wait <= 0.0:
		_roster_dirty = false
		_roster_wait = ROSTER_EVERY
		_broadcast_roster()
	_save_acc += delta
	if _save_acc >= SAVE_EVERY and _dirty:
		save_now()


func save_now() -> void:
	for p: Player in players.values():
		p.rec["pos"] = [p.pos.x, p.pos.y]
	store.save_file()
	_save_acc = 0.0
	_dirty = false


func _send(peer: int, method: String, args: Array) -> void:
	if sender.is_valid():
		sender.call(peer, method, args)


func _kick(peer: int) -> void:
	if kicker.is_valid():
		kicker.call(peer)


func _reply_lesson(peer: int, lesson: String, ok: bool, code: String) -> void:
	_send(peer, "s_lesson_result", [lesson, ok, code])


# ---------------------------------------------------------------- connections

func on_peer_connected(peer: int) -> void:
	pending[peer] = 0.0


func on_peer_disconnected(peer: int) -> void:
	pending.erase(peer)
	if not players.has(peer):
		return
	var p: Player = players[peer]
	p.rec["pos"] = [p.pos.x, p.pos.y]
	p.rec["last_seen"] = int(Time.get_unix_time_from_system())
	players.erase(peer)
	save_now()
	_roster_dirty = true


func on_join(peer: int, player_id: String, display_name: String, color: int, os_name: String, code: String, protocol: int) -> void:
	if not pending.has(peer) and not players.has(peer):
		return
	if protocol != PROTOCOL:
		_send(peer, "s_rejected", ["version"])
		_kick(peer)
		return
	if players.size() >= MAX_PLAYERS and not _id_connected(player_id):
		_send(peer, "s_rejected", ["full"])
		_kick(peer)
		return
	if not _valid_id(player_id):
		_send(peer, "s_rejected", ["id"])
		_kick(peer)
		return
	pending.erase(peer)
	# The same saved identity joining twice means a reconnect: drop the old connection.
	for other in players.keys():
		if players[other].id == player_id:
			var old: Player = players[other]
			old.rec["pos"] = [old.pos.x, old.pos.y]
			players.erase(other)
			_kick(other)
	var p := Player.new()
	p.peer = peer
	p.id = player_id
	p.rec = store.get_or_create(player_id)
	p.rec["name"] = _clean_name(display_name)
	p.rec["color"] = clampi(color, 0, 7)
	if os_name in ["windows", "macos", "linux"]:
		p.rec["os"] = os_name
	p.mentor = mentor_code != "" and code == mentor_code
	# Where they stand is decided here from saved progress, never taken from the client.
	p.pos = world.spawn
	var saved: Array = p.rec.get("pos", [])
	if saved.size() == 2:
		var sp := Vector2(saved[0], saved[1])
		if world.is_legal(sp, p.rec["done"], p.mentor):
			p.pos = sp
	players[peer] = p
	_send(peer, "s_welcome", [peer, p.mentor, p.pos, public_state(p), world.areas.size()])
	_roster_dirty = true
	_dirty = true


func _id_connected(player_id: String) -> bool:
	for p: Player in players.values():
		if p.id == player_id:
			return true
	return false


func _valid_id(s: String) -> bool:
	var re := RegEx.create_from_string("^[A-Za-z0-9_-]{8,64}$")
	return re.search(s) != null


func _clean_name(raw: String) -> String:
	var out := ""
	for ch in raw.strip_edges():
		if ch.unicode_at(0) >= 32 and ch not in ["[", "]", "<", ">"]:
			out += ch
	out = out.strip_edges().left(MAX_NAME)
	return out if out != "" else "Traveller"


# ---------------------------------------------------------------- movement

func on_input(peer: int, dir: Vector2) -> void:
	if not players.has(peer):
		return
	var p: Player = players[peer]
	if not (is_finite(dir.x) and is_finite(dir.y)):
		return
	p.dir = dir.limit_length(1.0)   # speed is fixed by the server, whatever the client sends
	p.last_input = clock


# ---------------------------------------------------------------- social

func on_chat(peer: int, text: String) -> void:
	if not players.has(peer):
		return
	var p: Player = players[peer]
	if p.chat_tokens < 1.0:
		_send(peer, "s_notice", ["slow_down"])
		return
	var clean := ""
	for ch in text.strip_edges():
		if ch.unicode_at(0) >= 32:
			clean += ch
	clean = clean.left(MAX_CHAT)
	if clean == "":
		return
	p.chat_tokens -= 1.0
	_broadcast("s_chat", [peer, clean])


func on_emote(peer: int, emote: int) -> void:
	if players.has(peer) and emote >= 0 and emote < EMOTES:
		_broadcast("s_emote", [peer, emote])


func on_hand(peer: int, up: bool) -> void:
	if players.has(peer):
		players[peer].hand = up
		_roster_dirty = true


func on_set_hat(peer: int, hat: String) -> void:
	if not players.has(peer):
		return
	var p: Player = players[peer]
	if hat == "" or hat in unlocked_hats(p.rec):
		p.rec["hat"] = hat
		_push_state(p)
		_roster_dirty = true
		_dirty = true


## A player who finished a lesson may send one of that lesson's hints to someone who raised a hand.
## A hint is only words. It never changes the other player's progress.
func on_hint(peer: int, target: int, lesson: String, index: int) -> void:
	if not players.has(peer) or not players.has(target) or peer == target:
		return
	var p: Player = players[peer]
	var t: Player = players[target]
	if not t.hand or not Content.lessons.has(lesson) or not (p.rec["done"].has(lesson) or p.mentor):
		return
	if clock - p.last_hint < 3.0:
		return
	p.last_hint = clock
	_send(target, "s_hint", [peer, lesson, index])


func _broadcast(method: String, args: Array) -> void:
	for peer in players.keys():
		_send(peer, method, args)


# ---------------------------------------------------------------- lessons

## Why a player may not work on a lesson right now. "" means they may.
func lesson_block(p: Player, lesson: String) -> String:
	if not Content.lessons.has(lesson):
		return "unknown"
	for r in Content.lessons[lesson].get("requires", []):
		if not p.rec["done"].has(r):
			return "locked"
	var at: Dictionary = world.placements.get(Content.lessons[lesson]["at"], {})
	if at.is_empty() or p.pos.distance_to(at["pos"]) > NEAR_ANIMAL:
		return "far"
	return ""


func on_set_step(peer: int, lesson: String, index: int, ticked: bool) -> void:
	if not players.has(peer):
		return
	var p: Player = players[peer]
	var block := lesson_block(p, lesson)
	if block != "" or index < 0 or index >= int(Content.lessons[lesson].get("steps", 0)):
		_reply_lesson(peer, lesson, false, block if block != "" else "range")
		return
	var steps: Array = p.rec["steps"].get(lesson, [])
	if ticked and index not in steps:
		steps.append(index)
	elif not ticked:
		steps.erase(index)
	p.rec["steps"][lesson] = steps
	_push_state(p)
	_dirty = true


func on_submit(peer: int, lesson: String, answer: Variant) -> void:
	if not players.has(peer):
		return
	var p: Player = players[peer]
	var block := lesson_block(p, lesson)
	if block != "":
		_reply_lesson(peer, lesson, false, block)
		return
	var ok := check_challenge(p, lesson, answer)
	if ok:
		p.rec["challenge_ok"][lesson] = true
		_push_state(p)
		_dirty = true
	_reply_lesson(peer, lesson, ok, "challenge" if not ok else "")


func check_challenge(p: Player, lesson: String, answer: Variant) -> bool:
	var c: Dictionary = Content.lessons[lesson].get("challenge", {"type": "none"})
	match c.get("type", "none"):
		"none":
			return true
		"quiz":
			if not (answer is Array) or answer.size() != c["questions"].size():
				return false
			for i in c["questions"].size():
				if int(answer[i]) != int(c["questions"][i]["answer"]):
					return false
			return true
		"order":
			if not (answer is Array) or answer.size() != int(c["count"]):
				return false
			for i in answer.size():
				if int(answer[i]) != i:
					return false
			return true
		"terminal":
			if not (answer is Array) or answer.size() != c["commands"].size():
				return false
			for i in answer.size():
				if not _command_matches(str(answer[i]), c["commands"][i]["accept"]):
					return false
			return true
		"collect":
			var got: Array = p.rec["parts"].get(lesson, [])
			for part in c["parts"]:
				if part["id"] not in got:
					return false
			return true
	return false


func _command_matches(typed: String, patterns: Array) -> bool:
	var line := " ".join(typed.strip_edges().split(" ", false))
	for pattern in patterns:
		var re := RegEx.create_from_string(pattern)
		if re != null and re.search(line) != null:
			return true
	return false


func on_finish(peer: int, lesson: String) -> void:
	if not players.has(peer):
		return
	var p: Player = players[peer]
	var block := lesson_block(p, lesson)
	if block != "":
		_reply_lesson(peer, lesson, false, block)
		return
	var s: Dictionary = Content.lessons[lesson]
	var ticked: Array = p.rec["steps"].get(lesson, [])
	if ticked.size() < int(s.get("steps", 0)):
		_reply_lesson(peer, lesson, false, "steps")
		return
	var ctype: String = s.get("challenge", {}).get("type", "none")
	if ctype != "none" and not p.rec["challenge_ok"].get(lesson, false) and not check_challenge(p, lesson, null):
		_reply_lesson(peer, lesson, false, "challenge")
		return
	if not p.rec["done"].has(lesson):
		p.rec["done"][lesson] = true
		if p.rec["hat"] == "" and s.get("hat", "") != "":
			p.rec["hat"] = s["hat"]
		_broadcast("s_event", ["lesson_done", peer, lesson])
	_push_state(p)
	_reply_lesson(peer, lesson, true, "")
	_roster_dirty = true
	_dirty = true


func on_pickup(peer: int, kind: String, key: String) -> void:
	if not players.has(peer):
		return
	var p: Player = players[peer]
	match kind:
		"firefly":
			var i := int(key)
			if i >= 0 and i < world.fireflies.size() and i not in p.rec["fireflies"] and p.pos.distance_to(world.fireflies[i]) <= NEAR_PICKUP:
				p.rec["fireflies"].append(i)
		"acorn":
			var i := int(key)
			if i >= 0 and i < world.acorns.size() and i not in p.rec["acorns"] and p.pos.distance_to(world.acorns[i]) <= NEAR_PICKUP:
				p.rec["acorns"].append(i)
		"part":
			var bits := key.split(":")
			if bits.size() != 2 or not Content.lessons.has(bits[0]):
				return
			var lesson: String = bits[0]
			for r in Content.lessons[lesson].get("requires", []):
				if not p.rec["done"].has(r):
					return
			for part in Content.lessons[lesson].get("challenge", {}).get("parts", []):
				if part["id"] == bits[1]:
					var at := WorldMap.cell_center(Vector2i(part["at"][0], part["at"][1]))
					var got: Array = p.rec["parts"].get(lesson, [])
					if bits[1] not in got and p.pos.distance_to(at) <= NEAR_PICKUP:
						got.append(bits[1])
						p.rec["parts"][lesson] = got
		_:
			return
	_push_state(p)
	_dirty = true


# ---------------------------------------------------------------- state out

func unlocked_hats(rec: Dictionary) -> Array:
	var hats: Array = []
	for id in rec["done"].keys():
		var h: String = Content.lessons.get(id, {}).get("hat", "")
		if h != "":
			hats.append(h)
	if rec["acorns"].size() >= HATS_FROM_PICKUPS["acorn"]:
		hats.append("acorn")
	if rec["fireflies"].size() >= HATS_FROM_PICKUPS["firefly"]:
		hats.append("firefly")
	return hats


func public_state(p: Player) -> Dictionary:
	var r: Dictionary = p.rec
	return {
		"done": r["done"], "steps": r["steps"], "challenge_ok": r["challenge_ok"], "parts": r["parts"],
		"fireflies": r["fireflies"], "acorns": r["acorns"], "hat": r["hat"], "hats": unlocked_hats(r),
		"os": r["os"], "name": r["name"], "color": r["color"],
		"activation_url": activation_url,
	}


func _push_state(p: Player) -> void:
	_send(p.peer, "s_state", [public_state(p)])


func _roster() -> Array:
	var out: Array = []
	for p: Player in players.values():
		var done_main := 0
		for id in p.rec["done"].keys():
			if Content.lessons.get(id, {}).get("main", false):
				done_main += 1
		out.append({
			"id": p.peer, "name": p.rec["name"], "color": p.rec["color"], "hat": p.rec["hat"],
			"main_done": done_main, "finished": p.rec["done"].has("finale"),
			"hand": p.hand, "mentor": p.mentor, "lesson": Content.next_lesson(p.rec["done"]),
			"done": p.rec["done"].keys(),
		})
	return out


func _broadcast_roster() -> void:
	var data := _roster()
	var team := store.team_totals()
	for peer in players.keys():
		_send(peer, "s_roster", [data, team])


func _send_snapshot() -> void:
	if players.is_empty():
		return
	var entries: Array = []
	for p: Player in players.values():
		entries.append([p.peer, p.pos, p.dir])
	var snap := Snapshot.pack(entries)
	for peer in players.keys():
		_send(peer, "s_snapshot", [snap])
