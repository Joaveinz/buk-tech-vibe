extends CanvasLayer

const Scores = preload("res://leaderboard.gd")
const INK := Color("15252f")
const PALE := Color("fff4db")
const DIM := Color("b8c7c8")
const GOLD := Color("ffd26a")
const TEAL := Color("8be0cb")

var game: Node2D
var overlay: Control
var finish_time: Label
var finish_stunts: Label
var feedback: Label
var board: VBoxContainer
var rider: LineEdit
var save_button: Button
var retry_button: Button
var time_ms := 0


func _init(race: Node2D) -> void:
	game = race


func _ready() -> void:
	var theme := Theme.new()
	theme.default_font_size = 18
	theme.set_color(&"font_color", &"Label", PALE)
	for element: StringName in [&"Button", &"LineEdit"]:
		theme.set_color(&"font_color", element, PALE)
		theme.set_color(&"font_focus_color", element, PALE)
		theme.set_stylebox(&"normal", element, _box(Color("2c424d"), Color("657680")))
		theme.set_stylebox(&"focus", element, _box(Color.TRANSPARENT, TEAL))
	theme.set_stylebox(&"hover", &"Button", _box(Color("395967"), TEAL))
	theme.set_stylebox(&"pressed", &"Button", _box(Color("284944"), TEAL))
	theme.set_color(&"font_disabled_color", &"Button", DIM)
	theme.set_stylebox(&"disabled", &"Button", _box(INK, Color("536169")))
	theme.set_stylebox(&"read_only", &"LineEdit", _box(INK, Color("536169")))

	overlay = Control.new()
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.theme = theme
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.07, 0.09, 0.76)
	overlay.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(&"panel", _box(INK, Color("697e81"), 26))
	center.add_child(panel)
	var content := HBoxContainer.new()
	content.add_theme_constant_override(&"separation", 32)
	panel.add_child(content)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 300
	left.add_theme_constant_override(&"separation", 10)
	content.add_child(left)
	left.add_child(_label("QUARRY SPRINT  /  FINISH", 16, GOLD))
	var summary := HBoxContainer.new()
	summary.add_theme_constant_override(&"separation", 24)
	left.add_child(summary)
	finish_time = _label("", 35, PALE)
	summary.add_child(finish_time)
	finish_stunts = _label("", 18, TEAL)
	summary.add_child(finish_stunts)
	left.add_child(_label("Rider name", 16, DIM))
	rider = LineEdit.new()
	rider.placeholder_text = "Enter your name"
	rider.max_length = 18
	rider.custom_minimum_size.y = 41
	rider.text_submitted.connect(func(_text: String) -> void: _save())
	left.add_child(rider)
	save_button = Button.new()
	save_button.text = "Save time"
	save_button.custom_minimum_size.y = 41
	save_button.pressed.connect(_save)
	left.add_child(save_button)
	feedback = _label("", 16, TEAL)
	feedback.custom_minimum_size.y = 48
	feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(feedback)
	retry_button = Button.new()
	retry_button.text = "Ride again"
	retry_button.custom_minimum_size.y = 41
	retry_button.pressed.connect(func() -> void: game.reset_run())
	left.add_child(retry_button)
	var divider := VSeparator.new()
	content.add_child(divider)
	var right := VBoxContainer.new()
	right.custom_minimum_size.x = 340
	right.add_theme_constant_override(&"separation", 8)
	content.add_child(right)
	right.add_child(_label("LOCAL TOP 10", 22, GOLD))
	board = VBoxContainer.new()
	board.add_theme_constant_override(&"separation", 4)
	right.add_child(board)
	overlay.hide()


func hide_results() -> void:
	overlay.hide()


func show_results(ms: int, stunt_points: int) -> void:
	time_ms = ms
	finish_time.text = Scores.time_text(ms)
	finish_stunts.text = "%d STUNT PTS" % stunt_points
	rider.editable = true
	rider.text = ""
	save_button.disabled = false
	feedback.text = "Fastest times are saved on this device."
	_refresh_board()
	overlay.show()
	rider.grab_focus()
	rider.edit()


func _save() -> void:
	if save_button.disabled:
		return
	var name_text := rider.text.strip_edges()
	if name_text.is_empty():
		feedback.text = "Type a rider name first."
		rider.grab_focus()
		return
	var rank: int = game.scores.submit(name_text, time_ms)
	if rank < 0:
		feedback.text = "Couldn’t save the score. Try again."
		return
	feedback.text = "Saved at #%d!" % rank if rank > 0 else "Not quite in the top 10 this time."
	rider.editable = false
	save_button.disabled = true
	_refresh_board(rank)
	retry_button.grab_focus()


func _refresh_board(highlight := 0) -> void:
	for child: Node in board.get_children():
		board.remove_child(child)
		child.queue_free()
	var entries: Array[Dictionary] = game.scores.entries
	for i in Scores.LIMIT:
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 12)
		board.add_child(row)
		var accent := TEAL if i + 1 == highlight else PALE
		var rank_label := _label("%02d" % (i + 1), 16, GOLD if i == 0 else DIM)
		rank_label.custom_minimum_size.x = 26
		row.add_child(rank_label)
		var name_label := _label(entries[i]["name"] if i < entries.size() else "—", 16, accent)
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_label)
		var score_label := _label(Scores.time_text(entries[i]["ms"]) if i < entries.size() else "—", 16, accent)
		score_label.custom_minimum_size.x = 90
		score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(score_label)


func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_font_size_override(&"font_size", size)
	return label


func _box(fill: Color, edge: Color, padding := 9) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(1)
	style.content_margin_left = padding
	style.content_margin_right = padding
	style.content_margin_top = padding
	style.content_margin_bottom = padding
	return style
