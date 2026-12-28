extends Node2D
## Something to walk into: a firefly, a golden acorn, or one part of a lesson challenge.

var kind := "firefly"        # firefly, acorn, part
var key := ""                # what to tell the server: an index or "lesson:part"
var label := ""
var collected := false
var _t := 0.0


func _ready() -> void:
	_t = randf() * 10.0
	z_index = 3


func _process(delta: float) -> void:
	_t += delta
	if Art.in_view(self, Rect2(-100, -80, 200, 96)):
		queue_redraw()


func _draw() -> void:
	if collected:
		return
	var bob := Vector2(0, -22 + sin(_t * 3.0) * 4.0)
	match kind:
		"firefly":
			draw_circle(bob, 16, Color(1, 0.95, 0.4, 0.22))
			draw_circle(bob, 9, Color(1, 0.95, 0.4, 0.4))
			Art.blob(self, bob, 5, 5, Color("fff6a3"), 2.0)
			var wing := sin(_t * 30.0) * 2.0
			draw_colored_polygon(Art.ellipse(bob + Vector2(-6, -5 - wing), 5, 3, 8), Color(1, 1, 1, 0.8))
			draw_colored_polygon(Art.ellipse(bob + Vector2(6, -5 - wing), 5, 3, 8), Color(1, 1, 1, 0.8))
		"acorn":
			draw_circle(bob, 18, Color(1, 0.84, 0.2, 0.3))
			Art.blob(self, bob + Vector2(0, 3), 8, 9, Color("ffc933"), 2.5)
			Art.blob(self, bob + Vector2(0, -5), 9, 5, Color("a8742f"), 2.5)
			draw_line(bob + Vector2(0, -10), bob + Vector2(2, -15), Art.OUTLINE, 3.0)
		"part":
			draw_circle(bob, 24, Color(1, 1, 0.6, 0.25 + 0.1 * sin(_t * 4.0)))
			Art.blob(self, bob, 13, 10, Color("fff3c4"), 3.0)
			draw_line(bob + Vector2(-7, -3), bob + Vector2(7, -3), Art.OUTLINE, 2.0)
			draw_line(bob + Vector2(-7, 2), bob + Vector2(4, 2), Art.OUTLINE, 2.0)
			if label != "":
				var font := ThemeDB.fallback_font
				var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, 15).x
				draw_string_outline(font, Vector2(-w / 2.0, -42 + sin(_t * 3.0) * 4.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Art.OUTLINE)
				draw_string(font, Vector2(-w / 2.0, -42 + sin(_t * 3.0) * 4.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
