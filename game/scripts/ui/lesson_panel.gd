extends Control
## The lesson dialog. Talk first, then show the steps and challenge.
## Everything shown comes from the data files. Ticking a step, passing a challenge and finishing
## are all requests to the server; this panel only shows what the server accepted.

signal collection_started

const PAGES := ["talk", "work"]

var hud: Node
var client: GameClient
var lesson := ""
var page := 0
var story_index := 0
var os_name := "linux"
var title_label: Label
var body: VBoxContainer
var scroll: ScrollContainer
var portrait: Control
var _introduced := {}       # Picking up an item doesn't mean we've met its animal.
var _reviewing := false
var _finishing := false
var _last_result := ""       # text shown after the last challenge attempt
var _order_pick: Array = []
var _order_shuffle: Array = []
var _term_index := 0
var _term_typed: Array = []
var _term_log := ""
var _quiz_buttons: Array = []
var _last_finish_try := -10000
var _status_label: Label
var _term_out: Label
var _term_input: LineEdit


class Portrait extends Control:
	var art: Dictionary = {}
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		if art.is_empty():
			return
		var big := art.duplicate()
		big["scale"] = float(art.get("scale", 1.0)) * 2.3
		Art.animal(self, big, _t, 1, Vector2(size.x / 2.0, size.y - 10))


func setup(h: Node) -> void:
	hud = h
	client = h.client


func _ready() -> void:
	UiKit.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	UiKit.fill(shade)
	add_child(shade)
	var center := CenterContainer.new()
	UiKit.fill(center)
	add_child(center)
	var frame := VBoxContainer.new()
	frame.custom_minimum_size = Vector2(980, 600)
	var head := HBoxContainer.new()
	title_label = UiKit.label("", 26, UiKit.ACCENT)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title_label)
	head.add_child(UiKit.button(Content.ui("close") + " (Esc)", close))
	frame.add_child(head)
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(950, 470)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(body)
	frame.add_child(scroll)
	center.add_child(UiKit.panel(frame))
	client.state_changed.connect(_on_state)
	client.lesson_result.connect(_on_result)


func lesson_text() -> Dictionary:
	return Content.lesson_text(lesson)


func _structure() -> Dictionary:
	return Content.lessons[lesson]


func _is_locked() -> bool:
	for r in _structure().get("requires", []):
		if not client.done().has(r):
			return true
	return false


func _done() -> bool:
	return client.done().has(lesson)


func has_started(id: String) -> bool:
	return _introduced.has(id) or not client.state.get("steps", {}).get(id, []).is_empty()


func open(lesson_id: String) -> void:
	lesson = lesson_id
	os_name = client.os_name if client.os_name != "" else _detect_os()
	var animal := Content.animal_text(Content.placement(_structure()["at"])["animal"])
	title_label.text = "%s: %s" % [animal.get("name", ""), lesson_text().get("title", lesson)]
	story_index = 0
	_reviewing = _done()
	_finishing = false
	_last_finish_try = -10000
	_last_result = ""
	_order_pick = []
	_order_shuffle = []
	_term_index = 0
	_term_typed = []
	_term_log = ""
	visible = true
	show_page(1 if not _done() and not _is_locked() and has_started(lesson) else 0)


func _detect_os() -> String:
	match OS.get_name():
		"Windows":
			return "windows"
		"macOS":
			return "macos"
	return "linux"


func close() -> void:
	visible = false


func _step_count() -> int:
	return int(_structure().get("steps", 0))


func _steps_ticked() -> int:
	return client.state.get("steps", {}).get(lesson, []).size()


func _challenge_type() -> String:
	return _structure().get("challenge", {}).get("type", "none")


func _challenge_ok() -> bool:
	if _challenge_type() == "none":
		return true
	if _challenge_type() == "collect":
		var got: Array = client.state.get("parts", {}).get(lesson, [])
		for p in _structure()["challenge"]["parts"]:
			if p["id"] not in got:
				return false
		return true
	return client.state.get("challenge_ok", {}).get(lesson, false)


