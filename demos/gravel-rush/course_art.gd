extends Node2D

const Scores = preload("res://leaderboard.gd")
const INK := Color("15252f")
const PALE := Color("fff4db")
const GOLD := Color("ffd26a")
const TEAL := Color("8be0cb")
const WIDTH := 1152.0
const HEIGHT := 648.0

var game: Node2D
var font := ThemeDB.fallback_font


func _init(race: Node2D) -> void:
	game = race


func _draw() -> void:
	var camera: Vector2 = game.view
	for i in 24:
		draw_rect(Rect2(0, i * 27, WIDTH, 28), Color("59778b").lerp(Color("edd5a9"), i / 23.0))
	draw_circle(Vector2(900 - camera.x * 0.012, 165 - camera.y * 0.16), 55, Color("ffe2a3"), true, -1.0, true)
	_hills(camera, 0.10, 304, 95.0, Color("869395"))
	_hills(camera, 0.20, 381, 76.0, Color("627b80"))
	_hills(camera, 0.33, 436, 58.0, Color("496268"))
	_backdrop(camera)
	draw_set_transform(-camera)
	_terrain(camera.x)
	_dump_truck(camera.x)
	_feature_markers(camera.x)
	_finish_gate()
	var p: Vector2 = game.bike
	var shade_y: float = game.height_at(p.x)
	var gap := shade_y - p.y
	draw_set_transform(Vector2(p.x, shade_y - 1) - camera, 0.0, Vector2(1.0, 0.18))
	draw_circle(Vector2.ZERO, clampf(35 - gap * 0.13, 12, 35), Color(0.05, 0.09, 0.12, 0.39))
	_bike(p, camera)
	draw_set_transform(Vector2.ZERO)
	_hud()


func _hills(camera: Vector2, parallax: float, base: float, amplitude: float, color: Color) -> void:
	var world_x := camera.x * parallax
	var start := floori(world_x / 105.0) - 1
	var points := PackedVector2Array()
	for i in range(start, start + 14):
		var y := base - absf(sin(i * 0.82) + 0.35 * cos(i * 1.91)) * amplitude - camera.y * parallax
		points.append(Vector2(i * 105 - world_x, y))
	points.append(Vector2(WIDTH + 110, HEIGHT))
	points.append(Vector2(-110, HEIGHT))
	draw_colored_polygon(points, color)


func _backdrop(camera: Vector2) -> void:
	var offset := camera.x * 0.70
	var y := 408.0 - camera.y * 0.45
	var color := Color("3f585e")
	var x := 480.0 - offset
	if x > -225.0 and x < WIDTH:
		draw_rect(Rect2(x, y - 98, 10, 183), color)
		draw_rect(Rect2(x - 24, y - 98, 224, 8), color)
		for j in 6:
			var beam := x + j * 31
			_segment(Vector2(beam, y - 91), Vector2(beam + 31, y - 118), color, 3)
		_segment(Vector2(x + 7, y - 118), Vector2(x + 192, y - 118), color, 3)
		_segment(Vector2(x + 150, y - 88), Vector2(x + 150, y - 36), color, 2)
		draw_rect(Rect2(x + 142, y - 37, 16, 5), color)
	x = 2140.0 - offset
	if x > -410.0 and x < WIDTH:
		_segment(Vector2(x, y + 25), Vector2(x + 355, y - 96), color, 13)
		_segment(Vector2(x + 44, y + 45), Vector2(x + 44, y + 7), color, 8)
		_segment(Vector2(x + 213, y + 45), Vector2(x + 213, y - 50), color, 10)
		draw_rect(Rect2(x + 322, y - 124, 73, 71), color)
	x = 3680.0 - offset
	if x > -300.0 and x < WIDTH:
		draw_colored_polygon(PackedVector2Array([Vector2(x, y - 79), Vector2(x + 125, y - 79),
			Vector2(x + 90, y + 5), Vector2(x + 32, y + 5)]), color)
		_segment(Vector2(x + 32, y - 13), Vector2(x + 20, y + 66), color, 8)
		_segment(Vector2(x + 89, y - 13), Vector2(x + 101, y + 66), color, 8)
		draw_rect(Rect2(x + 145, y - 141, 26, 213), color)
	x = 5520.0 - offset
	if x > -450.0 and x < WIDTH:
		for i in 5:
			var post := x + i * 81.0
			_segment(Vector2(post, y - 25 + i * 4), Vector2(post, y + 94), color, 6.0)
		_segment(Vector2(x - 20, y - 31), Vector2(x + 345, y - 12), color, 8.0)


