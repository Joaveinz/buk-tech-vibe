class_name WorldMap
extends RefCounted
## The shape of the world and the rules for moving in it.
## Server and client both use this, so a client can predict exactly what the server will allow.
## "done" is a Dictionary of finished lesson ids. Every gate check is made against it,
## which is why one player's progress can never open a gate for another player.

enum T { FOREST, GRASS, PATH, WATER, BRIDGE, STONE, TREE }

const TILE := 32
const SPEED := 150.0
const HALF := 9.0   ## half the width of a player's collision box, in pixels

var size := Vector2i(100, 72)
var cells := PackedByteArray()
var gate_grid := PackedInt32Array()   ## gate index + 1 for each cell, 0 = no gate
var gates: Array = []                 ## {id, kind, rect: Rect2i, requires, helper}
var areas: Array = []                 ## {id, rect: Rect2i}
var placements: Dictionary = {}       ## id -> {id, animal, tile: Vector2i, pos: Vector2}
var spawn := Vector2.ZERO
var fireflies: Array = []             ## Vector2 positions
var acorns: Array = []
var grove_tree := Vector2.ZERO


func _init(world: Dictionary, lessons: Dictionary) -> void:
	size = Vector2i(world["size"][0], world["size"][1])
	cells.resize(size.x * size.y)
	cells.fill(T.FOREST)
	gate_grid.resize(size.x * size.y)
	gate_grid.fill(0)
	for c in world["carve"]:
		var r := _rect(c["rect"])
		var t: int = T[str(c["t"]).to_upper()]
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				cells[y * size.x + x] = t
		if c.has("area"):
			areas.append({"id": c["area"], "rect": r})
	for g in world["gates"]:
		var gr := _rect(g["rect"])
		gates.append({"id": g["id"], "kind": g["kind"], "rect": gr, "requires": g["requires"], "helper": g.get("helper", "")})
		for y in range(gr.position.y, gr.end.y):
			for x in range(gr.position.x, gr.end.x):
				gate_grid[y * size.x + x] = gates.size()
	for p in world["placements"]:
		var tile := Vector2i(p["tile"][0], p["tile"][1])
		placements[p["id"]] = {"id": p["id"], "animal": p["animal"], "tile": tile, "pos": cell_center(tile)}
	spawn = cell_center(Vector2i(world["spawn"][0], world["spawn"][1]))
	grove_tree = cell_center(Vector2i(world["grove_tree"][0], world["grove_tree"][1]))
	var keep: Array = [world["spawn"], world["grove_tree"]]
	for p in world["placements"]:
		keep.append(p["tile"])
	for l in lessons.values():
		for part in l.get("challenge", {}).get("parts", []):
			keep.append(part["at"])
	for a in world["acorns"]:
		keep.append(a)
		acorns.append(cell_center(Vector2i(a[0], a[1])))
	_scatter_trees(world, keep)
	_place_fireflies(world, keep)


func _rect(a: Array) -> Rect2i:
	return Rect2i(a[0], a[1], a[2], a[3])


static func cell_center(c: Vector2i) -> Vector2:
	return Vector2(c.x * TILE + TILE / 2.0, c.y * TILE + TILE / 2.0)


static func to_cell(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / TILE), floori(p.y / TILE))