func _ready_to_finish() -> bool:
	return _steps_ticked() >= _step_count() and _challenge_ok()


func show_page(n: int) -> void:
	var keep := scroll.scroll_vertical if n == page and (not _done() or _reviewing) else 0
	page = clampi(n, 0, PAGES.size() - 1)
	UiKit.clear(body)
	_status_label = null
	if PAGES[page] == "talk":
		_build_talk()
	else:
		if _challenge_type() == "collect" and not _introduced.has(lesson):
			_introduced[lesson] = true
			collection_started.emit()
		_build_work()
	scroll.set_deferred("scroll_vertical", keep)


func _build_work() -> void:
	var collect := _challenge_type() == "collect"
	if _done() and not (collect and _reviewing):
		_build_finish()
		if collect:
			body.add_child(UiKit.button(Content.ui("review"), func():
				_reviewing = true
				show_page(1)))
			return
		body.add_child(HSeparator.new())
	if _step_count() > 0:
		_build_steps()
	if _challenge_type() != "none":
		body.add_child(HSeparator.new())
		_build_challenge()
	if _done():
		return
	if collect:
		if _challenge_ok() and _steps_ticked() < _step_count():
			_add_text(Content.ui("finish_steps"), 17, UiKit.ACCENT)
		_try_auto_finish()
	else:
		body.add_child(HSeparator.new())
		_build_finish()


func _on_state() -> void:
	if not visible:
		return
	if _status_label != null:
		_status_label.text = _status_text()
	_try_auto_finish()
	if page == 1 and _challenge_type() == "collect":
		show_page(1)


func _on_result(l: String, ok: bool, code: String) -> void:
	if l != lesson or not visible or page != 1:
		return
	if _finishing:
		_finishing = false
		if ok:
			show_page(1)
		elif code == "far":
			toast_code(code)
		return
	if not ok and code != "challenge":      # e.g. a step tick refused: not a wrong answer
		toast_code(code)
		return
	var ct: Dictionary = lesson_text().get("challenge", {})
	Sfx.play("right" if ok else "wrong")
	_last_result = ct.get("right", Content.ui("right")) if ok else ct.get("wrong", Content.ui("wrong"))
	_order_pick = []
	show_page(1)


func toast_code(code: String) -> void:
	hud.toast(Content.ui("blocked_" + code), UiKit.BAD)


func _add_text(text: String, size := 20, color := UiKit.INK) -> Label:
	var l := UiKit.label(text, size, color, true)
	l.custom_minimum_size.x = 900
	body.add_child(l)
	return l


# ------------------------------------------------------------------ talk

func _build_talk() -> void:
	var animal_id: String = Content.placement(_structure()["at"])["animal"]
	var animal := Content.animal_text(animal_id)
	var row := HBoxContainer.new()
	portrait = Portrait.new()
	portrait.art = Content.animals_art[animal_id]
	portrait.custom_minimum_size = Vector2(240, 330)
	row.add_child(portrait)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var who := UiKit.label("%s the %s" % [animal.get("name", ""), animal.get("species", "")], 20, Color("ffe9a8"))
	col.add_child(who)
	var text: String
	var next_label := Content.ui("next")
	var action: Callable
	if _is_locked():
		var need: Array = []
		for r in _structure()["requires"]:
			if not client.done().has(r):
				need.append(Content.lesson_text(r).get("title", r))
		text = Content.ui("locked_lesson", [", ".join(need)])
		next_label = Content.ui("close")
		action = close
	elif _done():
		text = "%s\n\n%s" % [lesson_text().get("done", ""), animal.get("after", "")]
		next_label = Content.ui("review")
		action = func(): show_page(1)
	else:
		var lines: Array = lesson_text().get("story", [])
		text = lines[mini(story_index, lines.size() - 1)] if lines.size() > 0 else ""
		if story_index >= lines.size() - 1:
			next_label = lesson_text().get("start", Content.ui("lets_go"))
			action = func(): show_page(1)
		else:
			action = func():
				story_index += 1
				show_page(0)
	var bubble := UiKit.label(text, 22, Color("20182f"), true)
	bubble.custom_minimum_size = Vector2(620, 180)
	var bp := PanelContainer.new()
	bp.add_theme_stylebox_override("panel", UiKit.box(Color("fffdf2"), Art.OUTLINE, 14, 3))
	bp.add_child(bubble)
	col.add_child(bp)
	var tagline := UiKit.label(lesson_text().get("tagline", ""), 16, Color("b9b1d9"), true)
	col.add_child(tagline)
	col.add_child(UiKit.button(next_label, action, Vector2(220, 46)))
	row.add_child(col)
	body.add_child(row)


