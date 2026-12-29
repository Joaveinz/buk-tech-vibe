extends Control
## A small map: ground colours, animals, obstacles you cannot pass yet (red) or can (green), me and the others.

var world: Node2D
var tex: ImageTexture
var scale_px := 2.0


func setup(w: Node2D) -> void:
	world = w
	var map: WorldMap = w.map
	var img := Image.create(map.size.x, map.size.y, false, Image.FORMAT_RGBA8)
	var colors := {
		WorldMap.T.FOREST: Color("1d4a2a"), WorldMap.T.GRASS: Color("6fc15a"), WorldMap.T.PATH: Color("d8b878"),
		WorldMap.T.WATER: Color("3b86cf"), WorldMap.T.BRIDGE: Color("a8723c"), WorldMap.T.STONE: Color("9ca3ad"),
		WorldMap.T.TREE: Color("2f7d3a"),
	}
	for y in map.size.y:
		for x in map.size.x:
			img.set_pixel(x, y, colors[map.cell_type(Vector2i(x, y))])
	tex = ImageTexture.create_from_image(img)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


var _wait := 0.0


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.1
		queue_redraw()


func _draw() -> void:
	if tex == null:
		return
	var map: WorldMap = world.map
	var k := size.x / float(map.size.x)
	draw_rect(Rect2(Vector2(-3, -3), Vector2(size.x + 6, map.size.y * k + 6)), Art.OUTLINE)
	draw_texture_rect(tex, Rect2(Vector2.ZERO, Vector2(size.x, map.size.y * k)), false)
	var to_map := func(p: Vector2) -> Vector2: return p / WorldMap.TILE * k
	var done: Dictionary = world.client.done()
	for i in map.gates.size():
		var r: Rect2i = map.gates[i]["rect"]
		var col := UiKit.GOOD if map.gate_open(i, done) else Color("ff4d4d")
		draw_rect(Rect2(Vector2(r.position) * k, Vector2(r.size) * k).grow(1.0), col, false, 2.0)
	for a in world.animals.values():
		draw_circle(to_map.call(a.position), 3.0, Color("ffd23f"))
	for id in world.avatars:
		if id == world.client.my_id:
			continue
		draw_circle(to_map.call(world.avatars[id].position), 2.5, Art.PLAYER_COLORS[world.avatars[id].color % 8])
	var me: Vector2 = to_map.call(world.my_pos)
	draw_circle(me, 5.0, Art.OUTLINE)
	draw_circle(me, 3.5, Color.WHITE)
