extends CanvasLayer
## Everything drawn on top of the world: quest tracker, chat, emotes, items, minimap,
## raised hands, toasts and the lesson dialog. It only asks the GameClient to do things;
## the server decides.

const LessonPanel := preload("res://scripts/ui/lesson_panel.gd")
const Minimap := preload("res://scripts/ui/minimap.gd")
const Glossary := preload("res://scripts/ui/glossary_panel.gd")
const EmoteIcon := preload("res://scripts/ui/emote_icon.gd")
const HatIcon := preload("res://scripts/ui/hat_icon.gd")

var world: Node2D
var client: GameClient
var root: Control
var quest_title: Label
var quest_sub: Label
var quest_step: Label
var _quest_target := Vector2.ZERO
var area_label: Label
var stats_label: Label
var chat_log: VBoxContainer
var chat_input: LineEdit
var toasts: VBoxContainer
var items_row: HBoxContainer
var hands_box: VBoxContainer
var hands_panel: PanelContainer
var gate_panel: PanelContainer
var gate_title: Label
var gate_text: Label
var gate_help: Label
var hand_button: Button
var sound_button: Button
var lesson_panel: Control
var glossary: Control
var near_animal_id := ""
var _hand_up := false
var _celebrated := false
var _area_tween: Tween
var _parts_seen: Dictionary = {}
var _parts_ready := false


func setup(w: Node2D) -> void:
	world = w
	client = w.client
	layer = 10


func _ready() -> void:
	root = Control.new()
	UiKit.fill(root)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UiKit.make_theme()
	add_child(root)
	_build_top_left()
	_build_top_right()
	_build_bottom()
	_build_overlays()
	client.state_changed.connect(_refresh)
	client.roster_changed.connect(_refresh_roster)
	client.chat_received.connect(_on_chat)
	client.hint_received.connect(_on_hint)
	client.event.connect(_on_event)
	client.notice.connect(func(code): toast(Content.ui("notice_" + code), UiKit.BAD))
	_refresh()
	_refresh_roster()


# ------------------------------------------------------------------ layout

func _build_top_left() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	quest_title = UiKit.label("", 20, UiKit.ACCENT, true)
	quest_title.custom_minimum_size.x = 330
	quest_sub = UiKit.label("", 16, UiKit.INK, true)
	quest_sub.custom_minimum_size.x = 330
	quest_step = UiKit.label("", 14, Color("b9b1d9"))
	box.add_child(quest_step)
	box.add_child(quest_title)
	box.add_child(quest_sub)
	items_row = HBoxContainer.new()
	items_row.add_theme_constant_override("separation", 4)
	box.add_child(items_row)
	var p := UiKit.panel(box)
	UiKit.anchor(p, 0, 0, 12, 12, 12, 12)
	root.add_child(p)
	area_label = UiKit.label("", 30, Color.WHITE)
	area_label.add_theme_color_override("font_outline_color", Art.OUTLINE)
	area_label.add_theme_constant_override("outline_size", 8)
	UiKit.anchor(area_label, 0.5, 0, -300, 22, 300, 70)
	area_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	area_label.modulate.a = 0.0
	area_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(area_label)


func _build_top_right() -> void:
	var col := VBoxContainer.new()
	UiKit.anchor(col, 1, 0, -232, 12, -12, 12)
	var mm := Minimap.new()
	mm.setup(world)
	mm.custom_minimum_size = Vector2(220, 158)
	col.add_child(mm)
	stats_label = UiKit.label("", 15, UiKit.INK, true)
	col.add_child(UiKit.panel(stats_label))
	hands_box = VBoxContainer.new()
	hands_box.add_theme_constant_override("separation", 4)
	hands_panel = UiKit.panel(hands_box)
	hands_panel.visible = false
	col.add_child(hands_panel)
	root.add_child(col)


