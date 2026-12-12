extends Node2D

const CARDS: Array[String] = [
	"“The Moon is made of cheese, Dad. I know it is.”\nHe didn't laugh. He just looked out the window into the dark.",
	"“What kind do you think?” he asked softly.\nI told him cheddar. He smiled, but his eyes were far away.",
	"After he passed, the basement felt too quiet.\nI found his workbench covered in old scrap, gaskets, and rusted pipes.",
	"The washing-machine drum became a window frame.\nI held the last panel in place with one hand and reached for Dad's wrench with the other.",
	"I took his garden trowel, sharpened into a scoop.\nThen I left Earth.",
	"The landing was louder than the launch.\nA terrible scraping, metal twisting, then silence.",
	"I stepped out into the dust. The hull was crumpled.\nThe primary power coupling had snapped off, lost somewhere in the debris.",
]
const CHAPTERS: Array[String] = ["Before", "What was left", "The landing"]
const CARD_CHAPTER: Array[int] = [0, 0, 1, 1, 1, 2, 2]

const HOTSPOTS := {
	"hatch": {
		"rect": Rect2(337, 377, 102, 99),
		"label": "Inspect Open Power Hatch",
	},
	"skid": {
		"rect": Rect2(120, 520, 240, 70),
		"label": "Examine Skid Marks",
	},
	"crater_deep": {
		"rect": Rect2(700, 380, 160, 60),
		"label": "Check Upper Crater",
	},
	"crater_near": {
		"rect": Rect2(760, 520, 250, 90),
		"label": "Check Lower Crater",
	},
	"boulders": {
		"rect": Rect2(940, 310, 140, 90),
		"label": "Search Rocky Ridge",
	},
	"soil": {
		"rect": Rect2(440, 566, 180, 48),
		"label": "Examine Lunar Surface",
	},
}

const PAPER := Color("f1dbad")
const MUTED := Color("c0a88a")
const INK := Color("211811")

@onready var art: Node2D = $Storybook
@onready var crash_site: Node2D = $CrashSite
@onready var boy: Node2D = $Boy
@onready var prompt_label: Label = $HUD/PromptLabel
@onready var description_label: Label = $HUD/DescriptionLabel
@onready var close_up_panel: Panel = $CloseUpPanel
@onready var close_up_desc: Label = $CloseUpPanel/Desc
@onready var socket_button: Button = $CloseUpPanel/SocketButton
@onready var close_button: Button = $CloseUpPanel/CloseButton
@onready var logbook: Panel = $HUD/LogbookPanel
@onready var logbook_button: Button = $HUD/LogbookButton
@onready var log_entries: Label = $HUD/LogbookPanel/Entries

var card: int = 0
var tool_selected: bool = false
var has_part: bool = false
var repaired: bool = false
var inspected_hatch: bool = false
var found_part: bool = false
const BOY_START := Vector2(487, 511)
var boy_pos := BOY_START
var boy_target := BOY_START
var walking: bool = false
var close_up_open: bool = false
var clues: Array[String] = []
var feedback_text: String = ""
var title_font := SystemFont.new()
var body_font: Font = ThemeDB.fallback_font


func _ready() -> void:
	title_font.font_names = PackedStringArray(["Georgia", "Times New Roman", "serif"])
	boy.position = boy_pos
	_update_ui_state()
	_update_page()


func _update_page() -> void:
	art.call("show_page", card)
	crash_site.visible = card >= CARDS.size() - 1
	crash_site.set("repaired", repaired)
	crash_site.set("coupling_taken", found_part or repaired)
	crash_site.queue_redraw()
	boy.visible = card >= CARDS.size()
	$HUD.visible = card >= CARDS.size()
	queue_redraw()


