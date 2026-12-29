extends Control
## The title screen: pick a name, colour and system, then join a server or host a small one.

var main: Node
var name_edit: LineEdit
var addr_edit: LineEdit
var code_edit: LineEdit
var status: Label
var color_index := 0
var os_name := "linux"
var lang := "en"
var os_buttons: Dictionary = {}
var color_buttons: Array = []
var join_button: Button
var host_button: Button
var _t := 0.0
var _busy := false


func _ready() -> void:
	UiKit.fill(self)
	theme = UiKit.make_theme()
	var ident = main.identity
	color_index = int(ident.data["color"])
	os_name = ident.data["os"]
	lang = ident.data["lang"] if ident.data["lang"] in Content.available_languages() else "en"
	Content.set_language(lang)
	if Web.available():
		# In the browser the server is wherever this page came from, and the query can pre-fill things.
		ident.data["address"] = Web.origin_host()
		if Web.query("name") != "":
			ident.data["name"] = Web.query("name").left(GameServer.MAX_NAME)
		if Web.query("color") != "":
			color_index = int(Web.query("color")) % 8
			ident.data["color"] = color_index
		if Web.query("id").length() >= 16:
			ident.data["id"] = Web.query("id")   # lets tests and kiosks keep one identity per link
	_build()
	if Web.available():
		host_button.visible = false
		code_edit.visible = false
		if Web.query("autojoin") == "1" and name_edit.text != "":
			_join.call_deferred()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var s := size
	# night sky in bands, then stars, hills and Ghostbird
	for i in 24:
		var f := float(i) / 23.0
		draw_rect(Rect2(0, s.y * i / 24.0, s.x, s.y / 24.0 + 1), Color("1b1642").lerp(Color("7a4fa3"), f * f))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 70:
		var p := Vector2(rng.randf() * s.x, rng.randf() * s.y * 0.6)
		draw_circle(p, 1.0 + rng.randf() * 1.6, Color(1, 1, 0.9, 0.5 + 0.5 * sin(_t * 2.0 + i)))
	draw_circle(Vector2(s.x * 0.5, s.y * 0.2), 46, Color("fff3c9"))
	draw_circle(Vector2(s.x * 0.5 + 14, s.y * 0.2 - 6), 40, Color("1f1a4a").lerp(Color("2a2060"), 0.3))
	draw_colored_polygon(PackedVector2Array([Vector2(0, s.y), Vector2(0, s.y * 0.78), Vector2(s.x * 0.25, s.y * 0.7), Vector2(s.x * 0.5, s.y * 0.8), Vector2(s.x * 0.8, s.y * 0.68), Vector2(s.x, s.y * 0.78), Vector2(s.x, s.y)]), Color("1e3a3a"))
	draw_colored_polygon(PackedVector2Array([Vector2(0, s.y), Vector2(0, s.y * 0.9), Vector2(s.x * 0.35, s.y * 0.84), Vector2(s.x * 0.7, s.y * 0.92), Vector2(s.x, s.y * 0.86), Vector2(s.x, s.y)]), Color("16302c"))
	var owl: Dictionary = Content.animals_art["ghostbird"].duplicate()
	owl["scale"] = 3.4
	Art.animal(self, owl, _t, 1, Vector2(s.x * 0.2, s.y * 0.93))
	for i in 6:
		var a := _t * 0.5 + i
		draw_circle(Vector2(s.x * 0.2 + cos(a) * 160, s.y * 0.6 + sin(a * 1.3) * 90), 5, Color(1, 0.95, 0.4, 0.8))


