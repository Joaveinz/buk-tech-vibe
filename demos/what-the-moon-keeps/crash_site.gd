extends Node2D
## Inked lunar landscape. The background is static; the hatch lamp is a separate draw layer.

const INK := Color("251c1b")
const HATCH := Vector2(382, 422)
var repaired: bool = false
var coupling_taken: bool = false
var hull_only: bool = false
var rng := RandomNumberGenerator.new()


func _draw() -> void:
	rng.seed = 1702
	if hull_only:
		_ship(false)
		_shape([[342,399],[355,385],[390,395],[420,417],[429,438],[410,461],[378,453],[350,436]], Color("876a57"), INK, 2)
		draw_circle(Vector2(407, 433), 3, Color("e4bf86"), true, -1, true)
		return
	_landscape()
	_ship(true)
	_hatch()


func _shape(coords: Array, color: Color, edge: Color = Color.TRANSPARENT, width: float = 1.0) -> void:
	var points := PackedVector2Array()
	for p: Array in coords:
		points.append(Vector2(p[0], p[1]))
	draw_colored_polygon(points, color)
	if edge.a > 0.0:
		points.append(points[0])
		draw_polyline(points, edge, width, true)


func _oval(p: Vector2, size: Vector2, color: Color) -> void:
	draw_set_transform(p, 0, size)
	draw_circle(Vector2.ZERO, 1.0, color, true, -1, true)
	draw_set_transform(Vector2.ZERO)


func _glow(p: Vector2, radius: float, tint: Color) -> void:
	for i in range(20, 0, -1):
		draw_circle(p, radius * i / 20.0, tint, true, -1, true)


