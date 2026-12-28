class_name Art
extends RefCounted
## All the drawing for animals, players, hats, emotes and markers. Everything is shapes drawn in
## code (no image files), so there are no licences to track and it stays crisp at any size.
## Every shape gets a dark outline so characters stay readable on any ground.
## Coordinates: (0,0) is the point where the character's feet touch the ground, y goes up as negative.

const OUTLINE := Color("1b1428")
const SKIN := Color("f2c9a0")
const PLAYER_COLORS := [Color("e5484d"), Color("f5a524"), Color("3ec1a3"), Color("3e8fd4"), Color("8e5fd8"), Color("e96bb0"), Color("6fbf3b"), Color("f2e14b")]


## Godot culls drawing, but queue_redraw still rebuilds the shapes in GDScript.
## Keep animation clocks running and include labels and effects in the local bounds.
static func in_view(node: CanvasItem, bounds: Rect2) -> bool:
	return node.is_visible_in_tree() and node.get_viewport_rect().intersects(node.get_global_transform_with_canvas() * bounds)


static var _circles := {}


static func ellipse(center: Vector2, rx: float, ry: float, n := 28) -> PackedVector2Array:
	if not _circles.has(n):
		var pts := PackedVector2Array()
		for i in n:
			pts.append(Vector2.from_angle(TAU * i / n))
		_circles[n] = pts
	return Transform2D(Vector2(rx, 0), Vector2(0, ry), center) * _circles[n]


static func blob(c: CanvasItem, center: Vector2, rx: float, ry: float, color: Color, ow := 2.5) -> void:
	c.draw_colored_polygon(ellipse(center, rx + ow, ry + ow), OUTLINE)
	c.draw_colored_polygon(ellipse(center, rx, ry), color)


static func shape(c: CanvasItem, pts: PackedVector2Array, color: Color, ow := 2.5) -> void:
	c.draw_colored_polygon(pts, color)
	var closed := pts.duplicate()
	closed.append(pts[0])
	c.draw_polyline(closed, OUTLINE, ow, true)


static func thick_line(c: CanvasItem, a: Vector2, b: Vector2, color: Color, width: float) -> void:
	c.draw_line(a, b, OUTLINE, width + 5.0, true)
	c.draw_line(a, b, color, width, true)