func _process(delta: float) -> void:
	if card >= CARDS.size():
		if walking:
			var step := delta * 140.0
			var dist := boy_pos.distance_to(boy_target)
			if dist <= step:
				boy_pos = boy_target
				walking = false
			else:
				boy_pos += (boy_target - boy_pos).normalized() * step
			boy.position = boy_pos
		boy.set("stride", walking)
		_update_hover()


func _update_hover() -> void:
	if close_up_open or logbook.visible:
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
		prompt_label.text = ""
		return

	var mpos := get_local_mouse_position()
	var found := ""
	for k: String in HOTSPOTS:
		if HOTSPOTS[k].rect.has_point(mpos):
			found = k
			break

	if not found.is_empty():
		prompt_label.text = HOTSPOTS[found].label
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)
	else:
		prompt_label.text = ""
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_fullscreen"):
		var window := get_window()
		window.mode = Window.MODE_WINDOWED if window.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
	elif event.is_action_pressed("restart"):
		_restart()
	elif card < CARDS.size() and (event.is_action_pressed("advance") or (event is InputEventMouseButton and event.pressed and event.button_index == 1)):
		card += 1
		_update_page()
	elif event.is_action_pressed("interact"):
		if close_up_open or logbook.visible:
			return
		var mpos := get_local_mouse_position()
		for k: String in HOTSPOTS:
			if HOTSPOTS[k].rect.has_point(mpos):
				_interact(k)
				break


func _restart() -> void:
	card = 0
	tool_selected = false
	has_part = false
	found_part = false
	repaired = false
	inspected_hatch = false
	close_up_open = false
	close_up_panel.hide()
	logbook.hide()
	clues.clear()
	boy_pos = BOY_START
	boy_target = BOY_START
	boy.position = boy_pos
	walking = false
	feedback_text = ""
	_update_ui_state()
	_update_page()


func _interact(hotspot: String) -> void:
	match hotspot:
		"hatch":
			boy_target = Vector2(432, 504)
			walking = true
			await get_tree().create_timer(0.4).timeout
			if card < CARDS.size():
				return
			inspected_hatch = true
			close_up_open = true
			logbook.hide()
			_remember("Power hatch: The missing copper coupling has two ceramic terminals.")
			_show_close_up()
		"skid":
			boy_target = Vector2(200, 530)
			walking = true
			feedback_text = "Deep furrow marks trailing off toward the upper ridge. Metal debris sheared off along the path."
			_remember("Skid marks: The furrows and scattered metal lead toward the upper ridge.")
		"crater_deep":
			boy_target = Vector2(650, 460)
			walking = true
			if not inspected_hatch:
				feedback_text = "The crater is filled with shadows and scattered rocks. I don't know what I'm searching for yet."
			elif found_part or repaired:
				feedback_text = "The rocky hollow is empty now. I have the coupling."
			else:
				found_part = true
				crash_site.set("coupling_taken", true)
				crash_site.queue_redraw()
				feedback_text = "I spotted a copper glint caught under a boulder edge! The power coupling! It's bent, but the dual ceramic terminals are intact."
				_remember("Coupling recovered: Bent, but both ceramic terminals are intact.")
		"crater_near":
			boy_target = Vector2(750, 520)
			walking = true
			feedback_text = "Just a shallow impact depression. Only fine dust and small pebbles here."
		"boulders":
			boy_target = Vector2(850, 440)
			walking = true
			feedback_text = "Rugged boulders along the ridge. A scrap of thermal foil is snagged on the rocks."
			_remember("Rocky ridge: A scrap of thermal foil is caught on the rocks.")
		"soil":
			boy_target = Vector2(480, 560)
			walking = true
			if tool_selected:
				feedback_text = "I scrape Dad's modified trowel scoop against the ground. Screeech! The pale crust is hard as stone. Not a crumb loose."
			else:
				feedback_text = "Beneath the thin lunar dust lies a strange, pale, hard crust. Unyielding, like ceramic or hardened cheese rind..."
	_update_ui_state()


