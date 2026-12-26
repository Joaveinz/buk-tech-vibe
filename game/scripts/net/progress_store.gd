class_name ProgressStore
extends RefCounted
## Everybody's saved progress, keyed by the player id each client keeps in its own identity file.
## One JSON file. Written to a temporary file first so a crash cannot leave half a save.

const VERSION := 1

var path := "user://progress.json"
var records: Dictionary = {}   # player id -> record


func _init(save_path := "user://progress.json") -> void:
	path = save_path
	load_file()


func load_file() -> void:
	records = {}
	if not FileAccess.file_exists(path):
		return
	var f := FileAccess.open(path, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary and parsed.get("version", 0) == VERSION:
		records = parsed.get("players", {})
		# JSON decodes numbers as floats. Step checkboxes and activation use integer indices.
		for rec in records.values():
			for steps in rec.get("steps", {}).values():
				for i in steps.size():
					steps[i] = int(steps[i])


func save_file() -> bool:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("Cannot write %s" % tmp)
		return false
	f.store_string(JSON.stringify({"version": VERSION, "players": records}, "\t"))
	f.close()
	var dir := DirAccess.open(path.get_base_dir())
	if dir == null:
		return false
	if dir.file_exists(path.get_file()):
		dir.remove(path.get_file())
	return dir.rename(tmp.get_file(), path.get_file()) == OK


func get_or_create(player_id: String) -> Dictionary:
	if not records.has(player_id):
		records[player_id] = {
			"name": "Traveller", "color": 0, "os": "", "hat": "",
			"done": {}, "steps": {}, "challenge_ok": {}, "parts": {},
			"fireflies": [], "acorns": [], "pos": [], "last_seen": 0,
		}
	return records[player_id]


## Numbers shown in the shared Grove Tree: every finished lesson is a blossom,
## every finished traveller is a lantern.
func team_totals() -> Dictionary:
	var blossoms := 0
	var lanterns := 0
	for rec in records.values():
		blossoms += rec["done"].size()
		if rec["done"].has("finale"):
			lanterns += 1
	return {"blossoms": blossoms, "lanterns": lanterns, "travellers": records.size()}
