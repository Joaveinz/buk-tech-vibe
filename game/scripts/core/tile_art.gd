class_name TileArt
extends RefCounted
## Paints the ground tiles into one small image at start-up and wraps it in a TileSet.
## Tile columns in the atlas: forest, grass A, grass B, flowers, path, water, bridge, stone, tree on grass.

const N := 32
enum Col { FOREST, GRASS_A, GRASS_B, FLOWERS, PATH, WATER, BRIDGE, STONE, TREE }


static func make_tileset() -> TileSet:
	var img := Image.create(N * 9, N, false, Image.FORMAT_RGBA8)
	for i in 9:
		_paint(img, i)
	var tex := ImageTexture.create_from_image(img)
	var ts := TileSet.new()
	ts.tile_size = Vector2i(N, N)
	var src := TileSetAtlasSource.new()
	src.texture = tex
	src.texture_region_size = Vector2i(N, N)
	for i in 9:
		src.create_tile(Vector2i(i, 0))
	ts.add_source(src, 0)
	return ts


## Which atlas column to use for a cell. Hashing the position keeps variation stable on every machine.
static func column_for(t: int, x: int, y: int) -> int:
	var h := (x * 73856093) ^ (y * 19349663)
	match t:
		WorldMap.T.FOREST:
			return Col.FOREST
		WorldMap.T.GRASS:
			var r := absi(h) % 20
			return Col.FLOWERS if r == 0 else (Col.GRASS_B if r < 8 else Col.GRASS_A)
		WorldMap.T.PATH:
			return Col.PATH
		WorldMap.T.WATER:
			return Col.WATER
		WorldMap.T.BRIDGE:
			return Col.BRIDGE
		WorldMap.T.STONE:
			return Col.STONE
		WorldMap.T.TREE:
			return Col.TREE
	return Col.GRASS_A


static func _paint(img: Image, col: int) -> void:
	var x0 := col * N
	var rng := RandomNumberGenerator.new()
	rng.seed = 1000 + col
	match col:
		Col.FOREST:
			_fill(img, x0, Color("1d4a2a"))
			_disc(img, x0, 9, 10, 12, Color("0f2d19"))
			_disc(img, x0, 9, 9, 10, Color("2f6d3c"))
			_disc(img, x0, 7, 7, 4, Color("43904f"))
			_disc(img, x0, 23, 22, 12, Color("0f2d19"))
			_disc(img, x0, 23, 21, 10, Color("2a6336"))
			_disc(img, x0, 21, 19, 4, Color("3d8548"))
		Col.GRASS_A, Col.GRASS_B, Col.FLOWERS:
			_fill(img, x0, Color("6fc15a") if col != Col.GRASS_B else Color("66b852"))
			for i in 7:
				_blade(img, x0 + rng.randi_range(2, 29), rng.randi_range(4, 29), Color("4f9f43"))
			if col == Col.FLOWERS:
				for p in [Vector2i(8, 9), Vector2i(21, 14), Vector2i(13, 24)]:
					_disc(img, x0, p.x, p.y, 3, Color("ffffff"))
					_disc(img, x0, p.x, p.y, 1, Color("ffd23f"))
		Col.PATH:
			_fill(img, x0, Color("d8b878"))
			for i in 8:
				_disc(img, x0, rng.randi_range(2, 29), rng.randi_range(2, 29), 1, Color("b99a5c"))
		Col.WATER:
			_fill(img, x0, Color("3b86cf"))
			for y in [6, 14, 22, 29]:
				for x in range(4, 28):
					if (x + y) % 8 < 4:
						img.set_pixel(x0 + x, y, Color("78b8f0"))
		Col.BRIDGE:
			_fill(img, x0, Color("3b86cf"))
			for y in range(0, N, 8):
				for yy in range(y, y + 7):
					for x in N:
						img.set_pixel(x0 + x, yy, Color("a8723c") if yy % 8 < 6 else Color("6b4522"))
		Col.STONE:
			_fill(img, x0, Color("9ca3ad"))
			for i in 5:
				_disc(img, x0, rng.randi_range(3, 28), rng.randi_range(3, 28), 2, Color("848b95"))
			for x in range(5, 20):
				img.set_pixel(x0 + x, 12 + (x % 3), Color("7a818b"))
		Col.TREE:
			_fill(img, x0, Color("6fc15a"))
			for i in 5:
				_blade(img, x0 + rng.randi_range(2, 29), rng.randi_range(18, 29), Color("4f9f43"))
			_disc(img, x0, 16, 26, 4, Color("4a8f3d"))
			for y in range(18, 29):
				for x in range(14, 18):
					img.set_pixel(x0 + x, y, Color("5b3a1e"))
			_disc(img, x0, 16, 12, 13, Color("0f2d19"))
			_disc(img, x0, 16, 12, 11, Color("2f7d3a"))
			_disc(img, x0, 12, 8, 4, Color("4aa356"))


static func _fill(img: Image, x0: int, c: Color) -> void:
	for y in N:
		for x in N:
			img.set_pixel(x0 + x, y, c)


static func _disc(img: Image, x0: int, cx: int, cy: int, r: int, c: Color) -> void:
	for y in range(maxi(0, cy - r), mini(N, cy + r + 1)):
		for x in range(maxi(0, cx - r), mini(N, cx + r + 1)):
			if (x - cx) * (x - cx) + (y - cy) * (y - cy) <= r * r:
				img.set_pixel(x0 + x, y, c)


static func _blade(img: Image, x: int, y: int, c: Color) -> void:
	for i in 3:
		if y - i >= 0 and x < img.get_width():
			img.set_pixel(x, y - i, c)
