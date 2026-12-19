extends Control
## Plain-language meanings of the words used in the lessons. Open with G.

var list: VBoxContainer
var _focus := ""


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
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(700, 520)
	var head := HBoxContainer.new()
	var title := UiKit.label(Content.ui("glossary_title"), 26, UiKit.ACCENT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(UiKit.button(Content.ui("close"), func(): visible = false))
	box.add_child(head)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(680, 450)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	box.add_child(scroll)
	var panel := UiKit.panel(box)
	center.add_child(panel)


func show_term(term: String) -> void:
	_focus = term
	visible = true
	refresh()


func refresh() -> void:
	UiKit.clear(list)
	var terms: Dictionary = Content.t_glossary
	var keys := terms.keys()
	keys.sort_custom(func(a, b): return str(terms[a]["term"]).naturalnocasecmp_to(str(terms[b]["term"])) < 0)
	for k in keys:
		var name_l := UiKit.label(terms[k]["term"], 20, UiKit.ACCENT if k == _focus else Color("9be4ff"))
		list.add_child(name_l)
		var text := UiKit.label(terms[k]["text"], 17, UiKit.INK, true)
		text.custom_minimum_size.x = 660
		list.add_child(text)
	_focus = ""
