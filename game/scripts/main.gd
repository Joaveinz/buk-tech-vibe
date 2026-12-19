extends Node
## Start-up. Reads the command line, then shows the title screen, runs a dedicated server,
## or (for tests) starts a scripted bot player.
## Command line (everything after the double dash):
##   --server --port 9080 --save path.json --mentor-code word      run a dedicated server
##   --join host[:port] --name Ana --identity path.json            skip the title screen
##   --bot script.json --bot-out result.json                        scripted player (tests, demos)
##   --lang nb                                                      pick a language folder

const Identity := preload("res://scripts/client/identity.gd")

var args := {}
var current: Node
var identity: Identity


func _ready() -> void:
	args = _parse_args(OS.get_cmdline_user_args())
	if args.has("lang"):
		Content.set_language(args["lang"])
	if args.has("server"):
		_run_dedicated()
		return
	identity = Identity.new(args.get("identity", Identity.DEFAULT_PATH))
	if args.has("bot"):
		var bot: Node = preload("res://scripts/client/bot.gd").new()
		bot.name = "Bot"
		bot.setup(self, args)
		add_child(bot)
		return
	show_title()


func _parse_args(list: PackedStringArray) -> Dictionary:
	var out := {}
	var i := 0
	while i < list.size():
		var a := list[i]
		if a.begins_with("--"):
			var key := a.substr(2)
			if "=" in key:
				out[key.get_slice("=", 0)] = key.get_slice("=", 1)
			elif i + 1 < list.size() and not list[i + 1].begins_with("--"):
				out[key] = list[i + 1]
				i += 1
			else:
				out[key] = "true"
		i += 1
	return out


func _run_dedicated() -> void:
	var port := int(args.get("port", Net.DEFAULT_PORT))
	var err := Net.start_dedicated(port, args.get("save", "user://progress.json"), args.get("mentor-code", ""))
	if err != OK:
		printerr("Cannot start the server on port %d (error %d). Is another server already running?" % [port, err])
		get_tree().quit(1)
		return
	print("Ghostbird's Grove server is running on port %d" % port)
	for a in Net.local_addresses():
		print("  Players on this network can join with: %s:%d" % [a, port])
	print("  Progress file: %s" % ProjectSettings.globalize_path(args.get("save", "user://progress.json")))


func show_title() -> void:
	_swap(preload("res://scripts/ui/title.gd").new())
	current.main = self


func show_world() -> void:
	_swap(preload("res://scripts/world/world.gd").new())
	current.main = self


func _swap(node: Node) -> void:
	if current != null:
		current.queue_free()
	current = node
	add_child(node)