func _terrain(camera_x: float) -> void:
	var surface := PackedVector2Array()
	var floor_y := 810.0
	var track: PackedVector2Array = game.track
	for i in range(track.size() - 1):
		var a := track[i]
		var b := track[i + 1]
		if b.x < camera_x - 10 or a.x > camera_x + WIDTH + 10:
			continue
		if surface.is_empty():
			surface.append(a)
		surface.append(b)
	var fill := surface.duplicate()
	fill.append(Vector2(surface[-1].x, floor_y))
	fill.append(Vector2(surface[0].x, floor_y))
	draw_colored_polygon(fill, Color("393d3b"))
	var lip := surface.duplicate()
	for i in range(surface.size() - 1, -1, -1):
		lip.append(surface[i] + Vector2(0, 33))
	draw_colored_polygon(lip, Color("a26840"))
	draw_polyline(surface, Color("e9ad66"), 5.0, true)
	var first := floori(camera_x / 32.0) - 1
	for i in range(first, first + 39):
		var x := i * 32.0 + posmod(i * 19, 13)
		var y: float = game.height_at(x)
		draw_rect(Rect2(x, y + 12 + posmod(i * 17, 16), 8 + posmod(i, 10), 3), Color("c78d56"))
		draw_line(Vector2(x + 5, y + 47), Vector2(x + 21, y + 54 + posmod(i * 27, 59)), Color("4b4a42"), 3)
	for zone: Vector2 in game.GRAVEL:
		if zone.y < camera_x or zone.x > camera_x + WIDTH:
			continue
		for i in range(int(zone.x), int(zone.y), 9):
			var y: float = game.height_at(i)
			var h := 3.0 + posmod(i * 11, 7)
			var rock := PackedVector2Array([Vector2(i - 5, y + 3), Vector2(i - 4, y - h + 3),
				Vector2(i + 1, y - h), Vector2(i + 5, y - 1), Vector2(i + 6, y + 3)])
			draw_colored_polygon(rock, Color("e6c290") if i % 2 == 0 else Color("917e68"))


func _feature_markers(camera_x: float) -> void:
	for x: float in game.FEATURES:
		if x < camera_x - 250 or x > camera_x + WIDTH + 30:
			continue
		var p := Vector2(x, game.height_at(x))
		_segment(p, p - Vector2(0, 68), Color("69492f"), 4.0)
		var tag: String = game.FEATURES[x]
		var hint := ""
		if tag == "ROCK GAP":
			hint = "CARRY SPEED FOR THE GAP"
		elif tag == "TRUCK LAUNCH":
			hint = "HOLD ← OR → TO FLIP"
		elif tag == "SHELF DROP":
			hint = "BRAKE BEFORE THE EDGE"
		elif tag == "THE DOUBLES":
			hint = "SLOW IN OR LEAN IN AIR"
		var size := Vector2(218, 49) if not hint.is_empty() else Vector2(155, 31)
		draw_rect(Rect2(p - Vector2(41, 68), size), INK)
		draw_rect(Rect2(p - Vector2(41, 68), Vector2(4, size.y)), GOLD)
		_text(p - Vector2(29, 48), tag, 15, GOLD)
		if not hint.is_empty():
			_text(p - Vector2(29, 28), hint, 14, PALE)


func _dump_truck(camera_x: float) -> void:
	if camera_x + WIDTH < 1290.0 or camera_x > 1860.0:
		return
	var bed := PackedVector2Array([
		Vector2(1290, 475), Vector2(1435, 445), Vector2(1575, 348), Vector2(1645, 348),
		Vector2(1627, 403), Vector2(1437, 513), Vector2(1322, 510),
	])
	draw_colored_polygon(bed, Color("be7440"))
	for i in 6:
		var x := 1322.0 + i * 45.0
		_segment(Vector2(x, game.height_at(x) + 5.0), Vector2(x + 17, 505 - i * 17), Color("e5a75b"), 5.0)
	draw_polyline(bed, Color("efbd72"), 4.0, true)
	draw_rect(Rect2(1642, 468, 139, 67), Color("ad623c"))
	draw_rect(Rect2(1663, 475, 78, 35), Color("354f57"))
	draw_rect(Rect2(1753, 517, 26, 9), GOLD)
	draw_rect(Rect2(1380, 534, 414, 25), INK)
	for x: float in [1438.0, 1508.0, 1726.0]:
		var wheel := Vector2(x, 554)
		draw_circle(wheel, 33, INK, true, -1, true)
		draw_circle(wheel, 18, Color("6e7670"), true, -1, true)
		draw_circle(wheel, 8, Color("b0a893"), true, -1, true)


func _finish_gate() -> void:
	var x: float = game.FINISH
	var y: float = game.height_at(x)
	var top := y - 126.0
	draw_rect(Rect2(x - 7, top, 14, y - top), INK)
	draw_rect(Rect2(x - 3, top + 50, 6, y - top - 50), TEAL)
	draw_rect(Rect2(x - 72, top, 144, 35), INK)
	for i in 12:
		for j in 2:
			if (i + j) % 2 == 0:
				draw_rect(Rect2(x - 72 + i * 12, top + 34 + j * 12, 12, 12), PALE)
	_text(Vector2(x - 35, top + 24), "FINISH", 20, TEAL)


