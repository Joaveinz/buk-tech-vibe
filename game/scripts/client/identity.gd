extends RefCounted
## The player's saved identity: a random id (the server keys progress on it), plus the
## name, colour, operating system and server address they used last.
## The id is like a password for your progress. It lives only in this file.

const DEFAULT_PATH := "user://identity.json"

var path := DEFAULT_PATH
var data := {"id": "", "name": "", "color": 0, "os": "", "address": "", "lang": "en"}


func _init(file_path := DEFAULT_PATH) -> void:
	path = file_path
	if FileAccess.file_exists(path):
		var parsed: Variant = JSON.parse_string(FileAccess.open(path, FileAccess.READ).get_as_text())
		if parsed is Dictionary:
			data.merge(parsed, true)
	if str(data["id"]).length() < 16:
		data["id"] = _new_id()
		save()
	if data["os"] == "":
		data["os"] = detect_os()


func save() -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "\t"))


func _new_id() -> String:
	var crypto := Crypto.new()
	return crypto.generate_random_bytes(16).hex_encode()


static func detect_os() -> String:
	if Web.available():
		return Web.user_os()
	match OS.get_name():
		"Windows":
			return "windows"
		"macOS":
			return "macos"
	return "linux"
