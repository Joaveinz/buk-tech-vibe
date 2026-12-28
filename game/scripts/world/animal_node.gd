extends Node2D
## One animal standing in the world: its art, a name tag and a quest marker.

var placement_id := ""
var species := ""
var display_name := ""
var marker := "new"          # new, doing, done, locked
var facing := 1
var art: Dictionary = {}
var highlight := false       # true when the player is close enough to talk
var _t := 0.0


func setup(placement: Dictionary) -> void:
	placement_id = placement["id"]
	species = placement["animal"]
	art = Content.animals_art[species]
	display_name = Content.animal_text(species).get("name", species)
	position = placement["pos"]
	_t = randf() * 10.0


func _process(delta: float) -> void:
	_t += delta
	if Art.in_view(self, Rect2(-112, -180, 224, 220)):
		queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	if highlight:
		draw_colored_polygon(Art.ellipse(Vector2(0, 0), 34, 12), Color(1, 0.9, 0.3, 0.35))
	Art.animal(self, art, _t, facing)
	var height := 66.0 * float(art.get("scale", 1.0))
	if marker != "":
		Art.marker(self, marker, Vector2(0, -height - 20), _t)
	var w := font.get_string_size(display_name, HORIZONTAL_ALIGNMENT_CENTER, -1, 17).x
	draw_string_outline(font, Vector2(-w / 2.0, 20), display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 5, Art.OUTLINE)
	draw_string(font, Vector2(-w / 2.0, 20), display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("ffe9a8"))
	if highlight:
		var tip := Content.ui("press_e")
		var tw := font.get_string_size(tip, HORIZONTAL_ALIGNMENT_CENTER, -1, 15).x
		var ty := -height - 52.0
		draw_string_outline(font, Vector2(-tw / 2.0, ty), tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Art.OUTLINE)
		draw_string(font, Vector2(-tw / 2.0, ty), tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
