extends Node2D
## Feet stay planted during the idle; torso, helmet, and pack shift together.

const INK := Color("292223")
const CLOTH := Color("cbbb9a")
const SHADE := Color("95816c")
var stride: bool = false
var phase: float = 0.0


func _process(delta: float) -> void:
	if visible:
		phase = fmod(phase + delta, TAU * 10.0)
		queue_redraw()


func _shape(coords: Array, color: Color, edge: bool = true) -> void:
	var points := PackedVector2Array()
	for p: Array in coords:
		points.append(Vector2(p[0], p[1]))
	draw_colored_polygon(points, color)
	if edge:
		points.append(points[0])
		draw_polyline(points, INK, 1.15, true)


func _draw() -> void:
	draw_set_transform(Vector2(3, -1), 0, Vector2(23, 5))
	draw_circle(Vector2.ZERO, 1, Color(0.16, 0.10, 0.11, 0.41), true, -1, true)
	draw_set_transform(Vector2.ZERO)
	var step := sin(phase * 10.0) * 4.5 if stride else 0.0
	draw_set_transform(Vector2(step, 0))
	_shape([[0,-30],[15,-29],[18,-12],[18,-4],[21,-1],[11,1],[6,-2],[5,-12]], SHADE)
	draw_line(Vector2(9,-19), Vector2(13,-6), Color("6b584b"), 1, true)
	draw_set_transform(Vector2(-step, 0))
	_shape([[-15,-32],[5,-30],[2,-17],[-1,-6],[0,0],[-18,1],[-20,-2],[-17,-7],[-17,-19]], CLOTH)
	_shape([[-19,-4],[-9,-4],[-7,-8],[-1,-7],[0,0],[-18,1],[-20,-2]], Color("64514a"))
	_shape([[-15,-20],[-6,-22],[-3,-17],[-5,-12],[-14,-12]], Color("9f6c56"))
	for y in [-19, -16, -13]:
		draw_line(Vector2(-14, y), Vector2(-11, y + 1), Color("e4baa1"), 0.65, true)
	var sway := sin(phase * 2.0)
	var breath := absf(step) * -0.25 if stride else sway * 0.75
	draw_set_transform(Vector2(sway, breath), sway * 0.014)
	# Repurposed metal case, mismatched valves, and a loop of hose.
	_shape([[9,-66],[27,-67],[32,-61],[33,-36],[27,-27],[13,-27],[9,-36]], Color("6b594f"))
	_shape([[24,-65],[30,-61],[31,-40],[28,-35],[23,-37],[22,-57]], Color("ab8a70"))
	_shape([[25,-57],[34,-57],[35,-38],[30,-33],[26,-38]], Color("7e9290"))
	draw_line(Vector2(27,-61), Vector2(28,-57), Color("d0ad79"), 2, true)
	draw_line(Vector2(27,-51), Vector2(34,-50), INK, 2, true)
	draw_line(Vector2(27,-43), Vector2(34,-42), INK, 2, true)
	draw_arc(Vector2(26,-31), 8, -0.3, 2.8, 16, INK, 3.5, true)
	draw_arc(Vector2(26,-31), 8, -0.3, 2.8, 16, Color("a97957"), 1.3, true)
	var indicator := Color("e9bd7e") if sin(phase * 1.5) > -0.35 else Color("795a3b")
	draw_circle(Vector2(30, -60), 1.65, indicator, true, -1, true)
	# Taped sleeves, shoulder straps, collar and worn utility belt.
	_shape([[-15,-56],[-4,-63],[12,-59],[19,-52],[17,-40],[14,-29],[3,-26],[-13,-28],[-19,-36]], CLOTH)
	_shape([[5,-59],[11,-58],[13,-48],[12,-35],[8,-32],[4,-34],[6,-49]], Color("775747"))
	_shape([[-16,-52],[-12,-48],[-14,-38],[-18,-34],[-25,-39],[-24,-47]], SHADE)
	_shape([[12,-53],[18,-50],[18,-40],[14,-34],[8,-35],[9,-42]], Color("aa9377"))
	_shape([[9,-37],[14,-35],[12,-29],[7,-27],[4,-30],[5,-34]], Color("61554f"))
	_shape([[-15,-34],[-2,-32],[12,-34],[12,-29],[3,-27],[-14,-29]], Color("69534a"))
	draw_rect(Rect2(-5,-33,6,5), Color("ad8c68"), false, 1)
	draw_line(Vector2(-14,-49), Vector2(-19,-43), Color("f0d9a9"), 0.8, true)
	_shape([[-11,-52],[-5,-51],[-5,-45],[-12,-45]], Color("9b6756"))
	draw_line(Vector2(-10,-49), Vector2(-6,-48), Color("e3c0a1"), 0.8, true)
	# Helmet rim and glass, lit by the warm lamp to his left.
	_shape([[-15,-62],[-13,-68],[11,-68],[14,-61],[11,-57],[-9,-57]], Color("857565"))
	draw_circle(Vector2(-3,-75), 17, INK, true, -1, true)
	draw_circle(Vector2(-3,-75), 15.6, Color("c5af91"), true, -1, true)
	_shape([[-17,-80],[-13,-86],[-4,-89],[3,-86],[6,-80],[4,-73],[-2,-66],[-10,-65],[-16,-70]], Color("4e6264"))
	_shape([[-14,-79],[-11,-84],[-4,-85],[-6,-79],[-9,-75],[-12,-74]], Color("d6b68e"), false)
	_shape([[-13,-73],[-8,-75],[-3,-75],[3,-78],[1,-72],[-5,-67],[-10,-67]], Color("768580"), false)
	draw_arc(Vector2(-3,-75), 15, 3.55, 5.1, 18, Color("f0d6a4"), 1.2, true)
	draw_circle(Vector2(9,-75), 3.2, INK, true, -1, true)
	draw_circle(Vector2(9,-75), 1.8, Color("977f68"), true, -1, true)
	draw_set_transform(Vector2.ZERO)