func _landscape() -> void:
	for y in range(0, 650, 3):
		draw_rect(Rect2(0, y, 1280, 3), Color("171c29").lerp(Color("987361"), minf(y / 380.0, 1.0)))
	for i in range(290):
		var p := Vector2(rng.randf_range(0, 1280), rng.randf_range(0, 314))
		draw_circle(p, rng.randf_range(0.28, 1.15), Color(0.97, 0.83, 0.67, rng.randf_range(0.17, 0.65)), true, -1, true)
	var earth := Vector2(947, 135)
	_glow(earth, 150, Color(0.55, 0.66, 0.72, 0.013))
	draw_circle(earth, 70, Color("454d56"), true, -1, true)
	draw_circle(earth, 68, Color("829393"), true, -1, true)
	_shape([[887,111],[906,91],[933,77],[960,80],[969,91],[952,100],[946,112],[925,112],[916,132],[899,128]], Color("c3b299"))
	_shape([[907,143],[927,135],[942,143],[945,155],[960,161],[949,171],[943,187],[930,192],[922,172]], Color("ac9d81"))
	_shape([[978,90],[996,103],[1006,125],[1001,142],[979,141],[984,121],[970,109]], Color("c3b299"))
	for i in range(92):
		var p := Vector2(rng.randf_range(-58, 58), rng.randf_range(-60, 60))
		if p.length() < 56.0:
			draw_line(earth + p, earth + p + Vector2(rng.randf_range(3, 10), -1), Color(0.96, 0.90, 0.76, 0.20), 1, true)
	draw_arc(earth, 67, 2.8, 5.8, 64, Color("c8d0be"), 1.5, true)
	draw_arc(earth, 60, 0.12, 2.5, 48, Color(0.13, 0.17, 0.22, 0.5), 10, true)
	_shape([[0,329],[75,304],[138,312],[197,279],[241,297],[302,276],[374,295],[438,257],[487,270],[522,247],[562,248],[627,216],[675,243],[729,246],[784,271],[865,251],[939,259],[1003,238],[1075,255],[1142,230],[1207,265],[1280,254],[1280,650],[0,650]], Color("58515a"))
	_shape([[418,273],[487,270],[522,247],[562,248],[627,216],[600,252],[571,259],[545,287],[483,299]], Color("78676a"))
	_shape([[0,359],[138,324],[265,350],[394,319],[491,333],[567,312],[630,310],[711,281],[754,292],[795,276],[884,300],[941,272],[1024,300],[1092,272],[1164,304],[1280,284],[1280,671],[0,671]], Color("71605c"), Color("4e4448"))
	_shape([[0,405],[161,363],[286,395],[388,359],[484,380],[575,351],[668,367],[772,329],[834,345],[909,340],[995,309],[1073,325],[1142,359],[1280,332],[1280,720],[0,720]], Color("8e7261"), Color("5d4c48"))
	_shape([[0,480],[180,457],[277,464],[420,427],[518,452],[632,412],[757,442],[893,400],[995,428],[1115,408],[1280,428],[1280,720],[0,720]], Color("a3856c"))
	_shape([[0,598],[153,580],[270,610],[453,573],[623,589],[780,580],[928,600],[1144,569],[1280,586],[1280,720],[0,720]], Color("856654"))
	# Two grooves across the dust, with a broken trail branching up toward the ridge.
	_shape([[40,605],[154,546],[264,524],[333,502],[297,529],[228,546],[163,553],[90,583]], Color("60483f"))
	_shape([[65,610],[178,562],[296,536],[346,507],[317,544],[218,566],[151,577]], Color("735447"))
	for i in range(30):
		var f := i / 30.0
		var p := Vector2(438 + f * 308, 508 - 102 * f + sin(f * PI) * 14)
		var length := rng.randf_range(2, 12)
		draw_line(p, p + Vector2(length, -length * 0.32), Color("79604e"), rng.randf_range(0.8, 2.2), true)
	for i in range(1900):
		var p := Vector2(rng.randf_range(0, 1278), rng.randf_range(306, 720))
		var alpha := rng.randf_range(0.12, 0.39)
		var length := rng.randf_range(0.6, 6.0) * lerpf(0.55, 1.4, (p.y - 306) / 414)
		var tint := Color(0.28, 0.20, 0.19, alpha) if i % 3 else Color(0.87, 0.74, 0.59, alpha)
		draw_line(p, p + Vector2(length, length * rng.randf_range(-0.23, 0.23)), tint, 0.8, true)
	_crater(Vector2(788, 407), Vector2(75, 18))
	_crater(Vector2(892, 562), Vector2(138, 33))
	_crater(Vector2(1163, 473), Vector2(79, 17))
	_crater(Vector2(611, 536), Vector2(52, 10))
	for i in range(48):
		var p := Vector2(rng.randf_range(21, 1257), rng.randf_range(365, 610))
		if p.x < 476 and p.y < 525:
			continue
		_rock(p, rng.randf_range(3, 13))
	for p in [Vector2(959, 383), Vector2(1006, 376), Vector2(1046, 396), Vector2(1108, 414)]:
		_rock(p, rng.randf_range(22, 38))
	_shape([[982,365],[1009,357],[1016,361],[990,372]], Color("bfa685"), INK)
	_rock(Vector2(812, 397), 22.0)
	if not coupling_taken:
		draw_arc(Vector2(789, 407), 7, 0.05, 2.95, 16, Color("d19056"), 2.2, true)
		draw_circle(Vector2(782, 407), 1.8, Color("e2c69b"), true, -1, true)
		draw_circle(Vector2(796, 407), 1.8, Color("e2c69b"), true, -1, true)
	_shape([[445,598],[474,583],[515,584],[536,570],[574,579],[607,596],[565,600],[537,595],[504,607],[470,601]], Color("b99b7a"), Color("725648"))
	draw_polyline(PackedVector2Array([Vector2(474,583),Vector2(515,584),Vector2(536,570),Vector2(574,579)]), Color("e0be90"), 1.1, true)


