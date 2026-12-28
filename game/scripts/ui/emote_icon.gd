extends Button
## A round button showing one emote picture. The number is the keyboard shortcut.

var index := 0


func _init() -> void:
	custom_minimum_size = Vector2(44, 44)
	focus_mode = Control.FOCUS_NONE


func _ready() -> void:
	tooltip_text = str(index + 1)


func _draw() -> void:
	Art.emote(self, index, size / 2.0 + Vector2(0, -1))
	draw_string(ThemeDB.fallback_font, Vector2(4, 14), str(index + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("b9b1d9"))
