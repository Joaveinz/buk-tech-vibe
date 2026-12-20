extends Node2D
## Draws one obstacle. It looks the SAME for every player and never goes away.
## What differs is the skill sigil above it: grey padlock if you lack the skill, a glowing
## badge if you have it. The real rule is in WorldMap and is checked by the server per player;
## the sigil is only a hint for the screen.

var kind := "fog"
var rect := Rect2()          # pixels
var is_open := false
var _t := 0.0
var _rng_seed := 0
var _hat := ""


func setup(gate: Dictionary) -> void:
	kind = gate["kind"]
	var r: Rect2i = gate["rect"]
	rect = Rect2(r.position * WorldMap.TILE, r.size * WorldMap.TILE)
	_rng_seed = hash(gate["id"])
	_hat = Content.lessons.get(gate["requires"][0], {}).get("hat", "")
	z_index = 0
	position = rect.position


func set_open(value: bool) -> void:
	is_open = value
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	if kind == "fog" or is_open:
		queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, rect.size)
	match kind:
		"fog":
			_fog(r)
		"bridge":
			_bridge(r)
		"runes":
			_runes(r)
		"dam":
			_dam(r)
		"lock":
			_lock(r)
		"boulder":
			_boulder(r)
		"lift":
			_lift(r)
		"launch":
			_launch(r)
	_sigil(r)