func _bike(p: Vector2, camera: Vector2) -> void:
	var pitch: float = game.angle
	draw_set_transform(p - camera, pitch)
	var offsets: Vector2 = game.moto.tire_offsets
	for i in 2:
		var center := Vector2(-21.0 if i == 0 else 21.0, offsets[i])
		draw_circle(center, 10, Color("12232a"), true, -1.0, true)
		draw_circle(center, 6.7, Color("a4abb0"), true, -1.0, true)
		draw_circle(center, 4.8, Color("263c43"), true, -1.0, true)
		for j in 3:
			var spoke := Vector2.from_angle(game.wheel_spin + j * PI / 3.0) * 5.0
			_segment(center - spoke, center + spoke, Color("d1cbb7"), 1.0)
	_segment(Vector2(-21, offsets.x), Vector2(-2, -9), Color("b0c0c0"), 3)
	_segment(Vector2(21, offsets.y), Vector2(10, -19), Color("d4ded5"), 3)
	_segment(Vector2(10, -19), Vector2(14, -23), INK, 3)
	_segment(Vector2(-4, -10), Vector2(10, -19), Color("fa7b51"), 6)
	_segment(Vector2(-23, -13), Vector2(-4, -15), Color("fa7b51"), 4)
	draw_circle(Vector2(-1, -7), 5, Color("c1bdab"), true, -1, true)
	_segment(Vector2(-8, -15), Vector2(-1, -12), INK, 3)
	_segment(Vector2(-8, -16), Vector2(0, -12), Color("5cdbd0"), 4)
	_segment(Vector2(0, -12), Vector2(-4, -5), Color("4b8291"), 4)
	_segment(Vector2(-8, -17), Vector2(-2, -29), Color("8be0cb"), 8)
	_segment(Vector2(-2, -28), Vector2(5, -22), Color("8be0cb"), 4)
	_segment(Vector2(5, -22), Vector2(13, -23), PALE, 3)
	draw_circle(Vector2(1, -34), 6.5, GOLD, true, -1, true)
	_segment(Vector2(2, -34), Vector2(8, -34), INK, 3)


func _hud() -> void:
	draw_rect(Rect2(24, 22, 189, 75), INK)
	draw_rect(Rect2(24, 22, 5, 75), GOLD)
	_text(Vector2(43, 46), "GRAVEL RUSH", 15, GOLD)
	_text(Vector2(43, 79), Scores.time_text(roundi(game.elapsed * 1000.0)), 28, PALE)
	draw_rect(Rect2(222, 22, 139, 75), INK)
	_text(Vector2(240, 46), "STUNT PTS", 15, TEAL)
	_text(Vector2(240, 79), str(game.stunt_points), 28, PALE)
	draw_rect(Rect2(858, 22, 270, 75), INK)
	_text(Vector2(876, 46), "COURSE", 15, TEAL)
	var progress := clampf((game.bike.x - game.START) / (game.FINISH - game.START), 0.0, 1.0)
	_text(Vector2(1060, 46), "%d%%" % roundi(progress * 100), 15, PALE)
	draw_rect(Rect2(876, 66, 232, 8), Color("405660"))
	draw_rect(Rect2(876, 66, 232 * progress, 8), TEAL)
	var text := "↑  GAS     ↓  BRAKE     ↑ + ↓  CRAWL     ← / →  LEAN     R  RESTART"
	if game.crushed:
		_banner("HELMET HIT", "Press R to retry.", Color("ff9877"))
	elif game.state == game.Run.READY:
		_banner("QUARRY SPRINT", "Hold ↑ to start. Read the terrain before you commit.", TEAL)
	elif game.stunt_message_time > 0.0:
		draw_rect(Rect2(449, 59, 254, 37), INK)
		_center_text(WIDTH * 0.5, 84, game.stunt_message, 19, TEAL)
	elif game.flip_progress() >= 0.91:
		draw_rect(Rect2(412, 59, 328, 37), INK)
		_center_text(WIDTH * 0.5, 84, "RELEASE LEAN  /  LAND ON WHEELS", 17, GOLD)
	_center_text(WIDTH * 0.5, 617, text, 16, PALE)


func _banner(title: String, subtitle: String, accent: Color) -> void:
	draw_rect(Rect2(332, 111, 488, 77), INK)
	draw_rect(Rect2(332, 111, 488, 3), accent)
	_center_text(WIDTH * 0.5, 143, title, 22, accent)
	_center_text(WIDTH * 0.5, 169, subtitle, 16, PALE)


func _text(p: Vector2, text: String, size: int, color: Color) -> void:
	draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _center_text(x: float, y: float, text: String, size: int, color: Color) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_text(Vector2(x - w * 0.5, y), text, size, color)


func _segment(a: Vector2, b: Vector2, color: Color, width: float) -> void:
	draw_line(a, b, color, width, true)
