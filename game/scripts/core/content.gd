extends Node
## Loads every data file once and answers questions about it.
## Structure (ids, requirements, answers) is language-free. Words live in data/<lang>/.
## The server only ever uses the structure, so a translation can never change the rules.

const DATA := "res://data/"
const DEFAULT_LANG := "en"

var lang := DEFAULT_LANG
var world: Dictionary = {}
var lessons: Dictionary = {}       # id -> structure
var lesson_order: Array = []       # ids in file order (the order of the journey)
var animals_art: Dictionary = {}   # species id -> art parameters
var t_lessons: Dictionary = {}     # id -> text
var t_animals: Dictionary = {}
var t_world: Dictionary = {}
var t_ui: Dictionary = {}
var t_glossary: Dictionary = {}


func _ready() -> void:
	load_all(DEFAULT_LANG)


func available_languages() -> Array:
	var langs: Array = []
	for d in DirAccess.get_directories_at(DATA):
		if FileAccess.file_exists(DATA + d + "/lessons.json"):
			langs.append(d)
	langs.sort()
	return langs


func load_all(language: String) -> void:
	world = read_json(DATA + "world.json")
	animals_art = read_json(DATA + "animals.json")
	lessons.clear()
	lesson_order.clear()
	for l in read_json(DATA + "lessons.json").get("lessons", []):
		lessons[l["id"]] = l
		lesson_order.append(l["id"])
	set_language(language)


func set_language(language: String) -> void:
	lang = language if FileAccess.file_exists(DATA + language + "/lessons.json") else DEFAULT_LANG
	t_lessons = read_json(DATA + lang + "/lessons.json")
	t_animals = read_json(DATA + lang + "/animals.json")
	t_world = read_json(DATA + lang + "/world.json")
	t_ui = read_json(DATA + lang + "/ui.json")
	t_glossary = read_json(DATA + lang + "/glossary.json")


func read_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("Cannot open %s" % path)
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		return parsed
	push_error("Bad JSON in %s" % path)
	return {}


## UI text by key. Use {0}, {1} ... for values. Falls back to the key so a gap is visible.
func ui(key: String, args: Array = []) -> String:
	var s: String = t_ui.get(key, key)
	for i in args.size():
		s = s.replace("{%d}" % i, str(args[i]))
	return s


## Text for a step. Picks the player's operating system, else the "all" text.
func step_text(lesson_id: String, index: int, os_name: String) -> String:
	var steps: Array = t_lessons.get(lesson_id, {}).get("steps", [])
	if index < 0 or index >= steps.size():
		return ""
	var by_os: Dictionary = steps[index].get("text", {})
	return str(by_os.get(os_name, by_os.get("all", "")))


func lesson_text(lesson_id: String) -> Dictionary:
	return t_lessons.get(lesson_id, {})


func animal_text(species: String) -> Dictionary:
	return t_animals.get(species, {"name": species, "species": "", "bio": "", "after": ""})


func placement(placement_id: String) -> Dictionary:
	for p in world.get("placements", []):
		if p["id"] == placement_id:
			return p
	return {}


## Lessons the player may work on now: all requirements done and not done itself.
func available_lessons(done: Dictionary) -> Array:
	var out: Array = []
	for id in lesson_order:
		if done.has(id):
			continue
		var ok := true
		for r in lessons[id].get("requires", []):
			if not done.has(r):
				ok = false
		if ok:
			out.append(id)
	return out


func main_lessons() -> Array:
	return lesson_order.filter(func(id): return lessons[id].get("main", false))


## The lesson a player should do next. Main chain first.
func next_lesson(done: Dictionary) -> String:
	var avail := available_lessons(done)
	for id in avail:
		if lessons[id].get("main", false):
			return id
	return "" if avail.is_empty() else avail[0]