static func mirror(pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(Vector2(-p.x, p.y))
	return out


static func shadow(c: CanvasItem, rx: float) -> void:
	c.draw_colored_polygon(ellipse(Vector2(0, 0), rx, rx * 0.3), Color(0, 0, 0, 0.32))


# ----------------------------------------------------------------------- animals

## Draw one animal from its art parameters (data/animals.json). `t` is time for the idle bob.
static func animal(c: CanvasItem, a: Dictionary, t: float, facing: int = 1, origin := Vector2.ZERO) -> void:
	var s: float = a.get("scale", 1.0)
	var bob := sin(t * 2.4) * 1.6
	c.draw_set_transform(origin, 0.0, Vector2(facing * s, s))
	var body := Color(a["body"])
	var belly := Color(a["belly"])
	var dark := Color(a.get("dark", "2a2438"))
	shadow(c, 21.0)
	_tail(c, a, body, bob)
	if a.has("spikes"):
		_spikes(c, Color(a["spikes"]), bob)
	# feet
	var foot := Color(a["socks"]) if a.has("socks") else dark
	blob(c, Vector2(-8, -2), 7, 4, foot, 2.0)
	blob(c, Vector2(8, -2), 7, 4, foot, 2.0)
	c.draw_set_transform(origin + Vector2(0, bob * s), 0.0, Vector2(facing * s, s))
	# body
	var body_color := Color(a["shell"]) if a.has("shell") else body
	blob(c, Vector2(0, -23), 17, 21, body_color)
	if a.has("shell"):
		_shell_pattern(c)
	elif a.has("dots"):
		for p in [Vector2(-7, -30), Vector2(8, -24), Vector2(-3, -16), Vector2(9, -35)]:
			c.draw_colored_polygon(ellipse(p, 3.2, 3.2, 10), Color(a["dots"]))
		c.draw_line(Vector2(0, -42), Vector2(0, -3), OUTLINE, 2.0)
	else:
		c.draw_colored_polygon(ellipse(Vector2(0, -20), 10, 14), belly)
	if a.has("wing"):
		blob(c, Vector2(-13, -24), 6, 13, Color(a["wing"]), 2.0)
	# arms
	blob(c, Vector2(-17, -26), 5, 9, body, 2.0)
	blob(c, Vector2(17, -26), 5, 9, body, 2.0)
	if a.get("claws", false):
		for x in [-21, -17, -13, 13, 17, 21]:
			c.draw_line(Vector2(x, -18), Vector2(x, -13), OUTLINE, 2.0)
	# scarf in the animal's accent colour: also helps tell animals apart at a glance
	blob(c, Vector2(0, -38), 12, 4.5, Color(a.get("accent", "ffffff")), 2.0)
	_ears(c, a, body)
	# head
	var head_color := Color(a["head"]) if a.has("head") else body
	blob(c, Vector2(0, -51), 15, 13, head_color)
	_face(c, a, belly, dark, t)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _tail(c: CanvasItem, a: Dictionary, body: Color, bob: float) -> void:
	match a.get("tail", "none"):
		"bushy":
			var tip := Color(a.get("tail_tip", a["body"]))
			blob(c, Vector2(-22, -22), 10, 17, body)
			blob(c, Vector2(-23, -36), 7, 7, tip, 2.0)
		"flat":
			blob(c, Vector2(-24, -6), 14, 6, Color(a.get("tail_color", a["belly"])))
		"short":
			blob(c, Vector2(-17, -10), 6, 5, body, 2.0)
		"puff":
			blob(c, Vector2(-17, -14), 8, 8, Color(a["belly"]), 2.0)
		"long":
			thick_line(c, Vector2(-12, -10), Vector2(-33, -4 + bob), body, 7.0)


static func _spikes(c: CanvasItem, color: Color, bob: float) -> void:
	# a fan of spikes behind the whole upper body
	var fan := PackedVector2Array()
	for i in 21:
		var f := float(i) / 20.0
		var ang := PI + f * PI
		var r := 30.0 if i % 2 == 0 else 22.0
		fan.append(Vector2(cos(ang) * r * 0.95, -26 + sin(ang) * r * 1.15))
	fan.append(Vector2(30, -6))
	fan.append(Vector2(-30, -6))
	shape(c, fan, color, 2.5)


static func _shell_pattern(c: CanvasItem) -> void:
	var line := Color(0, 0, 0, 0.35)
	c.draw_line(Vector2(-14, -22), Vector2(14, -22), line, 2.0)
	c.draw_line(Vector2(0, -42), Vector2(0, -3), line, 2.0)
	c.draw_line(Vector2(-12, -34), Vector2(12, -34), line, 2.0)
	c.draw_line(Vector2(-12, -10), Vector2(12, -10), line, 2.0)


static func _ears(c: CanvasItem, a: Dictionary, body: Color) -> void:
	var inner := Color(a.get("inner", a["belly"]))
	match a.get("ears", "none"):
		"pointy", "tuft":
			var l := PackedVector2Array([Vector2(-14, -55), Vector2(-12, -74), Vector2(-2, -62)])
			shape(c, l, body)
			shape(c, mirror(l), body)
			if a["ears"] == "pointy":
				c.draw_colored_polygon(PackedVector2Array([Vector2(-11, -59), Vector2(-11, -69), Vector2(-5, -62)]), Color(a.get("socks", "3a2418")))
				c.draw_colored_polygon(PackedVector2Array([Vector2(11, -59), Vector2(11, -69), Vector2(5, -62)]), Color(a.get("socks", "3a2418")))
		"round":
			blob(c, Vector2(-11, -61), 6, 6, body, 2.0)
			blob(c, Vector2(11, -61), 6, 6, body, 2.0)
		"small":
			blob(c, Vector2(-12, -60), 4, 4, body, 2.0)
			blob(c, Vector2(12, -60), 4, 4, body, 2.0)
		"long":
			blob(c, Vector2(-8, -72), 5, 17, body, 2.5)
			blob(c, Vector2(8, -72), 5, 17, body, 2.5)
			c.draw_colored_polygon(ellipse(Vector2(-8, -72), 2.4, 12, 12), inner)
			c.draw_colored_polygon(ellipse(Vector2(8, -72), 2.4, 12, 12), inner)
		"horns":
			var horn := PackedVector2Array([Vector2(-10, -60), Vector2(-14, -76), Vector2(-5, -72), Vector2(-4, -61)])
			shape(c, horn, Color("efe6c8"))
			shape(c, mirror(horn), Color("efe6c8"))
		"antlers":
			var antler := Color("7a4f2a")
			for sx in [-1, 1]:
				thick_line(c, Vector2(sx * 7, -60), Vector2(sx * 12, -80), antler, 3.0)
				thick_line(c, Vector2(sx * 10, -70), Vector2(sx * 19, -76), antler, 3.0)
				thick_line(c, Vector2(sx * 12, -80), Vector2(sx * 17, -86), antler, 3.0)
			blob(c, Vector2(-14, -60), 5, 5, body, 2.0)
			blob(c, Vector2(14, -60), 5, 5, body, 2.0)
		"crest":
			for i in 3:
				var base := Vector2(-6 + i * 6, -62)
				shape(c, PackedVector2Array([base + Vector2(-3, 0), base + Vector2(0, -14 - (i % 2) * 5), base + Vector2(3, 0)]), Color(a.get("accent", "f2554a")), 2.0)
		"antennae":
			for sx in [-1, 1]:
				thick_line(c, Vector2(sx * 5, -62), Vector2(sx * 12, -78), Color("1a1a1a"), 1.8)
				c.draw_colored_polygon(ellipse(Vector2(sx * 12, -78), 3.5, 3.5, 10), Color("1a1a1a"))
		"eyes_top":
			blob(c, Vector2(-9, -62), 7, 7, body, 2.5)
			blob(c, Vector2(9, -62), 7, 7, body, 2.5)


static func _face(c: CanvasItem, a: Dictionary, belly: Color, dark: Color, t: float) -> void:
	var kind: String = a.get("face", "snout")
	var eyes: String = a.get("eyes", "normal")
	var blink := fmod(t, 4.0) > 3.85
	var ey := -53.0
	var er := 5.5 if eyes == "big" else (2.2 if eyes == "tiny" else 4.4)
	if a.get("ears", "") == "eyes_top":
		ey = -62.0
	if kind == "beak" and a.get("ears", "") == "tuft":
		# owl: big pale face discs
		blob(c, Vector2(-7, -52), 8.5, 8.5, Color(a.get("disc", "ffffff")), 2.0)
		blob(c, Vector2(7, -52), 8.5, 8.5, Color(a.get("disc", "ffffff")), 2.0)
		er = 5.5
	for sx in [-1, 1]:
		var p := Vector2(sx * 7, ey)
		if eyes == "tiny":
			c.draw_colored_polygon(ellipse(p, 2.4, 2.4, 10), OUTLINE)
		elif blink:
			c.draw_line(p + Vector2(-4, 0), p + Vector2(4, 0), OUTLINE, 2.0)
		else:
			c.draw_colored_polygon(ellipse(p, er + 1.8, er + 1.8, 14), OUTLINE)
			c.draw_colored_polygon(ellipse(p, er, er, 14), Color.WHITE)
			c.draw_colored_polygon(ellipse(p + Vector2(1.2, 0.6), er * 0.5, er * 0.5, 10), OUTLINE)
	match kind:
		"snout":
			blob(c, Vector2(0, -46), 7.5, 5.2, belly, 2.0)
			c.draw_colored_polygon(ellipse(Vector2(0, -48), 3, 2.2, 10), OUTLINE)
			if a.get("whiskers", false):
				for sy in [-1, 1]:
					c.draw_line(Vector2(5, -46), Vector2(16, -46 + sy * 4), OUTLINE, 1.2)
					c.draw_line(Vector2(-5, -46), Vector2(-16, -46 + sy * 4), OUTLINE, 1.2)
			if a.has("cheek"):
				c.draw_colored_polygon(ellipse(Vector2(-11, -46), 3.5, 2.5, 8), Color(a["cheek"]))
		"beak":
			shape(c, PackedVector2Array([Vector2(-4.5, -48), Vector2(4.5, -48), Vector2(0, -39)]), Color(a.get("beak", "f2a33a")), 2.0)
		"teeth":
			blob(c, Vector2(0, -45), 8, 5.5, belly, 2.0)
			c.draw_colored_polygon(ellipse(Vector2(0, -48), 3, 2.2, 10), OUTLINE)
			c.draw_rect(Rect2(-3.5, -42, 3, 5), Color.WHITE)
			c.draw_rect(Rect2(0.5, -42, 3, 5), Color.WHITE)
			c.draw_rect(Rect2(-3.5, -42, 3, 5), OUTLINE, false, 1.0)
			c.draw_rect(Rect2(0.5, -42, 3, 5), OUTLINE, false, 1.0)
		"star":
			blob(c, Vector2(0, -45), 6, 5, Color(a.get("nose", "f08aa8")), 2.0)
			for i in 8:
				var ang := TAU * i / 8.0
				c.draw_line(Vector2(cos(ang), sin(ang)) * 6 + Vector2(0, -45), Vector2(cos(ang), sin(ang)) * 9.5 + Vector2(0, -45), Color(a.get("nose", "f08aa8")), 1.6)
		"wide":
			c.draw_arc(Vector2(0, -50), 11, 0.2, PI - 0.2, 14, OUTLINE, 2.5)
	if a.get("beard", false):
		shape(c, PackedVector2Array([Vector2(-4, -39), Vector2(4, -39), Vector2(0, -28)]), Color.WHITE, 2.0)


# ----------------------------------------------------------------------- players and hats

## A traveller: a hooded cloak in the player's colour, a round face and an optional hat.
static func player(c: CanvasItem, color_index: int, hat: String, t: float, moving: bool, facing: int = 1, origin := Vector2.ZERO) -> void:
	var col: Color = PLAYER_COLORS[color_index % PLAYER_COLORS.size()]
	var bob := sin(t * 14.0) * 2.0 if moving else sin(t * 2.4) * 1.0
	c.draw_set_transform(origin, 0.0, Vector2.ONE)
	shadow(c, 16.0)
	c.draw_set_transform(origin, 0.0, Vector2(facing, 1))
	blob(c, Vector2(-6, -2), 5.5, 3.5, OUTLINE.lightened(0.15), 1.5)
	blob(c, Vector2(6, -2), 5.5, 3.5, OUTLINE.lightened(0.15), 1.5)
	c.draw_set_transform(origin + Vector2(0, bob), 0.0, Vector2(facing, 1))
	shape(c, PackedVector2Array([Vector2(-10, -30), Vector2(10, -30), Vector2(15, -4), Vector2(-15, -4)]), col)
	c.draw_colored_polygon(PackedVector2Array([Vector2(-5, -29), Vector2(5, -29), Vector2(7, -5), Vector2(-7, -5)]), col.lightened(0.25))
	blob(c, Vector2(0, -40), 12.5, 12, SKIN)
	c.draw_colored_polygon(ellipse(Vector2(-4.5, -41), 1.8, 2.6, 8), OUTLINE)
	c.draw_colored_polygon(ellipse(Vector2(4.5, -41), 1.8, 2.6, 8), OUTLINE)
	c.draw_arc(Vector2(0, -37), 4, 0.3, PI - 0.3, 8, OUTLINE, 1.6)
	if hat != "":
		draw_hat(c, hat, Vector2(0, -50), t)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Hats and badges. `at` is the top of the head.
static func draw_hat(c: CanvasItem, hat: String, at: Vector2, t: float) -> void:
	match hat:
		"feather":
			shape(c, PackedVector2Array([at + Vector2(2, 0), at + Vector2(14, -18), at + Vector2(6, -2)]), Color("f2e8cf"), 2.0)
		"lantern":
			thick_line(c, at + Vector2(0, 0), at + Vector2(0, -10), Color("6b4a2f"), 2.0)
			blob(c, at + Vector2(0, -16), 6, 7, Color("ffcf4a"), 2.0)
			c.draw_colored_polygon(ellipse(at + Vector2(0, -16), 14, 14, 16), Color(1, 0.85, 0.3, 0.2 + 0.08 * sin(t * 4.0)))
		"headset":
			c.draw_arc(at + Vector2(0, 1), 12, PI, TAU, 14, OUTLINE, 5.0)
			c.draw_arc(at + Vector2(0, 1), 12, PI, TAU, 14, Color("4a90e2"), 2.5)
			blob(c, at + Vector2(-12, 8), 4, 6, Color("4a90e2"), 2.0)
			blob(c, at + Vector2(12, 8), 4, 6, Color("4a90e2"), 2.0)
		"goggles":
			blob(c, at + Vector2(-6, 3), 6, 5, Color("9be4ff"), 2.0)
			blob(c, at + Vector2(6, 3), 6, 5, Color("9be4ff"), 2.0)
			thick_line(c, at + Vector2(-1, 3), at + Vector2(1, 3), OUTLINE, 1.0)
		"hardhat":
			shape(c, PackedVector2Array([at + Vector2(-13, 4), at + Vector2(-10, -8), at + Vector2(10, -8), at + Vector2(13, 4)]), Color("ffc833"))
			c.draw_rect(Rect2(at + Vector2(-2, -11), Vector2(4, 4)), Color("ffc833"))
		"flower":
			for i in 5:
				var ang := TAU * i / 5.0
				blob(c, at + Vector2(8, -2) + Vector2(cos(ang), sin(ang)) * 4.5, 3.2, 3.2, Color("ff7ab6"), 1.5)
			blob(c, at + Vector2(8, -2), 2.8, 2.8, Color("ffe14d"), 1.5)
		"wizard":
			shape(c, PackedVector2Array([at + Vector2(-12, 4), at + Vector2(-3, -22), at + Vector2(3, -20), at + Vector2(12, 4)]), Color("5b3fb0"))
			c.draw_circle(at + Vector2(0, -6), 2.0, Color("ffe14d"))
		"antlers":
			for sx in [-1, 1]:
				thick_line(c, at + Vector2(sx * 6, 1), at + Vector2(sx * 11, -13), Color("efe6c8"), 3.0)
		"crown":
			shape(c, PackedVector2Array([at + Vector2(-10, 3), at + Vector2(-10, -9), at + Vector2(-5, -3), at + Vector2(0, -12), at + Vector2(5, -3), at + Vector2(10, -9), at + Vector2(10, 3)]), Color("ffd23f"))
		"halo":
			c.draw_arc(at + Vector2(0, -8 + sin(t * 3.0)), 9, 0, TAU, 20, OUTLINE, 5.0)
			c.draw_arc(at + Vector2(0, -8 + sin(t * 3.0)), 9, 0, TAU, 20, Color("fff2a8"), 2.5)
		"star":
			star(c, at + Vector2(0, -12 + sin(t * 3.0) * 2.0), 9, Color("ffe14d"))
		"acorn":
			blob(c, at + Vector2(0, -2), 8, 6, Color("a8742f"), 2.0)
			blob(c, at + Vector2(0, -8), 3, 3, Color("6b4a2f"), 1.5)
		"firefly":
			for i in 3:
				var p := at + Vector2(cos(t * 2.0 + i * 2.1) * 11, -8 + sin(t * 3.0 + i * 2.1) * 4)
				c.draw_circle(p, 5.0, Color(1, 0.95, 0.4, 0.3))
				c.draw_circle(p, 2.2, Color(1, 0.98, 0.6))


static func star(c: CanvasItem, center: Vector2, r: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var ang := -PI / 2.0 + TAU * i / 10.0
		var rr := r if i % 2 == 0 else r * 0.45
		pts.append(center + Vector2(cos(ang), sin(ang)) * rr)
	shape(c, pts, color, 2.0)


# ----------------------------------------------------------------------- emotes and markers

static func emote(c: CanvasItem, index: int, at: Vector2) -> void:
	blob(c, at, 14, 14, Color.WHITE, 2.5)
	match index:
		0:   # heart
			var pts := PackedVector2Array()
			for i in 24:
				var a := TAU * i / 24.0
				pts.append(at + Vector2(16.0 * pow(sin(a), 3), -(13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a))) * 0.5 + Vector2(0, 1))
			c.draw_colored_polygon(pts, Color("e5484d"))
		1:
			star(c, at, 9, Color("ffc933"))
		2:
			c.draw_string(ThemeDB.fallback_font, at + Vector2(-5, 8), "?", HORIZONTAL_ALIGNMENT_CENTER, 12, 24, OUTLINE)
		3:
			c.draw_string(ThemeDB.fallback_font, at + Vector2(-5, 8), "!", HORIZONTAL_ALIGNMENT_CENTER, 12, 24, Color("e5484d"))
		4:
			c.draw_colored_polygon(ellipse(at, 9, 9, 16), Color("ffd23f"))
			c.draw_circle(at + Vector2(-3, -2), 1.4, OUTLINE)
			c.draw_circle(at + Vector2(3, -2), 1.4, OUTLINE)
			c.draw_arc(at + Vector2(0, 1), 5, 0.3, PI - 0.3, 8, OUTLINE, 1.6)
		5:
			for i in 5:
				var p := at + Vector2(cos(i * 1.7) * 6, sin(i * 2.3) * 6)
				c.draw_circle(p, 2.6, [Color("e5484d"), Color("3e8fd4"), Color("6fbf3b"), Color("ffc933"), Color("e96bb0")][i])


## Quest marker above an animal. kind: "new" (gold !), "doing" (blue dots), "done" (green tick), "locked" (grey lock).
static func marker(c: CanvasItem, kind: String, at: Vector2, t: float) -> void:
	var p := at + Vector2(0, sin(t * 3.0) * 3.0)
	match kind:
		"new":
			blob(c, p, 13, 13, Color("ffd23f"), 3.0)
			c.draw_string(ThemeDB.fallback_font, p + Vector2(-8, 9), "!", HORIZONTAL_ALIGNMENT_CENTER, 16, 28, OUTLINE)
		"doing":
			blob(c, p, 13, 13, Color("6ab7ff"), 3.0)
			for i in 3:
				c.draw_circle(p + Vector2(-6 + i * 6, 1), 2.2, OUTLINE)
		"done":
			blob(c, p, 12, 12, Color("5fd068"), 3.0)
			c.draw_polyline(PackedVector2Array([p + Vector2(-5, 0), p + Vector2(-1, 5), p + Vector2(6, -5)]), OUTLINE, 3.0, true)
		"locked":
			blob(c, p, 12, 12, Color("a6a6b8"), 3.0)
			c.draw_rect(Rect2(p + Vector2(-5, -1), Vector2(10, 8)), OUTLINE)
			c.draw_arc(p + Vector2(0, -2), 4, PI, TAU, 8, OUTLINE, 2.0)


## What a skilled player's avatar shows while crossing an obstacle. phase "under" is drawn before the
## body (on the ground), "over" after it. Origin (0,0) is the feet. Obstacle kinds match gate_node.gd.
static func skill_effect(c: CanvasItem, kind: String, t: float, phase: String) -> void:
	match [kind, phase]:
		["fog", "over"]:
			c.draw_circle(Vector2(0, -30), 78, Color(1.0, 0.92, 0.55, 0.14))
			c.draw_circle(Vector2(0, -30), 50, Color(1.0, 0.92, 0.55, 0.2))
			c.draw_circle(Vector2(0, -30), 28, Color(1.0, 0.95, 0.7, 0.25))
		["river", "under"]:
			for p in [Vector2(-16, -4), Vector2(12, 4), Vector2(-2, 14), Vector2(20, -10)]:
				blob(c, p + Vector2(0, sin(t * 3.0 + p.x) * 1.5), 11, 6, Color("ffd23f"), 2.5)
				c.draw_line(p + Vector2(-5, 0), p + Vector2(5, 0), Color("c9961a"), 2.0)
		["hedge", "over"]:
			emote(c, 2, Vector2(0, -92 + sin(t * 4.0) * 3.0))
			for i in 4:
				var a := t * 1.5 + i * TAU / 4.0
				c.draw_circle(Vector2(cos(a) * 26, -30 + sin(a) * 30), 3.0, Color(0.85, 0.6, 1.0, 0.9))
		["ravine", "under"]:
			c.draw_rect(Rect2(-22, -10, 44, 20), Color(1.0, 0.85, 0.4, 0.45))
			c.draw_rect(Rect2(-22, -10, 44, 20), Color(1.0, 0.95, 0.7, 0.8), false, 2.0)
		["ravine", "over"]:
			c.draw_arc(Vector2(24, -34), 12, 0, TAU, 20, OUTLINE, 5.0)
			c.draw_arc(Vector2(24, -34), 12, 0, TAU, 20, Color("9be4ff"), 2.5)
			thick_line(c, Vector2(32, -26), Vector2(40, -16), Color("c9a050"), 3.0)
		["thicket", "under"]:
			var nodes := [Vector2(0, 0), Vector2(-16, 12), Vector2(16, 12), Vector2(-26, 24), Vector2(6, 26)]
			for e in [[0, 1], [0, 2], [1, 3], [2, 4]]:
				c.draw_line(nodes[e[0]], nodes[e[1]], Color("ffd23f"), 3.0)
			for i in nodes.size():
				blob(c, nodes[i], 5, 5, Color("5fd068") if i % 2 == 0 else Color("ffd23f"), 1.5)
		["rockfall", "over"]:
			for off in [Vector2(20, -44), Vector2(28, -36)]:
				c.draw_rect(Rect2(off, Vector2(14, 18)), OUTLINE)
				c.draw_rect(Rect2(off + Vector2(1.5, 1.5), Vector2(11, 15)), Color("e9f0ff"))
			c.draw_line(Vector2(31, -30), Vector2(40, -30), Color("6a7aa8"), 1.5)
		["cliff", "over"]:
			var top := -150.0 + sin(t * 2.0) * 2.0
			thick_line(c, Vector2(8, -52), Vector2(8, top), Color("d8b070"), 3.0)
			blob(c, Vector2(8, top), 5, 5, Color("c9ccd6"), 2.0)
		["gorge", "under"]:
			for i in 5:
				var a := t * 1.2 + i * TAU / 5.0
				star(c, Vector2(cos(a) * 22, 6 + sin(a) * 8), 5.0, Color("ffe14d"))
