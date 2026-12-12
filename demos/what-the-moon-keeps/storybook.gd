extends Node2D
## Hand-drawn cutscenes and rich landscape rendering

const FRAME := Rect2(42, 70, 1196, 515)
const DARK := Color("261b14")
const GOLD := Color("dbab6f")
const CREAM := Color("f2d4a0")
const SHIP_ART := preload("res://crash_site.gd")
var page: int = 0
var flying_ship: Node2D


func _ready() -> void:
	flying_ship = SHIP_ART.new()
	flying_ship.set("hull_only", true)
	add_child(flying_ship)
	show_page(0)


func show_page(index: int) -> void:
	page = index
	flying_ship.visible = page == 4 or page == 5
	if flying_ship.visible:
		var center := Vector2(629, 294) if page == 4 else Vector2(567, 341)
		var angle := 1.10 if page == 4 else 3.16
		var zoom := 0.64 if page == 4 else 0.78
		flying_ship.scale = Vector2.ONE * zoom
		flying_ship.rotation = angle
		flying_ship.position = center - (Vector2(283, 353) * zoom).rotated(angle)
	queue_redraw()


func _draw() -> void:
	match page:
		0, 1:
			_memory()
		2, 3:
			_basement(page == 3)
		4:
			_launch()
		5:
			_descent()
		_:
			return
	_texture()
	draw_rect(FRAME, Color("8d6e4e"), false, 1.0)
	draw_rect(FRAME.grow(4), Color("4d392a"), false, 1.0)


func _poly(points: Array, color: Color, edge: Color = DARK) -> void:
	var shape := PackedVector2Array()
	for p: Array in points:
		shape.append(Vector2(p[0], p[1]))
	draw_colored_polygon(shape, color)
	if edge.a > 0.0:
		shape.append(shape[0])
		draw_polyline(shape, edge, 1.1, true)


func _oval(center: Vector2, size: Vector2, color: Color) -> void:
	draw_set_transform(center, 0, size)
	draw_circle(Vector2.ZERO, 1, color, true, -1, true)
	draw_set_transform(Vector2.ZERO)


func _sky(top: Color, bottom: Color) -> void:
	for i in range(46):
		var y := FRAME.position.y + i * FRAME.size.y / 46.0
		draw_rect(Rect2(FRAME.position.x, y, FRAME.size.x, FRAME.size.y / 46.0 + 0.05), top.lerp(bottom, i / 45.0))


func _texture() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3877
	for i in range(2900):
		var pos := Vector2(rng.randf_range(44, 1235), rng.randf_range(72, 580))
		var tone := Color(0.96, 0.81, 0.56, 0.10) if i % 2 == 0 else Color(0.08, 0.04, 0.02, 0.17)
		draw_rect(Rect2(pos, Vector2(rng.randf_range(0.7, 2.7), 1)), tone)