func _build() -> void:
	var title := UiKit.label(Content.ui("game_title"), 54, Color.WHITE)
	title.add_theme_color_override("font_outline_color", Art.OUTLINE)
	title.add_theme_constant_override("outline_size", 14)
	title.position = Vector2(60, 24)
	add_child(title)
	var sub := UiKit.label(Content.ui("game_subtitle"), 22, Color("ffe9a8"))
	sub.add_theme_color_override("font_outline_color", Art.OUTLINE)
	sub.add_theme_constant_override("outline_size", 8)
	sub.position = Vector2(64, 96)
	add_child(sub)

	var form := VBoxContainer.new()
	form.custom_minimum_size = Vector2(470, 0)
	form.add_child(UiKit.label(Content.ui("your_name"), 18, Color("b9b1d9")))
	name_edit = LineEdit.new()
	name_edit.max_length = GameServer.MAX_NAME
	name_edit.text = main.identity.data["name"]
	name_edit.placeholder_text = Content.ui("name_placeholder")
	form.add_child(name_edit)
	form.add_child(UiKit.label(Content.ui("your_colour"), 18, Color("b9b1d9")))
	var crow := HBoxContainer.new()
	for i in 8:
		var b := Button.new()
		b.custom_minimum_size = Vector2(44, 44)
		b.focus_mode = Control.FOCUS_NONE
		var sb := UiKit.box(Art.PLAYER_COLORS[i], Color.WHITE if i == color_index else Art.OUTLINE, 22, 3)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		b.add_theme_stylebox_override("pressed", sb)
		b.pressed.connect(func():
			color_index = i
			_refresh_colors())
		crow.add_child(b)
		color_buttons.append(b)
	form.add_child(crow)
	form.add_child(UiKit.label(Content.ui("your_system"), 18, Color("b9b1d9")))
	var orow := HBoxContainer.new()
	for k in ["windows", "macos", "linux"]:
		var b := UiKit.button(Content.ui("os_" + k), func():
			os_name = k
			_refresh_os(), Vector2(140, 42))
		os_buttons[k] = b
		orow.add_child(b)
	form.add_child(orow)
	var langs := Content.available_languages()
	if langs.size() > 1:
		var lrow := HBoxContainer.new()
		lrow.add_child(UiKit.label(Content.ui("language"), 18, Color("b9b1d9")))
		for l in langs:
			lrow.add_child(UiKit.button(l, func():
				lang = l
				Content.set_language(l)
				main.identity.data["lang"] = l
				main.show_title()))
		form.add_child(lrow)
	form.add_child(HSeparator.new())
	var addr_label := UiKit.label(Content.ui("server_address"), 18, Color("b9b1d9"))
	form.add_child(addr_label)
	addr_edit = LineEdit.new()
	addr_edit.text = main.identity.data["address"]
	addr_edit.placeholder_text = Content.ui("address_placeholder")
	# The web build always joins the server that served the page.
	addr_label.visible = not Web.available()
	addr_edit.visible = not Web.available()
	form.add_child(addr_edit)
	join_button = UiKit.button(Content.ui("join"), _join, Vector2(0, 50))
	form.add_child(join_button)
	form.add_child(HSeparator.new())
	form.add_child(UiKit.label(Content.ui("host_help"), 15, Color("b9b1d9"), true))
	var hrow := HBoxContainer.new()
	code_edit = LineEdit.new()
	code_edit.placeholder_text = Content.ui("mentor_code")
	code_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hrow.add_child(code_edit)
	host_button = UiKit.button(Content.ui("host"), _host, Vector2(200, 42))
	hrow.add_child(host_button)
	form.add_child(hrow)
	status = UiKit.label("", 17, UiKit.ACCENT, true)
	status.custom_minimum_size.x = 440
	form.add_child(status)
	var panel := UiKit.panel(form)
	UiKit.anchor(panel, 1, 0.5, -540, -300, -40, 300)
	add_child(panel)
	_refresh_colors()
	_refresh_os()


func _refresh_colors() -> void:
	for i in color_buttons.size():
		var sb := UiKit.box(Art.PLAYER_COLORS[i], Color.WHITE if i == color_index else Art.OUTLINE, 22, 4 if i == color_index else 2)
		for state in ["normal", "hover", "pressed"]:
			color_buttons[i].add_theme_stylebox_override(state, sb)


func _refresh_os() -> void:
	for k in os_buttons:
		os_buttons[k].disabled = k == os_name


func _save_identity() -> void:
	var d: Dictionary = main.identity.data
	d["name"] = name_edit.text.strip_edges()
	d["color"] = color_index
	d["os"] = os_name
	d["address"] = addr_edit.text.strip_edges()
	d["lang"] = lang
	main.identity.save()


func _set_busy(on: bool) -> void:
	_busy = on
	join_button.disabled = on
	host_button.disabled = on


func _join() -> void:
	if _busy:
		return
	if addr_edit.text.strip_edges() == "":
		status.text = Content.ui("need_address")
		return
	_save_identity()
	_set_busy(true)
	status.text = Content.ui("connecting")
	var err := Net.join(addr_edit.text)
	if err != OK:
		status.text = Content.ui("bad_address")
		_set_busy(false)
		return
	Net.client.welcomed.connect(_on_welcome, CONNECT_ONE_SHOT)
	Net.client.rejected.connect(_on_rejected)
	var flag := [false]
	Net.connected.connect(func(): flag[0] = true, CONNECT_ONE_SHOT)
	Net.connect_failed.connect(_on_failed, CONNECT_ONE_SHOT)
	var t := 0.0
	while not flag[0] and t < 8.0 and _busy:
		await get_tree().create_timer(0.1).timeout
		t += 0.1
	if not _busy:
		return
	if not flag[0]:
		_on_failed()
		return
	var d: Dictionary = main.identity.data
	Net.send_join(d["id"], d["name"], int(d["color"]), d["os"], code_edit.text)
	await get_tree().create_timer(5.0).timeout
	if _busy:
		status.text = Content.ui("no_welcome")
		Net.stop()
		_set_busy(false)


func _host() -> void:
	if _busy:
		return
	_save_identity()
	_set_busy(true)
	var err := Net.start_host(Net.DEFAULT_PORT, "user://progress.json", code_edit.text.strip_edges())
	if err != OK:
		status.text = Content.ui("host_failed")
		_set_busy(false)
		return
	Net.client.welcomed.connect(_on_welcome, CONNECT_ONE_SHOT)
	var d: Dictionary = main.identity.data
	Net.send_join(d["id"], d["name"], int(d["color"]), d["os"], code_edit.text.strip_edges())


func _on_welcome() -> void:
	_busy = false
	main.show_world()


func _on_failed() -> void:
	if not _busy:
		return
	status.text = Content.ui("connect_failed")
	Net.stop()
	_set_busy(false)


func _on_rejected(reason: String) -> void:
	status.text = Content.ui("rejected_" + reason)


func save_screenshot(file: String) -> void:
	get_viewport().get_texture().get_image().save_png(file)