# ------------------------------------------------------------------ steps

func _build_os_row() -> void:
	var os_row := HBoxContainer.new()
	os_row.add_child(UiKit.label(Content.ui("my_system"), 18, Color("b9b1d9")))
	for k in ["windows", "macos", "linux"]:
		var b := UiKit.button(Content.ui("os_" + k), func():
			os_name = k
			client.os_name = k
			show_page(1))
		b.disabled = os_name == k
		os_row.add_child(b)
	body.add_child(os_row)


func _build_steps() -> void:
	var t := lesson_text()
	if lesson != "openfolder":
		_build_os_row()
	for para in t.get("explain", []):
		_add_text(para, 19, Color("d9d3f2"))
	var terms: Array = _structure().get("glossary", [])
	if not terms.is_empty():
		var tr := HBoxContainer.new()
		if t.has("steps_heading") and not _done():
			var heading := UiKit.label(t["steps_heading"], 20, UiKit.ACCENT)
			heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tr.add_child(heading)
		tr.add_child(UiKit.label(Content.ui("words"), 16, Color("b9b1d9")))
		for term in terms:
			if Content.t_glossary.has(term):
				tr.add_child(UiKit.button(Content.t_glossary[term]["term"], func(): hud.glossary.show_term(term)))
		body.add_child(tr)
	body.add_child(HSeparator.new())
	var ticked: Array = client.state.get("steps", {}).get(lesson, [])
	for i in _step_count():
		var cb := Button.new()
		cb.toggle_mode = true
		cb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		cb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cb.custom_minimum_size.x = 900
		cb.button_pressed = i in ticked
		cb.focus_mode = Control.FOCUS_NONE
		cb.add_theme_font_size_override("font_size", 20)
		var text := Content.step_text(lesson, i, os_name)
		cb.text = ("[x] " if cb.button_pressed else "[  ] ") + text
		cb.toggled.connect(func(on):
			cb.text = ("[x] " if on else "[  ] ") + text
			Sfx.play("tick", 1.2 if on else 0.8)
			client.set_step(lesson, i, on))
		if lesson == "openfolder" and i == 4:
			_build_card(t, cb, 2 in ticked or _done())
		else:
			body.add_child(cb)
	if lesson != "openfolder":
		body.add_child(UiKit.label(Content.ui("steps_help"), 15, Color("b9b1d9"), true))


func _build_card(t: Dictionary, confirmation: Button, folder_open: bool) -> void:
	var url := Web.activation_url(client.state.get("activation_url", ""))
	body.add_child(HSeparator.new())
	var heading := HBoxContainer.new()
	heading.add_child(UiKit.label(t["card"], 18, UiKit.ACCENT))
	heading.add_child(UiKit.label(t["card_help"] if folder_open else t["card_locked"], 16))
	body.add_child(heading)
	var row := HBoxContainer.new()
	confirmation.disabled = not folder_open
	confirmation.custom_minimum_size.x = 0
	confirmation.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(confirmation)
	body.add_child(row)
	if folder_open:
		if url.is_empty():
			_add_text(t["card_mentor"], 16, UiKit.ACCENT)
		else:
			row.add_child(UiKit.button(t["activate"], func(): OS.shell_open(url)))
			_add_text(t["check_address"] + " " + url, 16, UiKit.ACCENT)


