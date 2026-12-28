extends Node2D
## Draws one obstacle: a piece of terrain (fog, river, hedge, ravine, thicket, rockfall, cliff, gorge).
## It looks the SAME for every player and never goes away. A player who has learned the skill walks
## through it, and their own avatar shows the skill while they do (see Art.skill_effect).
## The only per-player hint here is the sigil above: a padlock without the skill, a glowing badge with it.
## The real rule is in WorldMap and is checked by the server per player; the sigil is only a hint.

var kind := "fog"
var rect := Rect2()          # pixels
var is_open := false         # true when THIS player has the skill (affects only the sigil)
var _t := 0.0
var _seed := 0
var _hat := ""
var _badge := Node2D.new()


func setup(gate: Dictionary) -> void:
	kind = gate["kind"]
	var r: Rect2i = gate["rect"]
	rect = Rect2(r.position * WorldMap.TILE, r.size * WorldMap.TILE)
	_seed = hash(gate["id"])
	_hat = Content.lessons.get(gate["requires"][0], {}).get("hat", "")
	position = rect.position
	# Keep the static terrain's draw commands when only the badge animates.
	_badge.position = Vector2(rect.size.x / 2.0, -26.0)
	_badge.draw.connect(_sigil)
	add_child(_badge)


func set_open(value: bool) -> void:
	is_open = value
	_badge.queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	if Art.in_view(self, Rect2(Vector2.ZERO, rect.size).grow(72)):
		_badge.queue_redraw()
		if kind not in ["thicket", "rockfall", "cliff"]:
			queue_redraw()


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed
	return rng


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, rect.size)
	match kind:
		"fog":
			_fog(r)
		"river":
			_river(r)
		"hedge":
			_hedge(r)
		"ravine":
			_ravine(r)
		"thicket":
			_thicket(r)
		"rockfall":
			_rockfall(r)
		"cliff":
			_cliff(r)
		"gorge":
			_gorge(r)


func _fog(r: Rect2) -> void:
	var rng := _rng()
	for i in 34:
		var p := Vector2(rng.randf() * r.size.x, rng.randf() * r.size.y)
		p += Vector2(sin(_t * 0.7 + i) * 5.0, cos(_t * 0.5 + i * 1.3) * 4.0)
		var radius := 22.0 + rng.randf() * 16.0
		draw_circle(p, radius, Color(0.86, 0.88, 0.95, 0.52))
		draw_circle(p, radius * 0.7, Color(0.93, 0.94, 0.99, 0.57))


## A deep river: nobody wades it. Skilled players find coin stepping stones under their feet.
func _river(r: Rect2) -> void:
	draw_rect(r, Color("2c6fbd"))
	draw_rect(Rect2(0, 0, 6, r.size.y), Color("1b4a86"))
	draw_rect(Rect2(r.size.x - 6, 0, 6, r.size.y), Color("1b4a86"))
	for row in 9:
		var y := 8.0 + row * (r.size.y - 16.0) / 8.0
		var pts := PackedVector2Array()
		for i in 13:
			var x := 10.0 + i * (r.size.x - 20.0) / 12.0
			pts.append(Vector2(x, y + sin(_t * 2.0 + i * 0.9 + row) * 3.0))
		draw_polyline(pts, Color("8ec5f5"), 2.0, true)
	for edge in [0.0, r.size.x - 3.0]:
		draw_line(Vector2(edge + 1.5, 0), Vector2(edge + 1.5, r.size.y), Art.OUTLINE, 3.0)


## A whispering hedge: thorny, with question marks glowing in it.
func _hedge(r: Rect2) -> void:
	var rng := _rng()
	draw_rect(Rect2(0, 8, r.size.x, r.size.y - 16), Color("123a1c"))
	for row in 2:
		for i in int(r.size.x / 22.0) + 1:
			var c := Vector2(10.0 + i * 22.0 + (row * 11.0), 20.0 + row * 26.0)
			Art.blob(self, c, 17, 17, Color("245c2e") if (i + row) % 2 == 0 else Color("2d7138"), 2.5)
	for i in 14:
		var p := Vector2(rng.randf() * r.size.x, 8.0 + rng.randf() * (r.size.y - 16.0))
		draw_colored_polygon(PackedVector2Array([p + Vector2(-3, 4), p + Vector2(0, -8), p + Vector2(3, 4)]), Color("d9e6c0"))
	var glow := 0.55 + 0.4 * sin(_t * 2.0)
	var font := ThemeDB.fallback_font
	for i in 3:
		var p := Vector2(r.size.x * (0.2 + i * 0.3), r.size.y * 0.55)
		draw_string_outline(font, p, "?", HORIZONTAL_ALIGNMENT_CENTER, 24, 30, 6, Art.OUTLINE)
		draw_string(font, p, "?", HORIZONTAL_ALIGNMENT_CENTER, 24, 30, Color(0.85, 0.6, 1.0, glow))