func _show_close_up() -> void:
	close_up_panel.show()
	if repaired:
		close_up_desc.text = "POWER RESTORED\nThe salvaged coupling is seated securely. The navigation systems hum softly."
		socket_button.text = "Coupling Fixed"
		socket_button.disabled = true
	elif found_part:
		close_up_desc.text = "POWER JUNCTION PANEL\nThe empty socket waits for the dual-terminal power coupling.\nYou are holding the recovered coupling."
		socket_button.text = "Insert Power Coupling"
		socket_button.disabled = false
	else:
		close_up_desc.text = "POWER JUNCTION PANEL\nThe primary coupling snapped off during the crash!\nThe dual-terminal socket is empty.\nI need to search along the crash skid trail for the missing copper coupling."
		socket_button.text = "Requires Coupling"
		socket_button.disabled = true


func _on_socket_pressed() -> void:
	if found_part and not repaired:
		repaired = true
		found_part = false
		_show_close_up()
		feedback_text = "The power junction sparks, hums to life, and the capsule's exterior lights flick on! Mission salvaged."
		_update_ui_state()
		_update_page()


func _on_close_pressed() -> void:
	close_up_open = false
	close_up_panel.hide()
	_update_ui_state()


func _remember(clue: String) -> void:
	if not clues.has(clue):
		clues.append(clue)


func _toggle_logbook() -> void:
	if card < CARDS.size() or close_up_open:
		return
	logbook.visible = not logbook.visible
	log_entries.text = "\n\n".join(clues) if not clues.is_empty() else "No clues written down yet."
	_update_ui_state()


func _on_tool_toggled(toggled: bool) -> void:
	tool_selected = toggled
	if tool_selected:
		feedback_text = "I hold Dad's modified harvest tool. Let's inspect the ground."
	else:
		feedback_text = "I stowed the harvesting tool."
	_update_ui_state()


func _update_ui_state() -> void:
	description_label.text = feedback_text
	$HUD/ToolButton.set_pressed_no_signal(tool_selected)
	$HUD/ToolButton.visible = not repaired
	$HUD/ToolButton.disabled = close_up_open or logbook.visible
	logbook_button.disabled = close_up_open
	logbook_button.text = "Close Logbook" if logbook.visible else "Logbook"
	$HUD/StatusLabel.text = "Holding: Power Coupling" if found_part else ("Status: Systems Online! (F11 Fullscreen)" if repaired else ("Find the missing coupling" if inspected_hatch else ""))
	if repaired:
		$HUD/StatusLabel.add_theme_color_override("font_color", Color("f1dbad"))
		$HUD/ReplayButton.show()
	else:
		$HUD/StatusLabel.add_theme_color_override("font_color", Color("c0a88a"))
		$HUD/ReplayButton.hide()


func _draw() -> void:
	var viewing_story := card < CARDS.size()
	if viewing_story:
		draw_string(title_font, Vector2(42, 45), "What the Moon Keeps", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, PAPER)
		var chapter := CARD_CHAPTER[card]
		var heading = "%02d  /  %s" % [chapter + 1, CHAPTERS[chapter].to_upper()]
		var heading_width := body_font.get_string_size(heading, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		draw_string(body_font, Vector2(1238 - heading_width, 43), heading, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, MUTED)
		draw_line(Vector2(42, 55), Vector2(1238, 55), Color("67533e"))
		var lines := CARDS[card].split("\n")
		for i in range(lines.size()):
			draw_string(title_font, Vector2(48, 620 + 29 * i), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, PAPER)
		for i in range(CARDS.size()):
			draw_circle(Vector2(51 + 17 * i, 685), 3.5, PAPER if i == card else Color("67533e"), true, -1, true)
		var next_text := "STEP OUT [Click/Space] >" if card == CARDS.size() - 1 else "CONTINUE [Click/Space] >"
		draw_string(body_font, Vector2(1050, 680), next_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, PAPER)