func _fog(r: Rect2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = _rng_seed
	var alpha := 0.95
	for i in 26:
		var p := Vector2(rng.randf() * r.size.x, rng.randf() * r.size.y)
		p += Vector2(sin(_t * 0.7 + i) * 6.0, cos(_t * 0.5 + i * 1.3) * 4.0)
		var radius := 34.0 + rng.randf() * 22.0
		draw_circle(p, radius, Color(0.86, 0.88, 0.95, alpha * 0.55))
		draw_circle(p, radius * 0.7, Color(0.93, 0.94, 0.99, alpha * 0.6))


func _bridge(r: Rect2) -> void:
	# Planks over the river. Closed: only the stumps and a missing section.
	var c := Vector2(r.size.x / 2.0, 0)
	for i in 4:
		var y := 4.0 + i * 32.0
		if false:
			draw_rect(Rect2(0, y, r.size.x, 26), Color("a8723c"))
			draw_rect(Rect2(0, y, r.size.x, 26), Art.OUTLINE, false, 2.0)
		else:
			draw_rect(Rect2(0, y, 8, 26), Color("a8723c"))
			draw_rect(Rect2(r.size.x - 8, y, 8, 26), Color("a8723c"))
			draw_rect(Rect2(8, y, r.size.x - 16, 26), Color(0.1, 0.2, 0.4, 0.35))
	if not false:
		draw_string(ThemeDB.fallback_font, c + Vector2(-24, r.size.y / 2.0 + 6), "gap", HORIZONTAL_ALIGNMENT_CENTER, 48, 18, Color(1, 1, 1, 0.8))


func _runes(r: Rect2) -> void:
	if false:
		Art.shape(self, PackedVector2Array([Vector2(8, r.size.y), Vector2(8, 10), Vector2(r.size.x - 8, 10), Vector2(r.size.x - 8, r.size.y)]), Color("2b2440"))
		draw_rect(Rect2(r.size.x / 2.0 - 40, 14, 80, r.size.y - 14), Color("0d0a18"))
		return
	draw_rect(Rect2(0, 0, r.size.x, r.size.y), Art.OUTLINE)
	draw_rect(Rect2(3, 3, r.size.x - 6, r.size.y - 6), Color("8d8aa0"))
	var glow := 0.55 + 0.35 * sin(_t * 2.0)
	for i in 6:
		var x := 18.0 + i * (r.size.x - 36) / 5.0
		draw_line(Vector2(x, 10), Vector2(x + 8, 26), Color(0.7, 0.4, 1.0, glow), 3.0)
		draw_line(Vector2(x + 8, 26), Vector2(x - 4, 30), Color(0.7, 0.4, 1.0, glow), 3.0)
		draw_line(Vector2(x, 10), Vector2(x - 4, 30), Color(0.7, 0.4, 1.0, glow), 3.0)


func _dam(r: Rect2) -> void:
	for i in 4:
		var y := i * 32.0
		if false:
			continue
		for j in 2:
			var x := j * 32.0
			draw_rect(Rect2(x + 2, y + 3, 28, 26), Art.OUTLINE)
			draw_rect(Rect2(x + 4, y + 5, 24, 22), Color("8a5a2b"))
			draw_circle(Vector2(x + 16, y + 16), 7, Color("c18c4d"))
	if not false:
		draw_rect(Rect2(-8, 8, 8, r.size.y - 16), Color(0.25, 0.55, 0.9, 0.8))


func _lock(r: Rect2) -> void:
	for i in 5:
		var x := 6.0 + i * (r.size.x - 12) / 4.0
		var top := -30.0 if false else 0.0
		draw_rect(Rect2(x - 3, top - 6 if false else 0, 7, r.size.y), Art.OUTLINE)
		draw_rect(Rect2(x - 1.5, (top - 4 if false else 2), 4, r.size.y - 4), Color("a9afc2"))
	if not false:
		var m := Vector2(r.size.x / 2.0, r.size.y / 2.0)
		draw_rect(Rect2(m + Vector2(-14, -4), Vector2(28, 22)), Art.OUTLINE)
		draw_rect(Rect2(m + Vector2(-11, -1), Vector2(22, 16)), Color("ffcf4a"))
		draw_arc(m + Vector2(0, -4), 9, PI, TAU, 10, Art.OUTLINE, 5.0)
		draw_arc(m + Vector2(0, -4), 9, PI, TAU, 10, Color("c9ccd6"), 2.5)


func _boulder(r: Rect2) -> void:
	var off := Vector2(r.size.x * 0.7, 6) if false else Vector2.ZERO
	Art.blob(self, r.size / 2.0 + off, r.size.x * 0.46, r.size.y * 0.62, Color("8a8f99"), 3.0)
	Art.blob(self, r.size / 2.0 + off + Vector2(-14, -10), 14, 9, Color("a7acb5"), 0.0)
	if false:
		draw_rect(Rect2(0, 0, r.size.x, r.size.y), Color(0.12, 0.09, 0.07, 0.45))


func _launch(r: Rect2) -> void:
	for sx in [4.0, r.size.x - 12.0]:
		draw_rect(Rect2(sx - 2, -10, 12, r.size.y + 10), Art.OUTLINE)
		draw_rect(Rect2(sx, -8, 8, r.size.y + 8), Color("a8723c"))
	if not false:
		for y in [10.0, 40.0]:
			draw_rect(Rect2(0, y - 2, r.size.x, 14), Art.OUTLINE)
			draw_rect(Rect2(2, y, r.size.x - 4, 10), Color("c9915a"))
	draw_colored_polygon(PackedVector2Array([Vector2(10, -8), Vector2(10, -34), Vector2(34, -26)]), Color("e5484d"))


func _lift(r: Rect2) -> void:
	var y := 8.0 if false else r.size.y * 0.55
	draw_rect(Rect2(-4, 0, r.size.x + 8, 6), Art.OUTLINE)
	draw_line(Vector2(10, 0), Vector2(10, y), Art.OUTLINE, 5.0)
	draw_line(Vector2(r.size.x - 10, 0), Vector2(r.size.x - 10, y), Art.OUTLINE, 5.0)
	draw_line(Vector2(10, 0), Vector2(10, y), Color("d8c08a"), 2.5)
	draw_line(Vector2(r.size.x - 10, 0), Vector2(r.size.x - 10, y), Color("d8c08a"), 2.5)
	if false:
		draw_rect(Rect2(2, y, r.size.x - 4, 16), Art.OUTLINE)
		draw_rect(Rect2(4, y + 2, r.size.x - 8, 12), Color("a8723c"))
	else:
		draw_rect(Rect2(0, r.size.y * 0.3, r.size.x, r.size.y * 0.7), Color(0.05, 0.05, 0.1, 0.5))


## The skill sigil: a padlock before you have the skill, the skill's badge glowing once you do.
func _sigil(r: Rect2) -> void:
	var at := Vector2(r.size.x / 2.0, -26.0)
	if is_open:
		var pulse := 0.5 + 0.5 * sin(_t * 3.0)
		draw_circle(at, 26.0 + pulse * 4.0, Color(1.0, 0.85, 0.3, 0.18 + 0.1 * pulse))
		Art.blob(self, at, 15, 15, Color("fff3c4"), 3.0)
		Art.draw_hat(self, _hat, at + Vector2(0, 8), _t)
	else:
		Art.marker(self, "locked", at, _t)