func _build_bottom() -> void:
	var left := VBoxContainer.new()
	UiKit.anchor(left, 0, 1, 12, -222, 442, -12)
	chat_log = VBoxContainer.new()
	chat_log.add_theme_constant_override("separation", 1)
	chat_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chat_log.alignment = BoxContainer.ALIGNMENT_END
	left.add_child(chat_log)
	chat_input = LineEdit.new()
	chat_input.placeholder_text = Content.ui("chat_placeholder")
	chat_input.max_length = GameServer.MAX_CHAT
	chat_input.text_submitted.connect(_on_chat_submit)
	left.add_child(chat_input)
	root.add_child(left)
	var right := HBoxContainer.new()
	UiKit.anchor(right, 1, 1, -560, -62, -12, -12)
	right.add_theme_constant_override("separation", 6)
	for i in 6:
		var e := EmoteIcon.new()
		e.index = i
		e.pressed.connect(func(): client.emote(i))
		right.add_child(e)
	hand_button = UiKit.button(Content.ui("raise_hand"), toggle_hand)
	right.add_child(hand_button)
	right.add_child(UiKit.button(Content.ui("glossary_button"), toggle_glossary))
	sound_button = UiKit.button(Content.ui("sound_off" if not Sfx.muted else "sound_on"), toggle_sound)
	right.add_child(sound_button)
	right.add_child(UiKit.button(Content.ui("leave"), _leave))
	root.add_child(right)
	toasts = VBoxContainer.new()
	UiKit.anchor(toasts, 0.5, 0, -220, 80, 220, 90)
	toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(toasts)


func _build_overlays() -> void:
	var gv := VBoxContainer.new()
	gate_title = UiKit.label("", 20, UiKit.ACCENT, true)
	gate_text = UiKit.label("", 17, UiKit.INK, true)
	gate_help = UiKit.label("", 16, Color("9be4ff"), true)
	for l in [gate_title, gate_text, gate_help]:
		l.custom_minimum_size.x = 420
		gv.add_child(l)
	gate_panel = UiKit.panel(gv)
	UiKit.anchor(gate_panel, 0.5, 1, -230, -260, 230, -80)
	gate_panel.visible = false
	root.add_child(gate_panel)
	lesson_panel = LessonPanel.new()
	lesson_panel.setup(self)
	lesson_panel.collection_started.connect(_refresh_quest)
	lesson_panel.visible = false
	root.add_child(lesson_panel)
	glossary = Glossary.new()
	glossary.visible = false
	root.add_child(glossary)


# ------------------------------------------------------------------ queries used by the world

func blocks_input() -> bool:
	return lesson_panel.visible or glossary.visible or chat_input.has_focus()


func lesson_open() -> bool:
	return lesson_panel.visible


func compass_target() -> Vector2:
	return _quest_target


func set_near_animal(id: String) -> void:
	near_animal_id = id


func set_near_gate(index: int) -> void:
	if index < 0:
		gate_panel.visible = false
		return
	var g: Dictionary = world.map.gates[index]
	var t: Dictionary = Content.t_world.get("gates", {}).get(g["id"], {})
	gate_title.text = "%s: %s" % [t.get("name", g["id"]), Content.ui("skill_needed", [t.get("skill", "?")])]
	gate_text.text = t.get("locked", "")
	gate_help.text = t.get("help", "")
	gate_panel.visible = true


func show_area(area: String) -> void:
	area_label.text = Content.t_world.get("areas", {}).get(area, area)
	if area.begins_with("secret"):
		toast(Content.ui("secret_found"), UiKit.ACCENT)
	area_label.pivot_offset = area_label.size / 2.0
	if _area_tween != null:
		_area_tween.kill()
	area_label.modulate.a = 1.0
	_area_tween = create_tween()
	_area_tween.tween_interval(2.0)
	_area_tween.tween_property(area_label, "modulate:a", 0.0, 1.0)


# ------------------------------------------------------------------ actions

func interact() -> void:
	if near_animal_id != "":
		open_for_placement(near_animal_id)


func open_for_placement(placement_id: String) -> void:
	for lid in Content.lesson_order:
		if Content.lessons[lid]["at"] == placement_id:
			lesson_panel.open(lid)
			return


func toggle_hand() -> void:
	_hand_up = not _hand_up
	Sfx.play("hand")
	client.raise_hand(_hand_up)
	hand_button.text = Content.ui("lower_hand") if _hand_up else Content.ui("raise_hand")
	toast(Content.ui("hand_up") if _hand_up else Content.ui("hand_down"), UiKit.INK)


func cycle_hat() -> void:
	var hats: Array = client.state.get("hats", [])
	if hats.is_empty():
		return
	var cur: String = client.state.get("hat", "")
	var i := hats.find(cur)
	client.set_hat("" if i == hats.size() - 1 else hats[i + 1])


func toggle_sound() -> void:
	Sfx.set_muted(not Sfx.muted)
	sound_button.text = Content.ui("sound_on" if Sfx.muted else "sound_off")


func toggle_glossary() -> void:
	glossary.visible = not glossary.visible
	if glossary.visible:
		glossary.refresh()


