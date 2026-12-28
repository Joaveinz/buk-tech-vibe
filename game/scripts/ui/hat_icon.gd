extends Button
## An item you own. Click to wear it (or take it off). The yellow frame shows what you wear now.

var hat := ""
var equipped := false


func _init() -> void:
	custom_minimum_size = Vector2(40, 40)
	focus_mode = Control.FOCUS_NONE


func _draw() -> void:
	if equipped:
		draw_rect(Rect2(Vector2.ZERO, size), UiKit.ACCENT, false, 3.0)
	Art.draw_hat(self, hat, Vector2(size.x / 2.0, size.y * 0.62), 0.0)