## A misty ravine: dark, with mist. Skilled players see the path with their spyglass.
func _ravine(r: Rect2) -> void:
	var rng := _rng()
	draw_rect(r, Color("1a1430"))
	for i in 9:
		var y := rng.randf() * r.size.y
		draw_line(Vector2(0, y), Vector2(r.size.x, y + rng.randf_range(-6, 6)), Color("2b2247"), 3.0)
	# Mist drifting in the gap, brighter than the rock so the drop is visible from afar.
	for i in 14:
		var p := Vector2(rng.randf() * r.size.x, rng.randf() * r.size.y)
		p += Vector2(sin(_t * 0.6 + i) * 8.0, cos(_t * 0.4 + i) * 4.0)
		draw_circle(p, 16.0 + rng.randf() * 10.0, Color(0.78, 0.8, 0.92, 0.34))
	# Jagged rims: the ground you would fall from.
	for edge in [0.0, r.size.x]:
		var side := 1.0 if edge == 0.0 else -1.0
		var pts := PackedVector2Array()
		for i in 13:
			var y := r.size.y * i / 12.0
			pts.append(Vector2(edge + side * (7.0 + (i % 2) * 5.0), y))
		pts.append(Vector2(edge + side * 6.0, r.size.y))
		pts.append(Vector2(edge, r.size.y))
		pts.append(Vector2(edge, 0))
		pts.append(Vector2(edge + side * 6.0, 0))
		draw_colored_polygon(pts, Color("6b6357"))
		pts.append(pts[0])
		draw_polyline(pts, Art.OUTLINE, 2.5, true)


## A tangle of branches. Thorny, blocking the way.
func _thicket(r: Rect2) -> void:
	var rng := _rng()
	draw_rect(r, Color("1c3a1b"))
	for i in 18:
		var a := Vector2(rng.randf() * r.size.x, rng.randf() * r.size.y)
		var b := Vector2(rng.randf() * r.size.x, rng.randf() * r.size.y)
		draw_line(a, b, Art.OUTLINE, 8.0, true)
		draw_line(a, b, Color("6b4a2a") if i % 3 else Color("7d5a32"), 4.0, true)
	for i in 22:
		var p := Vector2(rng.randf() * r.size.x, rng.randf() * r.size.y)
		draw_circle(p, 6.0, Art.OUTLINE)
		draw_circle(p, 4.5, Color("4aa356") if i % 2 else Color("3a8a46"))
	for i in 9:
		var p := Vector2(rng.randf() * r.size.x, rng.randf() * r.size.y)
		draw_colored_polygon(PackedVector2Array([p + Vector2(-3, 4), p + Vector2(0, -9), p + Vector2(3, 4)]), Color("e8f0d0"))


## A rockfall: a heap of boulders.
func _rockfall(r: Rect2) -> void:
	var rng := _rng()
	draw_rect(r, Color("5d5a52"))
	for i in 15:
		var c := Vector2(rng.randf() * r.size.x, rng.randf() * r.size.y)
		var radius := 14.0 + rng.randf() * 14.0
		Art.blob(self, c, radius, radius * 0.8, Color("8a8f99").lerp(Color("6b707a"), rng.randf()), 2.5)
		Art.blob(self, c + Vector2(-radius * 0.3, -radius * 0.25), radius * 0.4, radius * 0.25, Color("b4b9c2"), 0.0)


## A cliff face: a sheer wall of strata.
func _cliff(r: Rect2) -> void:
	var rng := _rng()
	draw_rect(r, Color("8a7357"))
	for i in 9:
		var y := i * r.size.y / 9.0
		draw_rect(Rect2(0, y, r.size.x, r.size.y / 9.0), Color("a38a68").lerp(Color("6e5a42"), float(i) / 9.0))
		draw_line(Vector2(0, y), Vector2(r.size.x, y), Color("4d3e2c"), 2.0)
	for i in 14:
		var p := Vector2(rng.randf() * r.size.x, rng.randf() * r.size.y)
		draw_line(p, p + Vector2(rng.randf_range(-6, 6), rng.randf_range(6, 16)), Color("3f3224"), 2.0)
	draw_rect(Rect2(0, 0, r.size.x, 6), Color("5fa04a"))
	for edge in [0.0, r.size.x - 4.0]:
		draw_rect(Rect2(edge, 0, 4, r.size.y), Art.OUTLINE)


## A starless gorge: deep night. Skilled players get a trail of stars.
func _gorge(r: Rect2) -> void:
	var rng := _rng()
	draw_rect(r, Color("141a3d"))
	# Faint far-off cliffs in the night, so the gap has depth.
	for i in 3:
		var y := r.size.y * (0.25 + i * 0.25)
		draw_rect(Rect2(0, y, r.size.x, 3), Color(0.25, 0.3, 0.55, 0.35))
	for i in 46:
		var p := Vector2(rng.randf() * r.size.x, rng.randf() * r.size.y)
		var tw := 0.25 + 0.35 * (0.5 + 0.5 * sin(_t * 1.5 + i))
		draw_circle(p, 1.4 + rng.randf() * 1.0, Color(1, 1, 0.92, tw))
	for edge in [0.0, r.size.x - 6.0]:
		draw_rect(Rect2(edge, 0, 6, r.size.y), Color("3a3f66"))
		draw_rect(Rect2(edge + (5.0 if edge == 0.0 else 0.0), 0, 1.5, r.size.y), Art.OUTLINE)


## The skill sigil: a padlock before you have the skill, the skill's badge glowing once you do.
func _sigil() -> void:
	if is_open:
		var pulse := 0.5 + 0.5 * sin(_t * 3.0)
		_badge.draw_circle(Vector2.ZERO, 26.0 + pulse * 4.0, Color(1.0, 0.85, 0.3, 0.18 + 0.1 * pulse))
		Art.blob(_badge, Vector2.ZERO, 15, 15, Color("fff3c4"), 3.0)
		Art.draw_hat(_badge, _hat, Vector2(0, 8), _t)
	else:
		Art.marker(_badge, "locked", Vector2.ZERO, _t)