func _stars(bottom: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 276
	for i in range(102):
		var point := Vector2(rng.randf_range(54, 1224), rng.randf_range(77, bottom))
		draw_circle(point, rng.randf_range(0.35, 1.45), Color(0.91, 0.78, 0.60, rng.randf_range(0.18, 0.72)), true, -1, true)


func _memory() -> void:
	_sky(Color("312824"), Color("775b49"))
	for x in range(55, 1230, 34):
		draw_line(Vector2(x, 72), Vector2(x, 484), Color(0.26, 0.17, 0.14, 0.38), 1, true)
		for y in range(103 + x % 47, 450, 66):
			draw_arc(Vector2(x + 12, y), 5, 0.7, 2.4, 8, Color("72543f"), 0.7, true)
	draw_rect(Rect2(87, 132, 124, 94), Color("342824"))
	draw_rect(Rect2(93, 138, 112, 82), Color("a08565"), false, 1)
	_poly([[104,207],[132,172],[150,191],[177,159],[194,204]], Color("66594b"))
	draw_rect(Rect2(857, 101, 242, 260), Color("281c16"))
	draw_rect(Rect2(866, 110, 224, 238), Color("333341"))
	draw_circle(Vector2(1006, 176), 36, CREAM, true, -1, true)
	_oval(Vector2(999, 179), Vector2(9, 6), Color("cfae7a"))
	_oval(Vector2(1021, 162), Vector2(6, 4), Color("cfae7a"))
	for i in range(19):
		draw_circle(Vector2(871 + (i * 49) % 211, 116 + (i * 23) % 140), 0.7, Color("ac9783"), true, -1, true)
	_poly([[866,307],[910,280],[953,304],[1008,270],[1090,314],[1090,348],[866,348]], Color("46434c"))
	_poly([[866,320],[892,312],[914,319],[957,294],[1006,325],[1055,304],[1090,328],[1090,348],[866,348]], Color("37323b"))
	draw_line(Vector2(978, 110), Vector2(978, 348), Color("2b1f17"), 6)
	draw_line(Vector2(866, 251), Vector2(1090, 251), Color("2b1f17"), 6)
	draw_rect(Rect2(848, 350, 259, 13), Color("785a43"))
	for i in range(20, 0, -1):
		_oval(Vector2(694, 292), Vector2(283, 213) * i / 20.0, Color(1, 0.71, 0.40, 0.025))
	draw_line(Vector2(752, 72), Vector2(752, 150), DARK, 2, true)
	_poly([[716,181],[730,149],[775,149],[789,181]], Color("827356"))
	_oval(Vector2(752, 181), Vector2(37, 6), CREAM)
	# The boy, looking up; a tear catches the lamplight.
	_poly([[123,499],[159,415],[223,377],[307,378],[371,421],[391,499]], Color("594233"))
	_poly([[202,265],[244,246],[291,257],[309,279],[311,299],[328,315],[311,325],[308,349],[289,373],[275,377],[280,392],[231,394],[232,364],[205,344],[192,307]], Color("c09877"))
	_poly([[206,282],[229,301],[231,319],[246,341],[241,364],[248,392],[231,394],[232,364],[205,344],[192,307]], Color("a77b60"), Color.TRANSPARENT)
	_poly([[183,324],[177,274],[190,234],[221,214],[264,213],[311,229],[330,259],[306,251],[264,266],[236,251],[219,285],[206,328]], Color("352419"))
	draw_arc(Vector2(294, 286), 11, 3.5, 5.8, 14, DARK, 2, true)
	draw_circle(Vector2(297, 288), 3.5, DARK, true, -1, true)
	_oval(Vector2(301, 306), Vector2(2.8, 6), CREAM)
	draw_line(Vector2(296, 336), Vector2(309, 335), Color("6c4433"), 2, true)
	draw_arc(Vector2(220, 308), 9, 1.0, 5.2, 14, Color("8f5f50"), 1.3, true)
	for i in range(9):
		draw_line(Vector2(195 + i * 11, 250 - i % 3 * 6), Vector2(205 + i * 11, 236 - i % 4 * 3), Color("755547"), 0.8, true)
	_poly([[228,391],[251,409],[283,391],[286,411],[256,429],[221,409]], Color("967859"))
	draw_line(Vector2(176, 428), Vector2(166, 486), Color("987650"), 1, true)
	draw_line(Vector2(321, 419), Vector2(346, 486), Color("8d7057"), 1, true)
	# His father leans in.
	_poly([[415,502],[434,355],[480,320],[581,327],[674,381],[711,502]], Color("564236"))
	_poly([[474,214],[506,198],[564,209],[588,242],[578,281],[559,309],[559,332],[523,357],[492,332],[497,310],[478,296],[472,281],[445,278],[464,254]], Color("b88c6c"))
	_poly([[476,293],[497,306],[538,300],[568,278],[559,309],[559,332],[523,357],[492,332],[497,310]], Color("926c58"), Color.TRANSPARENT)
	_poly([[461,265],[450,230],[461,199],[494,172],[539,170],[576,188],[598,219],[590,275],[573,232],[535,220],[490,225],[471,247]], DARK)
	draw_line(Vector2(475, 246), Vector2(495, 249), DARK, 2, true)
	draw_arc(Vector2(494, 285), 16, 1.20, 2.28, 16, Color("62402d"), 2, true)
	draw_arc(Vector2(552, 253), 10, 3.0, 7.2, 15, Color("835d4c"), 1.3, true)
	for i in range(11):
		draw_line(Vector2(469 + i * 9, 221 - i % 4 * 7), Vector2(484 + i * 8, 201 - i % 3 * 7), Color("6e5648"), 0.9, true)
	_poly([[482,321],[523,355],[561,329],[576,345],[568,378],[526,359],[494,377],[470,339]], Color("82725f"))
	for i in range(12):
		draw_line(Vector2(438 + i * 16, 465), Vector2(442 + i * 16, 391 + (i % 4) * 7), Color(0.63, 0.52, 0.44, 0.32), 0.8, true)
	# Table edge, notebook, and the father's hand on the second card.
	_poly([[42,482],[306,467],[884,466],[1238,511],[1238,585],[42,585]], Color("684637"))
	_poly([[42,540],[279,514],[887,511],[1238,552],[1238,585],[42,585]], Color("51382d"))
	for i in range(18):
		var p := Vector2(49 + (i * 79) % 980, 523 + (i * 7) % 56)
		draw_line(p, p + Vector2(28 + i % 11, -3), Color("825e48"), 0.8, true)
	_poly([[671,481],[743,477],[789,497],[713,506]], Color("a48968"))
	draw_line(Vector2(710,486), Vector2(744,496), Color("594734"), 1, true)
	if page == 1:
		_poly([[565,426],[586,442],[564,466],[536,466],[532,457],[549,455],[550,446]], Color("b88c6c"))
	var mug := Vector2(502, 470) if page == 1 else Vector2(513, 408)
	draw_arc(mug + Vector2(32, -1), 14, -1.6, 1.6, 20, GOLD, 5, true)
	draw_rect(Rect2(mug - Vector2(0, 21), Vector2(34, 41)), GOLD)
	_oval(mug - Vector2(-17, 21), Vector2(17, 5), Color("654531"))


func _basement(assembly: bool) -> void:
	_sky(Color("302624"), Color("745540"))
	for row in range(8):
		var y := 86 + row * 44
		draw_line(Vector2(43, y), Vector2(1237, y), Color("554035"), 1, true)
		for col in range(16):
			var x := 47 + col * 74 + (row % 2) * 36
			if x < 1238:
				draw_line(Vector2(x, y), Vector2(x + 2, y + 43), Color("564137"), 1, true)
	_poly([[42,447],[302,420],[863,420],[1238,476],[1238,585],[42,585]], Color("62483c"))
	for i in range(22, 0, -1):
		_oval(Vector2(632, 363), Vector2(408, 207) * i / 22.0, Color(0.97, 0.67, 0.36, 0.021))
	draw_polyline(PackedVector2Array([Vector2(108,443),Vector2(109,130),Vector2(681,130),Vector2(685,163)]), DARK, 10, true)
	draw_polyline(PackedVector2Array([Vector2(110,443),Vector2(111,131),Vector2(681,132),Vector2(683,161)]), Color("947153"), 3, true)
	_poly([[648,190],[663,158],[709,158],[724,190]], Color("655949"))
	_oval(Vector2(686, 190), Vector2(37, 8), CREAM)
	# Shelves and pegboard help distinguish stored household objects from the build.
	for y in [237, 312]:
		draw_rect(Rect2(141, y, 222, 11), Color("422f29"))
		draw_line(Vector2(142,y), Vector2(362,y), Color("a28162"), 1, true)
		for x: int in [155, 209, 277, 322]:
			var h: int = 16 + (x + int(y)) % 27
			draw_rect(Rect2(x, y-h, 25, h), Color("7d6350"))
			draw_rect(Rect2(x + 4, y-h + 7, 17, 6), Color("ae906e"))
	draw_rect(Rect2(417, 204, 187, 117), Color("80624a"))
	for ix in range(14):
		for iy in range(8):
			draw_circle(Vector2(425 + ix * 13, 212 + iy * 13), 1.25, Color("513b32"))
	_wrench(Vector2(446, 232), 1.4)
	_wrench(Vector2(504, 226), 1.8)
	_poly([[560,229],[574,229],[574,267],[570,287],[565,267]], Color("a18262"))
	# Workbench, uneven sheet metal, and a ring from the clothes washer.
	_poly([[342,408],[390,370],[884,374],[966,410],[935,434],[370,433]], Color("906b4e"))
	_poly([[367,432],[387,432],[387,548],[376,552]], Color("49342c"))
	_poly([[917,432],[933,429],[949,545],[929,547]], Color("49342c"))
	for i in range(22):
		var p := Vector2(398 + (i * 43) % 505, 391 + (i * 5) % 33)
		draw_line(p, p + Vector2(25 + i % 7, 1), Color("634638"), 0.8, true)
	_poly([[421,386],[478,379],[549,389],[529,408],[477,405],[459,413]], Color("a7977e"))
	_poly([[437,394],[496,391],[527,401],[498,418],[448,413]], Color("7d8580"))
	_wrench(Vector2(647, 405), -0.16)
	draw_rect(Rect2(175, 357, 166, 174), Color("877a6c"))
	draw_rect(Rect2(175, 357, 166, 174), DARK, false, 2)
	draw_rect(Rect2(183, 366, 150, 30), Color("b6a58c"))
	for x in [201, 218, 239]:
		draw_circle(Vector2(x, 380), 4.2, Color("675b50"), true, -1, true)
	draw_circle(Vector2(307, 380), 8.1, Color("675b50"), true, -1, true)
	draw_circle(Vector2(256, 454), 46, DARK, true, -1, true)
	draw_circle(Vector2(256, 454), 42, Color("5e6261") if assembly else Color("b4aa92"), true, -1, true)
	draw_circle(Vector2(256, 454), 34, Color("403935"), true, -1, true)
	for i in range(24):
		var a := TAU * i / 24.0
		draw_circle(Vector2(256, 454) + Vector2.from_angle(a) * 37, 1.15, Color("61574a"), true, -1, true)
	if not assembly:
		draw_arc(Vector2(256,454), 29, 3.7, 5.45, 24, Color("aea08a"), 1, true)
		_tank(Vector2(996, 479), false)
		_oval(Vector2(789, 392), Vector2(51, 14), DARK)
		_oval(Vector2(789, 390), Vector2(42, 10), Color("b1a790"))
		_oval(Vector2(789, 389), Vector2(29, 6), Color("6a5140"))
	else:
		_tank(Vector2(810, 409), true)
		# The boy holds a panel against the boiler while reaching for the wrench.
		_poly([[503,366],[515,313],[548,298],[584,307],[612,338],[624,376],[593,387],[555,380]], Color("6b685e"))
		_poly([[530,285],[526,263],[542,245],[568,244],[588,255],[593,277],[607,290],[594,295],[587,312],[565,315],[548,306]], Color("c29573"))
		_poly([[526,282],[520,264],[531,247],[545,238],[569,238],[592,246],[596,265],[579,260],[558,267],[548,285]], Color("4d352c"))
		draw_line(Vector2(582, 277), Vector2(590, 279), DARK, 1.5, true)
		_poly([[575,316],[594,317],[625,339],[737,338],[752,332],[761,336],[754,347],[742,350],[629,359],[606,353],[576,338]], Color("b18b6c"))
		_poly([[561,347],[580,347],[619,377],[647,397],[643,405],[614,399],[573,375]], Color("958473"))
		for i in range(9):
			draw_line(Vector2(534 + i * 5, 252 - i % 3 * 3), Vector2(540 + i * 5, 246 - i % 3 * 3), Color("775442"), 0.9, true)
	# Dad's mug, carried over visually from the first sequence.
	draw_arc(Vector2(948,380), 9, -1.5, 1.5, 20, GOLD, 3, true)
	draw_rect(Rect2(926, 368, 22, 22), Color("bf925f"))
	_oval(Vector2(937,368), Vector2(11,3), Color("614638"))


func _tank(p: Vector2, assembly: bool) -> void:
	draw_set_transform(p, 0.25 if assembly else -0.08)
	_poly([[-70,-12],[-70,-133],[-60,-163],[-35,-175],[42,-173],[66,-158],[72,-132],[70,-15],[45,0],[-43,0]], Color("a0846e"))
	_poly([[37,-172],[64,-156],[72,-132],[70,-15],[45,0],[28,-4],[40,-26]], Color("796354"))
	for y in [-142, -27]:
		draw_line(Vector2(-63,y), Vector2(63,y + 4), Color("574539"), 2, true)
		for x in range(-57, 60, 12):
			draw_circle(Vector2(x,y + 2), 1.5, DARK, true, -1, true)
	draw_line(Vector2(-26,-175), Vector2(-26,-192), Color("b09069"), 8, true)
	if assembly:
		_poly([[-67,-107],[-24,-135],[26,-106],[14,-46],[-52,-35]], Color("b69c83"))
		draw_circle(Vector2(-9,-87), 32, DARK, true, -1, true)
		draw_circle(Vector2(-9,-87), 28, Color("c1b49b"), true, -1, true)
		draw_circle(Vector2(-9,-87), 21, Color("4d595b"), true, -1, true)
		draw_arc(Vector2(-9,-87), 17, 3.8, 5.2, 20, Color("99a49b"), 1.3, true)
	else:
		_poly([[-38,-118],[19,-117],[18,-91],[-36,-92]], Color("c4aa86"))
		for y in [-111,-106,-101,-96]:
			draw_line(Vector2(-30,y), Vector2(8,y), Color("786353"), 1, true)
	draw_set_transform(Vector2.ZERO)


func _wrench(p: Vector2, angle: float) -> void:
	draw_set_transform(p, angle, Vector2(0.76, 0.76))
	_poly([[-6,0],[-10,-7],[-8,-14],[-2,-17],[-2,-10],[4,-9],[7,-15],[11,-10],[9,-3],[3,1],[2,32],[-4,32]], Color("b3a38d"))
	draw_set_transform(Vector2.ZERO)


func _launch() -> void:
	_sky(Color("1a202d"), Color("aa795a"))
	_stars(390)
	var crescent := PackedVector2Array()
	var moon := Vector2(1015, 176)
	for i in range(33):
		crescent.append(moon + 34 * Vector2.from_angle(lerpf(0.17, 4.36, i / 32.0)))
	for i in range(1, 32):
		var t := i / 32.0
		var a := moon + 34 * Vector2.from_angle(4.36)
		var b := moon + 34 * Vector2.from_angle(0.17)
		crescent.append(a.bezier_interpolate(moon + Vector2(-39, 0), moon + Vector2(1, 35), b, t))
	draw_colored_polygon(crescent, Color("d2c1a2"))
	_poly([[42,432],[178,382],[276,392],[439,357],[569,393],[718,367],[868,385],[1011,352],[1238,414],[1238,585],[42,585]], Color("665251"))
	_poly([[42,504],[169,464],[264,471],[428,416],[550,455],[719,438],[810,461],[1022,416],[1238,481],[1238,585],[42,585]], Color("51413c"))
	# The roofs and illuminated windows put the launch on a familiar street.
	for i in range(14):
		var x := 67 + i * 83
		var y := 473 + (i * 13) % 63
		var width := 36 + (i * 7) % 25
		if i == 6 or i == 7:
			continue
		_poly([[x,y],[x + width * 0.47,y-22],[x + width,y],[x + width,y+41],[x,y+41]], Color("382d2b"))
		draw_rect(Rect2(x + 8,y + 9,7,12), Color("bd905f"))
		draw_rect(Rect2(x + width - 17,y + 10,8,11), Color("93744f"))
		if i % 3 == 0:
			draw_line(Vector2(x-4,y+20), Vector2(x-10,y-25), DARK, 2.6, true)
			draw_line(Vector2(x-7,y-2), Vector2(x-24,y-18), DARK, 1.3, true)
	for i in range(19, 0, -1):
		_oval(Vector2(583, 488), Vector2(253, 93) * i / 19.0, Color(1.0, 0.64, 0.34, 0.027))
	for i in range(18):
		var p := Vector2(419 + (i * 43) % 340, 474 + (i * 19) % 77)
		_oval(p, Vector2(28 + i % 7 * 5, 10 + i % 5 * 4), Color(0.77, 0.62, 0.46, 0.38))
	_poly([[575,357],[622,368],[602,405],[578,445],[529,504],[546,455],[561,399]], Color("be7852"), Color.TRANSPARENT)
	_poly([[586,363],[610,368],[591,407],[555,465],[570,414]], CREAM, Color.TRANSPARENT)


func _descent() -> void:
	_sky(Color("191f2d"), Color("59443f"))
	_stars(372)
	_earth(Vector2(965, 188))
	_poly([[42,413],[179,357],[350,378],[509,349],[640,380],[733,337],[855,369],[1031,314],[1143,357],[1238,343],[1238,585],[42,585]], Color("5c535a"))
	_poly([[42,457],[170,419],[288,424],[426,393],[539,426],[663,397],[806,425],[913,376],[1076,410],[1238,386],[1238,585],[42,585]], Color("7b665f"))
	_poly([[42,517],[172,490],[306,503],[505,450],[664,485],[819,451],[925,476],[1109,445],[1238,464],[1238,585],[42,585]], Color("9c7e65"))
	_poly([[42,560],[216,530],[381,566],[524,544],[715,552],[861,529],[1018,556],[1238,514],[1238,585],[42,585]], Color("816657"))
	for i in range(43):
		var p := Vector2(69 + (i * 73) % 1140, 473 + (i * 19) % 94)
		_poly([[p.x-7,p.y],[p.x-2,p.y-4],[p.x+5,p.y-3],[p.x+9,p.y]], Color("b09075"))
	_oval(Vector2(628, 495), Vector2(127, 16), Color(0.26, 0.17, 0.15, 0.3))
	for i in range(22):
		var spark := Vector2(405 - 11 * i, 278 - i * 3 + (i * 13) % 42)
		draw_line(spark, spark - Vector2(10 + (i * 7) % 42, 5), Color(0.92, 0.67, 0.43, 0.38 + (i % 4) * 0.13), 1.2, true)
	for i in range(12):
		var p := Vector2(660 + (i * 27) % 254, 451 + (i * 13) % 43)
		_oval(p, Vector2(38 + i % 4 * 7, 9 + i % 5 * 3), Color(0.90, 0.72, 0.53, 0.20))


func _earth(pos: Vector2) -> void:
	for i in range(15, 0, -1):
		draw_circle(pos, 56 * (1.0 + i / 17.0), Color(0.49, 0.63, 0.68, 0.014), true, -1, true)
	draw_circle(pos, 56, Color("829393"), true, -1, true)
	draw_set_transform(pos)
	_poly([[-48,-16],[-34,-36],[-14,-44],[9,-49],[20,-39],[10,-25],[-8,-22],[-19,-11],[-32,-9]], Color("c3b299"), Color.TRANSPARENT)
	_poly([[-32,3],[-17,-2],[-6,4],[-2,16],[11,20],[6,36],[-8,44],[-18,36],[-20,17]], Color("b1a28b"), Color.TRANSPARENT)
	_poly([[28,-37],[41,-26],[50,-10],[46,4],[28,6],[34,-6],[23,-16]], Color("c3b299"), Color.TRANSPARENT)
	draw_arc(Vector2.ZERO, 54, 2.9, 5.8, 48, Color("c2c7b4"), 1.5, true)
	draw_arc(Vector2.ZERO, 49, 0.16, 2.52, 40, Color(0.13, 0.17, 0.22, 0.55), 9, true)
	draw_set_transform(Vector2.ZERO)