func in_bounds(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < size.x and c.y < size.y


func cell_type(c: Vector2i) -> int:
	return cells[c.y * size.x + c.x] if in_bounds(c) else T.FOREST


func _is_solid(t: int) -> bool:
	return t == T.FOREST or t == T.WATER or t == T.TREE


## Trees placed inside meadows. Same seed gives the same trees on every machine.
## They never touch paths, edges, animals or pickups, so they cannot block a route.
func _scatter_trees(world: Dictionary, keep: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(world["seed"])
	var density: float = world["scatter_trees"]
	for y in size.y:
		for x in size.x:
			var roll := rng.randf()
			if roll > density or cell_type(Vector2i(x, y)) != T.GRASS:
				continue
			if not _all_neighbours(Vector2i(x, y), T.GRASS, 1) or _near(Vector2i(x, y), keep, 3):
				continue
			if _near_gate(Vector2i(x, y), 3):
				continue
			cells[y * size.x + x] = T.TREE


func _place_fireflies(world: Dictionary, keep: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(world["seed"]) + 100
	var open_areas: Array = areas.filter(func(a): return not str(a["id"]).begins_with("secret"))
	var tries := 0
	while fireflies.size() < int(world["firefly_count"]) and tries < 5000:
		tries += 1
		var area: Dictionary = open_areas[rng.randi() % open_areas.size()]
		var r: Rect2i = area["rect"]
		var c := Vector2i(rng.randi_range(r.position.x + 1, r.end.x - 2), rng.randi_range(r.position.y + 1, r.end.y - 2))
		if _is_solid(cell_type(c)) or _near(c, keep, 2) or _near_gate(c, 2):
			continue
		var p := cell_center(c)
		if fireflies.any(func(q): return q.distance_to(p) < 160.0):
			continue
		fireflies.append(p)


func _all_neighbours(c: Vector2i, t: int, radius: int) -> bool:
	for dy in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			if cell_type(c + Vector2i(dx, dy)) != t:
				return false
	return true


func _near(c: Vector2i, points: Array, dist: int) -> bool:
	for p in points:
		if absi(p[0] - c.x) <= dist and absi(p[1] - c.y) <= dist:
			return true
	return false


func _near_gate(c: Vector2i, dist: int) -> bool:
	for g in gates:
		if Rect2i(g["rect"]).grow(dist).has_point(c):
			return true
	return false


func gate_index_at(c: Vector2i) -> int:
	return gate_grid[c.y * size.x + c.x] - 1 if in_bounds(c) else -1


func gate_open(gate_index: int, done: Dictionary) -> bool:
	for r in gates[gate_index]["requires"]:
		if not done.has(r):
			return false
	return true


func cell_blocked(c: Vector2i, done: Dictionary, free_roam: bool) -> bool:
	if _is_solid(cell_type(c)):
		return true
	var gi := gate_index_at(c)
	return gi >= 0 and not free_roam and not gate_open(gi, done)


func box_blocked(pos: Vector2, done: Dictionary, free_roam: bool) -> bool:
	for sx in [-HALF, HALF]:
		for sy in [-HALF, HALF]:
			if cell_blocked(to_cell(pos + Vector2(sx, sy)), done, free_roam):
				return true
	return false


## One movement step. The only way a position ever changes on the server.
func step(pos: Vector2, dir: Vector2, dt: float, done: Dictionary, free_roam := false) -> Vector2:
	var move := dir.limit_length(1.0) * SPEED * minf(dt, 0.1)
	var p := pos
	var try_x := Vector2(p.x + move.x, p.y)
	if not box_blocked(try_x, done, free_roam):
		p = try_x
	var try_y := Vector2(p.x, p.y + move.y)
	if not box_blocked(try_y, done, free_roam):
		p = try_y
	return p


## True when pos is standing room that this player could actually have walked to.
## Used for saved positions: floods outwards from the spawn through gates the player has opened.
func is_legal(pos: Vector2, done: Dictionary, free_roam := false) -> bool:
	if box_blocked(pos, done, free_roam):
		return false
	return reachable(done, free_roam).has(to_cell(pos))


func reachable(done: Dictionary, free_roam := false) -> Dictionary:
	var seen := {}
	var start := to_cell(spawn)
	var queue: Array = [start]
	seen[start] = true
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if seen.has(n) or not in_bounds(n) or cell_blocked(n, done, free_roam):
				continue
			seen[n] = true
			queue.append(n)
	return seen


func area_at(pos: Vector2) -> String:
	var c := to_cell(pos)
	for a in areas:
		if Rect2i(a["rect"]).has_point(c):
			return a["id"]
	return ""