func _crater(p: Vector2, size: Vector2) -> void:
	_oval(p + Vector2(0, 3), size, Color("ba9a78"))
	_oval(p, size * Vector2(0.97, 0.86), Color("775a4b"))
	_oval(p - Vector2(3, 1), size * Vector2(0.89, 0.60), Color("61483f"))
	_oval(p + Vector2(6, 4), size * Vector2(0.72, 0.39), Color("8e6c55"))
	for i in range(22):
		var a := rng.randf_range(0, TAU)
		var d := rng.randf_range(0.79, 1.19)
		var mark := p + Vector2(cos(a), sin(a)) * size * d
		draw_line(mark, mark + Vector2(rng.randf_range(1, 6), -1), Color("624b41"), 0.7, true)


func _rock(p: Vector2, size: float) -> void:
	_oval(p + Vector2(size * 0.39, 0), Vector2(size * 1.3, size * 0.20), Color(0.22, 0.14, 0.13, 0.29))
	var l := p + Vector2(-size, 0)
	var m := p + Vector2(-size * 0.44, -size * 0.74)
	var r := p + Vector2(size * 0.36, -size * 0.61)
	var b := p + Vector2(size * 0.95, 0)
	var middle := p + Vector2(size * 0.26, -size * 0.29)
	_shape([[l.x,l.y],[m.x,m.y],[r.x,r.y],[b.x,b.y]], Color("695449"), Color("493937"), 0.8)
	_shape([[l.x,l.y],[m.x,m.y],[r.x,r.y],[middle.x,middle.y]], Color("aa8d70"), Color("716050"), 0.6)


func _ship(wrecked: bool) -> void:
	if wrecked:
		_oval(Vector2(294, 496), Vector2(224, 33), Color(0.22, 0.13, 0.12, 0.48))
	_shape([[161,395],[111,436],[107,483],[139,472],[162,446],[260,425]], Color("55423e"), INK, 2)
	_shape([[230,461],[217,476],[190,493],[212,500],[254,490],[288,465]], Color("665147"), INK, 2)
	_shape([[366,459],[412,474],[443,501],[471,500],[458,477],[430,448]], Color("5a4540"), INK, 2)
	_shape([[123,209],[187,218],[234,242],[284,274],[343,313],[401,348],[445,390],[450,445],[427,472],[373,490],[312,487],[237,460],[181,421],[138,364],[111,301],[103,252]], Color("8f6958"), INK, 2.5)
	_shape([[123,209],[187,218],[234,242],[284,274],[343,313],[401,348],[445,390],[410,390],[343,358],[288,321],[235,290],[177,249],[112,236]], Color("bfa085"), INK)
	_shape([[146,364],[210,399],[273,424],[333,451],[388,457],[425,440],[447,424],[450,445],[427,472],[373,490],[312,487],[237,460],[181,421]], Color("5b4541"), INK)
	_shape([[179,254],[224,279],[265,320],[249,357],[202,341],[168,298]], Color("4c494b"), INK, 2)
	_shape([[180,257],[222,280],[263,319],[244,330],[205,312],[174,282]], Color("7d8887"), INK)
	_shape([[173,281],[205,312],[244,330],[252,326],[243,344],[208,330]], Color("595d60"))
	draw_line(Vector2(183,268), Vector2(242,310), Color("bdc7b8"), 1.7, true)
	if wrecked:
		draw_polyline(PackedVector2Array([Vector2(223,282),Vector2(214,305),Vector2(222,310),Vector2(215,328),Vector2(220,345)]), Color("ccd0bc"), 1, true)
	_shape([[277,295],[333,330],[356,365],[327,406],[281,395],[250,374],[266,343]], Color("97795f"), INK)
	_shape([[141,361],[162,368],[186,397],[228,426],[209,435],[182,419]], Color("aa856b"), INK)
	_shape([[290,396],[316,414],[323,441],[296,432],[270,419],[272,407]], Color("a48165"), INK)
	_shape([[387,349],[420,369],[441,389],[428,405],[407,390],[380,375]], Color("89715b"), INK)
	for i in range(15):
		var q := Vector2(137 + i * 19, 231 + i * 10.2)
		draw_circle(q, 2.2, INK, true, -1, true)
		draw_circle(q - Vector2(0.45, 0.55), 0.8, Color("dfbc98"), true, -1, true)
	for i in range(8):
		var q := Vector2(201 + i * 17, 424 + i * 7.4)
		draw_line(q, q + Vector2(9, 13), Color("a4806c"), 1, true)
	for i in range(72):
		var x := rng.randf_range(155, 394)
		var y := 282 + (x - 155) * 0.59 + rng.randf_range(30, 102)
		if x < 250 and y < 357:
			continue
		var p := Vector2(x, y)
		draw_line(p, p + Vector2(rng.randf_range(2, 12), 3), Color(0.24, 0.14, 0.13, 0.24), 0.8, true)
	for i in range(5):
		var q := Vector2(289 + i * 4, 350 + i * 3)
		draw_line(q, q + Vector2(25, 15), INK, 2, true)
		draw_line(q + Vector2(-1, 1), q + Vector2(23, 16), Color("ad8c70"), 0.8, true)
	draw_polyline(PackedVector2Array([Vector2(115,269),Vector2(136,309),Vector2(129,344),Vector2(157,394)]), Color("a6876e"), 3, true)
	draw_line(Vector2(144,233), Vector2(110,170), INK, 3, true)
	draw_line(Vector2(110,170), Vector2(88,158), Color("b09276"), 1.4, true)
	draw_circle(Vector2(88, 158), 2.6, Color("9e735e"))


