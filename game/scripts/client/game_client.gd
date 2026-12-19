class_name GameClient
extends Node
## What this computer knows about the game: my progress (as told by the server),
## who else is here, and where everybody was in the last snapshot.
## Scenes listen to the signals. Nothing here decides anything; the server does.

signal welcomed
signal state_changed
signal roster_changed
signal snapshot_received
signal chat_received(peer: int, text: String)
signal emote_received(peer: int, emote: int)
signal hint_received(from_peer: int, lesson: String, index: int)
signal notice(code: String)
signal lesson_result(lesson: String, ok: bool, code: String)
signal event(kind: String, peer: int, lesson: String)
signal rejected(reason: String)

var my_id := 0
var is_mentor := false
var spawn_pos := Vector2.ZERO
var state: Dictionary = {}
var roster: Dictionary = {}     # peer id -> entry
var team: Dictionary = {"blossoms": 0, "lanterns": 0, "travellers": 0}
var remote: Dictionary = {}     # peer id -> {"pos": Vector2, "dir": Vector2}
var os_name := ""


func done() -> Dictionary:
	return state.get("done", {})


# ---- calls from the server (Net forwards the RPCs here)

func on_welcome(id: int, mentor: bool, pos: Vector2, st: Dictionary) -> void:
	my_id = id
	is_mentor = mentor
	spawn_pos = pos
	state = st
	welcomed.emit()
	state_changed.emit()


func on_state(st: Dictionary) -> void:
	state = st
	state_changed.emit()


func on_roster(entries: Array, new_team: Dictionary) -> void:
	roster.clear()
	for e in entries:
		roster[int(e["id"])] = e
	team = new_team
	for id in remote.keys():
		if not roster.has(id):
			remote.erase(id)
	roster_changed.emit()


func on_snapshot(entries: Array) -> void:
	for e in entries:
		remote[int(e[0])] = {"pos": Vector2(e[1], e[2]), "dir": Vector2(e[3], e[4])}
	snapshot_received.emit()


# ---- calls to the server

func send_input(dir: Vector2) -> void:
	Net.to_server("c_input", [dir])


func say(text: String) -> void:
	Net.to_server("c_chat", [text])


func emote(index: int) -> void:
	Net.to_server("c_emote", [index])


func raise_hand(up: bool) -> void:
	Net.to_server("c_hand", [up])


func set_step(lesson: String, index: int, ticked: bool) -> void:
	Net.to_server("c_set_step", [lesson, index, ticked])


func submit(lesson: String, answer: Variant) -> void:
	Net.to_server("c_submit", [lesson, answer])


func finish(lesson: String) -> void:
	Net.to_server("c_finish", [lesson])


func pickup(kind: String, key: String) -> void:
	Net.to_server("c_pickup", [kind, key])


func set_hat(hat: String) -> void:
	Net.to_server("c_set_hat", [hat])


func send_hint(target: int, lesson: String, index: int) -> void:
	Net.to_server("c_hint", [target, lesson, index])