# ------------------------------------------------------------------ challenge

func _build_challenge() -> void:
	var ct: Dictionary = lesson_text().get("challenge", {})
	if _challenge_ok() and _last_result == "":
		_add_text(Content.ui("challenge_passed"), 22, UiKit.GOOD)
	if _last_result != "":
		_add_text(_last_result, 22, UiKit.GOOD if _challenge_ok() else UiKit.BAD)
	match _challenge_type():
		"quiz":
			_build_quiz(ct)
		"order":
			_build_order(ct)
		"terminal":
			_build_terminal(ct)
		"collect":
			_build_collect(ct)


func _build_quiz(ct: Dictionary) -> void:
	_quiz_buttons = []
	var questions: Array = ct.get("questions", [])
	for qi in questions.size():
		_add_text("%d. %s" % [qi + 1, questions[qi]["q"]], 21, UiKit.ACCENT)
		var group := ButtonGroup.new()
		var row: Array = []
		for oi in questions[qi]["options"].size():
			var b := Button.new()
			b.text = questions[qi]["options"][oi]
			b.toggle_mode = true
			b.button_group = group
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.focus_mode = Control.FOCUS_NONE
			b.custom_minimum_size = Vector2(880, 40)
			body.add_child(b)
			row.append(b)
		_quiz_buttons.append(row)
	body.add_child(UiKit.button(Content.ui("check_answers"), _submit_quiz, Vector2(220, 46)))


func _submit_quiz() -> void:
	var answers: Array = []
	for row in _quiz_buttons:
		var pick := -1
		for i in row.size():
			if row[i].button_pressed:
				pick = i
		if pick < 0:
			hud.toast(Content.ui("answer_all"), UiKit.BAD)
			return
		answers.append(pick)
	client.submit(lesson, answers)


func _build_order(ct: Dictionary) -> void:
	var items: Array = ct.get("items", [])
	_add_text(ct.get("intro", ""), 19, Color("d9d3f2"))
	if _order_shuffle.size() != items.size():
		_order_shuffle = range(items.size())
		_order_shuffle.shuffle()
		if _order_shuffle == range(items.size()):
			_order_shuffle.reverse()
	for n in _order_pick.size():
		_add_text("%d. %s" % [n + 1, items[_order_pick[n]]], 20, UiKit.GOOD)
	for idx in _order_shuffle:
		if idx in _order_pick:
			continue
		var b := UiKit.button(items[idx], func(): _pick_order(idx, items.size()))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(880, 40)
		body.add_child(b)
	body.add_child(UiKit.button(Content.ui("start_over"), func():
		_order_pick = []
		_last_result = ""
		show_page(1)))


func _pick_order(idx: int, total: int) -> void:
	_order_pick.append(idx)
	_last_result = ""
	if _order_pick.size() == total:
		client.submit(lesson, _order_pick.duplicate())
	else:
		show_page(1)


func _build_terminal(ct: Dictionary) -> void:
	_add_text(ct.get("intro", ""), 19, Color("d9d3f2"))
	var lines: Array = ct.get("lines", [])
	var cmds: Array = _structure()["challenge"]["commands"]
	var screen := PanelContainer.new()
	screen.add_theme_stylebox_override("panel", UiKit.box(Color("0b0816"), Color("5fd068"), 6, 2))
	var v := VBoxContainer.new()
	_term_out = UiKit.label(_term_log, 17, Color("b8ffb8"), true)
	_term_out.custom_minimum_size = Vector2(860, 120)
	v.add_child(_term_out)
	var hint := _term_index < lines.size() and not _term_typed.is_empty() and _term_typed.size() > _term_index
	_term_input = LineEdit.new()
	_term_input.placeholder_text = "$ " + (lines[_term_index].get("hint", "") if (_term_index < lines.size() and hint) else Content.ui("type_command"))
	_term_input.text_submitted.connect(func(text): _run_command(text, ct, cmds))
	_term_input.editable = _term_index < cmds.size() and not _challenge_ok()
	v.add_child(_term_input)
	screen.add_child(v)
	body.add_child(screen)
	if _term_input.editable:
		_term_input.call_deferred("grab_focus")


