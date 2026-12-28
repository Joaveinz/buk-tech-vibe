extends Node2D
## The shared goal. Every lesson finished by anyone on this server adds a blossom,
## and every traveller who finishes the whole journey hangs a lantern.

var blossoms := 0
var lanterns := 0
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	if Art.in_view(self, Rect2(-112, -180, 224, 220)):
		queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	Art.shadow(self, 50.0)
	# trunk
	draw_colored_polygon(PackedVector2Array([Vector2(-16, 0), Vector2(-9, -70), Vector2(9, -70), Vector2(16, 0)]), Art.OUTLINE)
	draw_colored_polygon(PackedVector2Array([Vector2(-13, -2), Vector2(-6, -68), Vector2(6, -68), Vector2(13, -2)]), Color("7a4f2a"))
	# canopy
	for p in [Vector2(-34, -92), Vector2(34, -92), Vector2(0, -120), Vector2(-20, -128), Vector2(22, -126), Vector2(0, -96)]:
		Art.blob(self, p, 38, 30, Color("2f7d3a"), 3.0)
	for p in [Vector2(-26, -110), Vector2(14, -134), Vector2(30, -100)]:
		draw_colored_polygon(Art.ellipse(p, 16, 10, 12), Color("4aa356"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for i in mini(blossoms, 80):
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf())
		var p := Vector2(0, -108) + Vector2(cos(a) * 66 * r, sin(a) * 40 * r)
		draw_circle(p, 5.0, Art.OUTLINE)
		draw_circle(p, 3.6, Color("ff9ecb") if i % 3 else Color.WHITE)
	for i in mini(lanterns, 30):
		var x := -60.0 + (i % 10) * 13.3
		var y := -68.0 + (i / 10) * 16.0
		draw_line(Vector2(x, y - 12), Vector2(x, y - 4), Art.OUTLINE, 2.0)
		Art.blob(self, Vector2(x, y), 4.5, 6, Color("ffcf4a"), 1.5)
		draw_circle(Vector2(x, y), 12.0, Color(1, 0.85, 0.3, 0.13 + 0.05 * sin(_t * 3.0 + i)))
	var text := Content.ui("grove_tree")
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, 17).x
	draw_string_outline(font, Vector2(-w / 2.0, 24), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 5, Art.OUTLINE)
	draw_string(font, Vector2(-w / 2.0, 24), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("ffe9a8"))