## Checks the data files agree with each other. Returns a list of problems.
func validate() -> Array:
	var errs: Array = []
	var gate_ids := {}
	for g in world.get("gates", []):
		gate_ids[g["id"]] = true
		if not ["fog", "river", "hedge", "ravine", "thicket", "rockfall", "cliff", "gorge"].has(g.get("kind", "")):
			errs.append("gate %s has unknown kind %s" % [g["id"], g.get("kind", "")])
		for r in g.get("requires", []):
			if not lessons.has(r):
				errs.append("gate %s requires unknown lesson %s" % [g["id"], r])
		if Content.placement(g.get("helper", "")).is_empty():
			errs.append("gate %s has unknown helper %s" % [g["id"], g.get("helper", "")])
	for id in lesson_order:
		var l: Dictionary = lessons[id]
		for r in l.get("requires", []):
			if not lessons.has(r):
				errs.append("lesson %s requires unknown lesson %s" % [id, r])
		if placement(l.get("at", "")).is_empty():
			errs.append("lesson %s stands at unknown placement %s" % [id, l.get("at", "")])
		if _has_cycle(id, {}):
			errs.append("lesson %s is part of a requirement cycle" % id)
	for p in world.get("placements", []):
		if not animals_art.has(p["animal"]):
			errs.append("placement %s uses animal %s without art" % [p["id"], p["animal"]])
	return errs


func _has_cycle(id: String, path: Dictionary) -> bool:
	if path.has(id):
		return true
	path[id] = true
	for r in lessons.get(id, {}).get("requires", []):
		if lessons.has(r) and _has_cycle(r, path.duplicate()):
			return true
	return false


## Checks one language folder has text for everything the structure needs.
func validate_language(code: String) -> Array:
	var errs: Array = []
	var tl := read_json(DATA + code + "/lessons.json")
	var ta := read_json(DATA + code + "/animals.json")
	var tw := read_json(DATA + code + "/world.json")
	for id in lesson_order:
		var s: Dictionary = lessons[id]
		var t: Dictionary = tl.get(id, {})
		if t.is_empty():
			errs.append("[%s] lesson %s has no text" % [code, id])
			continue
		for key in ["title", "tagline", "story", "done"]:
			if not t.has(key):
				errs.append("[%s] lesson %s lacks %s" % [code, id, key])
		if t.get("steps", []).size() != s.get("steps", 0):
			errs.append("[%s] lesson %s: %d step texts, structure says %d" % [code, id, t.get("steps", []).size(), s.get("steps", 0)])
		var c: Dictionary = s.get("challenge", {})
		var ct: Dictionary = t.get("challenge", {})
		match c.get("type", "none"):
			"quiz":
				var qs: Array = ct.get("questions", [])
				if qs.size() != c["questions"].size():
					errs.append("[%s] lesson %s quiz question count differs" % [code, id])
				for i in mini(qs.size(), c["questions"].size()):
					var n: int = qs[i].get("options", []).size()
					if int(c["questions"][i]["answer"]) >= n:
						errs.append("[%s] lesson %s question %d answer out of range" % [code, id, i])
			"order":
				if ct.get("items", []).size() != int(c["count"]):
					errs.append("[%s] lesson %s order item count differs" % [code, id])
			"terminal":
				if ct.get("lines", []).size() != c["commands"].size():
					errs.append("[%s] lesson %s terminal line count differs" % [code, id])
			"collect":
				for part in c["parts"]:
					if not ct.get("parts", {}).has(part["id"]):
						errs.append("[%s] lesson %s part %s has no text" % [code, id, part["id"]])
		for step in t.get("steps", []):
			if not step.get("text", {}).has("all") and not (step["text"].has("windows") and step["text"].has("macos") and step["text"].has("linux")):
				errs.append("[%s] lesson %s step needs 'all' or all three systems" % [code, id])
	for p in world.get("placements", []):
		if not ta.has(p["animal"]):
			errs.append("[%s] animal %s has no text" % [code, p["animal"]])
	for g in world.get("gates", []):
		if not tw.get("gates", {}).has(g["id"]):
			errs.append("[%s] gate %s has no text" % [code, g["id"]])
	return errs