func focus_chat() -> void:
	chat_input.grab_focus()


func _leave() -> void:
	Net.stop()
	world.main.show_title()


func toast(text: String, color := UiKit.INK) -> void:
	var l := UiKit.label(text, 18, color, true)
	l.custom_minimum_size.x = 420
	var p := UiKit.panel(l)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toasts.add_child(p)
	var tw := create_tween()
	tw.tween_interval(4.5)
	tw.tween_property(p, "modulate:a", 0.0, 0.8)
	tw.tween_callback(p.queue_free)
	while toasts.get_child_count() > 4:
		toasts.get_child(0).queue_free()
		toasts.remove_child(toasts.get_child(0))


# ------------------------------------------------------------------ refreshing

func _refresh() -> void:
	_refresh_quest()
	_refresh_items()
	_toast_new_parts()
	if client.done().has("finale") and not _celebrated:
		_celebrated = true
		_celebrate()


func _refresh_quest() -> void:
	var done := client.done()
	var next := Content.next_lesson(done)
	var mains := Content.main_lessons()
	var n_done := mains.filter(func(id): return done.has(id)).size()
	if next == "":
		_quest_target = Vector2.ZERO
		quest_step.text = Content.ui("all_done_step")
		quest_title.text = Content.ui("all_done")
		quest_sub.text = Content.ui("all_done_sub")
	else:
		var l: Dictionary = Content.lessons[next]
		var animal: String = Content.animal_text(Content.placement(l["at"])["animal"]).get("name", "")
		quest_step.text = Content.ui("journey_step", [n_done + 1 if l.get("main", false) else n_done, mains.size()]) if l.get("main", false) else Content.ui("side_quest")
		quest_title.text = Content.lesson_text(next).get("title", next)
		quest_sub.text = Content.ui("go_to", [animal])
		_quest_target = world.map.placements[l["at"]]["pos"]
		var challenge: Dictionary = l.get("challenge", {})
		if challenge.get("type") == "collect" and lesson_panel.has_started(next):
			var got: Array = client.state.get("parts", {}).get(next, [])
			for part in challenge["parts"]:
				if part["id"] not in got:
					var objective: String = Content.lesson_text(next)["challenge"].get("objective", quest_title.text)
					quest_sub.text = Content.ui("collect_progress", [objective, got.size(), challenge["parts"].size()])
					_quest_target = WorldMap.cell_center(Vector2i(part["at"][0], part["at"][1]))
					return
			quest_sub.text = Content.ui("return_to", [animal])


## Each collected part shows its one-line lesson text. Skipped on the first call so a rejoin does not replay old ones.
func _toast_new_parts() -> void:
	for lid in client.state.get("parts", {}):
		for pid in client.state["parts"][lid]:
			var key := "%s:%s" % [lid, pid]
			if not _parts_seen.has(key):
				_parts_seen[key] = true
				if _parts_ready:
					var text: String = Content.lesson_text(lid).get("challenge", {}).get("parts", {}).get(pid, {}).get("text", "")
					if text != "":
						# Parts can be found in any order, so the count comes from the game, not the text.
						var total: int = Content.lessons[lid]["challenge"]["parts"].size()
						toast("%s (%d/%d)" % [text, client.state["parts"][lid].size(), total], UiKit.ACCENT)
	_parts_ready = true


func _refresh_items() -> void:
	UiKit.clear(items_row)
	var equipped: String = client.state.get("hat", "")
	for hat in client.state.get("hats", []):
		var icon := HatIcon.new()
		icon.hat = hat
		icon.equipped = hat == equipped
		icon.tooltip_text = _hat_name(hat) + "\n" + Content.ui("click_to_wear")
		icon.pressed.connect(func(): client.set_hat("" if hat == equipped else hat))
		items_row.add_child(icon)


func _hat_name(hat: String) -> String:
	for lid in Content.lesson_order:
		if Content.lessons[lid].get("hat", "") == hat:
			return Content.lesson_text(lid).get("reward", {}).get("name", hat)
	return Content.ui("hat_" + hat)