func _run_command(text: String, ct: Dictionary, cmds: Array) -> void:
	var typed := " ".join(text.strip_edges().split(" ", false))
	if typed == "":
		return
	_term_log += "$ %s\n" % typed
	var lines: Array = ct.get("lines", [])
	var matched := false
	for pattern in cmds[_term_index]["accept"]:
		var re := RegEx.create_from_string(pattern)
		if re != null and re.search(typed) != null:
			matched = true
	if matched:
		_term_typed.append(typed)
		var out: String = lines[_term_index].get("output", "")
		if out != "":
			_term_log += out + "\n"
		_term_index += 1
		if _term_index >= cmds.size():
			client.submit(lesson, _term_typed.duplicate())
			return
	else:
		_term_log += Content.ui("terminal_no", [lines[_term_index].get("hint", "")]) + "\n"
	show_page(1)


func _build_collect(ct: Dictionary) -> void:
	var complete := _challenge_ok()
	if not complete:
		_add_text(ct.get("intro", Content.ui("collect_intro")), 20, Color("d9d3f2"))
	var got: Array = client.state.get("parts", {}).get(lesson, [])
	var row := HBoxContainer.new()
	for p in _structure()["challenge"]["parts"]:
		var label: String = ct.get("parts", {}).get(p["id"], {}).get("label", p["id"])
		var item := UiKit.label(("[x] " if p["id"] in got else "[  ] ") + label, 18, UiKit.GOOD if p["id"] in got else UiKit.INK, true)
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(item)
	body.add_child(row)
	if not complete:
		body.add_child(UiKit.button(ct.get("action", Content.ui("go_collect")), close, Vector2(260, 46)))


# ------------------------------------------------------------------ finish

func _status_text() -> String:
	var parts: Array = []
	if _step_count() > 0:
		parts.append(Content.ui("status_steps", [_steps_ticked(), _step_count()]))
	if _challenge_type() != "none":
		parts.append(Content.ui("status_challenge", [Content.ui("yes_done" if _challenge_ok() else "not_yet")]))
	return "\n".join(parts)


func _build_finish() -> void:
	if _done():
		var reward: Dictionary = lesson_text().get("reward", {})
		_add_text(Content.ui("lesson_done"), 26, UiKit.GOOD)
		if reward.has("name"):
			_add_text(Content.ui("you_got", [reward["name"]]), 22, UiKit.ACCENT)
			_add_text(reward.get("desc", ""), 18, Color("d9d3f2"))
			var hat: String = _structure().get("hat", "")
			if hat != "":
				var icon := _hat_icon(hat)
				body.add_child(icon)
		_add_text(lesson_text().get("done", ""), 21)
		body.add_child(UiKit.button(Content.ui("close"), close, Vector2(200, 46)))
		return
	_status_label = _add_text(_status_text(), 20, UiKit.INK)
	_add_text(Content.ui("finish_intro"), 17, Color("b9b1d9"))
	_try_auto_finish()


## Finishing is implicit: when everything is done the server is asked once (and again after a pause if it said no).
func _try_auto_finish() -> void:
	if not visible or page != 1 or _done() or _is_locked() or _finishing or not _ready_to_finish():
		return
	if Time.get_ticks_msec() - _last_finish_try < 1500:
		return
	_last_finish_try = Time.get_ticks_msec()
	_finishing = true
	client.finish(lesson)


func _hat_icon(hat: String) -> Control:
	var icon: Button = preload("res://scripts/ui/hat_icon.gd").new()
	icon.hat = hat
	icon.custom_minimum_size = Vector2(64, 64)
	icon.disabled = true
	return icon
