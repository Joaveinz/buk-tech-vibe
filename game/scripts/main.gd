extends Node
## Start-up. Reads the command line, then shows the title screen, runs a dedicated server,
## or (for tests) starts a scripted bot player.
## Command line (everything after the double dash):
##   --host --port 9080 --name Ana                                  host and play at once (like the Host button)
##   --server --port 9080 --save path.json --mentor-code word      run a dedicated server
##            --bind 127.0.0.1                                      (listen on this computer only; tools/serve.py uses it)
##   --join host[:port] --name Ana --identity path.json            skip the title screen
##   --bot script.json --bot-out result.json                        scripted player (tests, demos)
##   --lang nb                                                      pick a language folder

const Identity := preload("res://scripts/client/identity.gd")

var args := {}
var current: Node
var identity: Identity


func _ready() -> void:
	args = _parse_args(OS.get_cmdline_user_args())
	if not args.has("server") and not args.has("bot"):
		Sfx.start_music()
	if args.has("lang"):
		Content.set_language(args["lang"])
	if args.has("server"):
		_run_dedicated()
		return
	identity = Identity.new(args.get("identity", Identity.DEFAULT_PATH))
	if args.has("host"):
		_auto_host()
		return
	if args.has("bot"):
		var bot: Node = preload("res://scripts/client/bot.gd").new()
		bot.name = "Bot"
		bot.setup(self, args)
		add_child(bot)
		return
	if args.has("gallery"):
		_swap(preload("res://scripts/ui/gallery.gd").new())
		await get_tree().create_timer(1.0).timeout
		current.save_screenshot(args["gallery"])
		get_tree().quit()
		return
	show_title()
	if args.has("shot"):
		# Debug helper: save a picture of the title screen and quit.  --shot file.png
		await get_tree().create_timer(float(args.get("shot-delay", 1.5))).timeout
		current.save_screenshot(args["shot"])
		get_tree().quit()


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
	var err := Net.start_dedicated(port, args.get("save", "user://progress.json"), args.get("mentor-code", ""), args.get("bind", "*"))
	if err != OK:
		printerr("Cannot start the server on port %d (error %d). Is another server already running?" % [port, err])
		get_tree().quit(1)
		return
	print("Ghostbird's Grove server is running on port %d" % port)
	for a in Net.local_addresses():
		print("  Players on this network can join with: %s:%d" % [a, port])
	print("  Progress file: %s" % ProjectSettings.globalize_path(args.get("save", "user://progress.json")))


## Debug/test helper: host from the command line and play (the same as the Host button).
func _auto_host() -> void:
	var d: Dictionary = identity.data
	var err := Net.start_host(int(args.get("port", Net.DEFAULT_PORT)), args.get("save", "user://progress.json"), args.get("mentor-code", ""))
	if err != OK:
		printerr("Cannot host (error %d)" % err)
		get_tree().quit(1)
		return
	Net.client.welcomed.connect(show_world, CONNECT_ONE_SHOT)
	Net.send_join(d["id"], args.get("name", d["name"] if d["name"] != "" else "Host"), int(d["color"]), d["os"], args.get("mentor-code", ""))


func show_title() -> void:
	_swap(preload("res://scripts/ui/title.gd").new())


func show_world() -> void:
	_swap(preload("res://scripts/world/world.gd").new())


func _swap(node: Node) -> void:
	if current != null:
		current.queue_free()
	node.set("main", self)   # set before it enters the tree so its _ready can use it
	current = node
	add_child(node)
