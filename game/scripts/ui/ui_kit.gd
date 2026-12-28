class_name UiKit
extends RefCounted
## A little toolbox so every screen looks the same: one theme, plus short helpers for labels and buttons.

const INK := Color("f4f1ff")
const PANEL := Color("231a3a")
const PANEL_EDGE := Color("8f7bdc")
const ACCENT := Color("ffd23f")
const GOOD := Color("5fd068")
const BAD := Color("ff7b7b")


static func box(bg: Color, edge := PANEL_EDGE, radius := 10, border := 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = edge
	sb.set_border_width_all(border)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


static func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 18
	t.set_stylebox("panel", "PanelContainer", box(Color(PANEL, 0.94)))
	t.set_stylebox("panel", "Panel", box(Color(PANEL, 0.94)))
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var bg := Color("3b2d66")
		match state:
			"hover":
				bg = Color("5440a0")
			"pressed":
				bg = Color("2f6b3f")   # also what a ticked toggle button looks like
			"disabled":
				bg = Color("2b2740")
			"focus":
				bg = Color("3b2d66")
		var sb := box(bg, ACCENT if state in ["focus", "pressed"] else PANEL_EDGE, 8, 2)
		sb.content_margin_left = 14
		sb.content_margin_right = 14
		t.set_stylebox(state, "Button", sb)
	t.set_stylebox("hover_pressed", "Button", box(Color("3a8250"), ACCENT, 8, 2))
	t.set_color("font_color", "Button", INK)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color("8a85a3"))
	t.set_stylebox("normal", "LineEdit", box(Color("120d24"), PANEL_EDGE, 6, 2))
	t.set_stylebox("focus", "LineEdit", box(Color("120d24"), ACCENT, 6, 2))
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("font_color", "Label", INK)
	t.set_color("default_color", "RichTextLabel", INK)
	t.set_color("font_color", "CheckBox", INK)
	t.set_color("font_hover_color", "CheckBox", Color.WHITE)
	t.set_constant("separation", "VBoxContainer", 8)
	t.set_constant("separation", "HBoxContainer", 8)
	return t


static func label(text: String, size := 18, color := INK, wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 100
	return l


static func button(text: String, callback: Callable, min_size := Vector2.ZERO) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.pressed.connect(func(): Sfx.play("click"))
	b.pressed.connect(callback)
	b.focus_mode = Control.FOCUS_NONE   # keeps WASD and E working after a click
	return b


static func panel(content: Control, bg := PANEL) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(Color(bg, 0.94)))
	p.add_child(content)
	return p


static func clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()


## Fill the whole screen (or the parent control).
static func fill(c: Control) -> void:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Pin a control to a point of the screen. ax, ay: 0 = left/top, 0.5 = middle, 1 = right/bottom.
## The four numbers are distances from that point. The control grows away from the edge it is pinned to.
static func anchor(c: Control, ax: float, ay: float, left: float, top: float, right: float, bottom: float) -> void:
	c.anchor_left = ax
	c.anchor_right = ax
	c.anchor_top = ay
	c.anchor_bottom = ay
	c.offset_left = left
	c.offset_right = right
	c.offset_top = top
	c.offset_bottom = bottom
	c.grow_horizontal = Control.GROW_DIRECTION_BEGIN if ax == 1.0 else (Control.GROW_DIRECTION_BOTH if ax == 0.5 else Control.GROW_DIRECTION_END)
	c.grow_vertical = Control.GROW_DIRECTION_BEGIN if ay == 1.0 else (Control.GROW_DIRECTION_BOTH if ay == 0.5 else Control.GROW_DIRECTION_END)
