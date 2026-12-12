extends RefCounted

const PATH := "user://short_course_leaderboard.json"
const LIMIT := 10

var entries: Array[Dictionary] = []


func load_scores() -> void:
	entries.clear()
	if not FileAccess.file_exists(PATH):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not data is Array:
		return
	for item: Variant in data:
		if not item is Dictionary:
			continue
		var rider: Variant = item.get("name")
		var time: Variant = item.get("ms")
		if rider is String and (time is int or time is float) and time >= 1:
			entries.append({"name": rider.strip_edges().left(18), "ms": int(time)})
	entries.sort_custom(_faster)
	entries.resize(mini(entries.size(), LIMIT))


func submit(rider: String, time_ms: int) -> int:
	var rank := entries.size()
	for i in entries.size():
		if time_ms < entries[i]["ms"]:
			rank = i
			break
	if rank >= LIMIT:
		return 0
	var updated := entries.duplicate()
	updated.insert(rank, {"name": rider, "ms": time_ms})
	updated.resize(mini(updated.size(), LIMIT))
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file == null:
		return -1
	file.store_string(JSON.stringify(updated))
	file.flush()
	if file.get_error() != OK:
		return -1
	entries = updated
	return rank + 1


static func time_text(ms: int) -> String:
	var seconds := floori(ms / 1000.0)
	return "%02d:%02d.%03d" % [floori(seconds / 60.0), seconds % 60, ms % 1000]


static func _faster(a: Dictionary, b: Dictionary) -> bool:
	return a["ms"] < b["ms"]