func _hatch() -> void:
	# Bent lid, warm service lamp, and two disconnected terminals.
	_shape([[328,405],[348,381],[389,388],[426,416],[437,444],[413,477],[372,466],[341,445]], Color("a58266"), INK, 2)
	_shape([[344,411],[353,395],[387,402],[420,423],[423,444],[407,461],[375,451],[351,436]], Color("2e2323"), INK, 2)
	_shape([[347,401],[324,370],[333,343],[354,345],[390,376],[390,398],[374,405]], Color("9c7a62"), INK, 2)
	_shape([[347,397],[330,370],[337,352],[353,355],[382,379],[382,395],[373,399]], Color("54413a"), INK)
	for i in range(5):
		var p := Vector2(340 + 6 * i, 361 + 5 * i)
		draw_line(p, p + Vector2(2, 15), Color("a38269"), 1, true)
	draw_polyline(PackedVector2Array([Vector2(355,405),Vector2(351,419),Vector2(362,432),Vector2(371,431),Vector2(378,445)]), Color("a86642"), 2, true)
	draw_polyline(PackedVector2Array([Vector2(385,411),Vector2(403,418),Vector2(415,432),Vector2(404,442)]), Color("b78650"), 2.5, true)
	var lamp := HATCH + Vector2(-8, -12)
	var color := Color("c4dab2") if repaired else Color("ffd08a")
	_glow(lamp, 66, Color(color, 0.016))
	_glow(lamp, 20, Color(color, 0.045))
	draw_circle(lamp, 4.0, color, true, -1, true)
	draw_circle(lamp - Vector2(1, 1), 2.0, Color("fff0c4"), true, -1, true)
	draw_polyline(PackedVector2Array([Vector2(351,395),Vector2(386,402),Vector2(417,423)]), Color("f6c284"), 2, true)
	for p in [Vector2(377, 439), Vector2(397, 449)]:
		draw_circle(p, 5, INK, true, -1, true)
		draw_circle(p - Vector2(1, 1), 2.6, Color("b6a994"), true, -1, true)
	if repaired:
		draw_arc(Vector2(387, 442), 11, 0.25, 3.0, 16, Color("d39f62"), 3, true)
