extends Control
## Debug view: every animal, a player in each colour and every hat, drawn at game size.
## Run:  godot --path game -- --gallery picture.png   (used to check that art is readable)

var main: Node
var _t := 0.0


func _ready() -> void:
	UiKit.fill(self)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("6fc15a"))
	var font := ThemeDB.fallback_font
	var i := 0
	for id in Content.animals_art:
		var p := Vector2(80 + (i % 8) * 150, 110 + (i / 8) * 150)
		Art.animal(self, Content.animals_art[id], _t, 1, p)
		var name: String = Content.animal_text(id).get("name", id)
		draw_string_outline(font, p + Vector2(-30, 22), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 5, Art.OUTLINE)
		draw_string(font, p + Vector2(-30, 22), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("ffe9a8"))
		i += 1
	var hats := ["feather", "lantern", "headset", "goggles", "hardhat", "flower", "wizard", "antlers", "crown", "halo", "star", "acorn", "firefly"]
	for k in hats.size():
		var p := Vector2(60 + k * 90, 430)
		Art.player(self, k, hats[k], _t, k % 2 == 0, 1, p)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for k in 6:
		Art.emote(self, k, Vector2(60 + k * 50, 600))
	for k in 4:
		Art.marker(self, ["new", "doing", "done", "locked"][k], Vector2(500 + k * 60, 600), _t)


func save_screenshot(file: String) -> void:
	get_viewport().get_texture().get_image().save_png(file)