func _refresh_roster() -> void:
	var online := client.roster.size()
	var finished := 0
	for e in client.roster.values():
		if e["finished"]:
			finished += 1
	stats_label.text = Content.ui("stats", [online, finished, client.team.get("blossoms", 0), client.state.get("fireflies", []).size(), client.state.get("acorns", []).size()])
	if Net.mode == Net.Mode.HOST:
		stats_label.text += "\n" + Content.ui("hosting", [", ".join(Net.local_addresses().map(func(a): return "%s:%d" % [a, Net.DEFAULT_PORT]))])
	UiKit.clear(hands_box)
	var any := false
	for id in client.roster:
		var e: Dictionary = client.roster[id]
		if not e["hand"] or id == client.my_id:
			continue
		any = true
		var lid: String = e["lesson"]
		var row := HBoxContainer.new()
		var title: String = Content.lesson_text(lid).get("title", lid)
		var l := UiKit.label("%s: %s" % [e["name"], title], 14, UiKit.ACCENT, true)
		l.custom_minimum_size.x = 120
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		if client.done().has(lid) or client.is_mentor:
			row.add_child(UiKit.button(Content.ui("send_hint"), func(): _send_hint(id, lid)))
		hands_box.add_child(row)
	if any:
		hands_box.add_child(UiKit.label(Content.ui("hands_help"), 13, Color("b9b1d9"), true))
		hands_box.move_child(hands_box.get_child(hands_box.get_child_count() - 1), 0)
	hands_panel.visible = any


func _send_hint(target: int, lesson: String) -> void:
	var n: int = Content.lesson_text(lesson).get("hints", []).size()
	if n > 0:
		client.send_hint(target, lesson, randi() % n)
		toast(Content.ui("hint_sent"), UiKit.GOOD)


func _on_hint(from_peer: int, lesson: String, index: int) -> void:
	var from: String = client.roster.get(from_peer, {}).get("name", "?")
	var hints: Array = Content.lesson_text(lesson).get("hints", [])
	if index >= 0 and index < hints.size():
		toast(Content.ui("hint_from", [from, hints[index]]), Color("9be4ff"))


func _on_event(kind: String, peer: int, lesson: String) -> void:
	if kind != "lesson_done":
		return
	var who: String = client.roster.get(peer, {}).get("name", "?")
	var title: String = Content.lesson_text(lesson).get("title", lesson)
	if peer != client.my_id:
		toast(Content.ui("someone_finished", [who, title]), UiKit.GOOD)
	_add_chat_line(Content.ui("someone_finished", [who, title]), UiKit.GOOD)


func _on_chat(peer: int, text: String) -> void:
	_add_chat_line("%s: %s" % [client.roster.get(peer, {}).get("name", "?"), text], UiKit.INK)


func _add_chat_line(text: String, color: Color) -> void:
	var l := UiKit.label(text, 15, color, true)
	l.custom_minimum_size.x = 420
	l.add_theme_color_override("font_outline_color", Art.OUTLINE)
	l.add_theme_constant_override("outline_size", 5)
	chat_log.add_child(l)
	while chat_log.get_child_count() > 7:
		chat_log.get_child(0).queue_free()
		chat_log.remove_child(chat_log.get_child(0))


func _on_chat_submit(text: String) -> void:
	chat_input.text = ""
	if text.strip_edges() == "":
		chat_input.release_focus()   # Enter on an empty box leaves the chat
		return
	client.say(text)
	chat_input.call_deferred("grab_focus")   # stay in the box for a follow-up; Esc leaves


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if chat_input.has_focus():
			chat_input.release_focus()
		elif glossary.visible:
			glossary.visible = false
		elif lesson_panel.visible:
			lesson_panel.close()


func _celebrate() -> void:
	toast(Content.ui("finale_toast"), UiKit.ACCENT)
	var burst := CPUParticles2D.new()
	burst.amount = 120
	burst.lifetime = 3.0
	burst.one_shot = true
	burst.explosiveness = 0.9
	burst.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	burst.emission_sphere_radius = 30.0
	burst.direction = Vector2(0, -1)
	burst.spread = 70.0
	burst.initial_velocity_min = 200.0
	burst.initial_velocity_max = 420.0
	burst.gravity = Vector2(0, 500)
	burst.scale_amount_min = 4.0
	burst.scale_amount_max = 8.0
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color("ffd23f"), Color("ff7ab6"), Color("6ab7ff"), Color("5fd068")])
	burst.color_initial_ramp = grad
	burst.emitting = true
	world.add_child(burst)
	burst.position = world.my_pos + Vector2(0, -40)


func bot_ui(step: Dictionary) -> void:
	match step.get("show", ""):
		"lesson":
			lesson_panel.open(step["id"])
			if step.has("page"):
				lesson_panel.show_page(int(step["page"]))
		"glossary":
			toggle_glossary()
		"close":
			lesson_panel.close()
			glossary.visible = false
		"hint_panel":
			pass
