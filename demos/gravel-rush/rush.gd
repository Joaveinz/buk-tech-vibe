extends Node2D

const Scores = preload("res://leaderboard.gd")
const Course = preload("res://course_art.gd")
const Results = preload("res://results.gd")
const Moto = preload("res://moto.gd")
const START := 132.0
const FINISH := 10170.0
const FLIP_POINTS := 100
const FLIP_GRACE := 0.20
const LANDING_HOLD := 0.055
const GRAVEL := [Vector2(4670, 4820)]
const FEATURES := {
	1030.0: "TRUCK LAUNCH",
	2530.0: "THE DOUBLES",
	4020.0: "ROCK GAP",
	5520.0: "SHELF DROP",
	7300.0: "PUMP BOWL",
	8930.0: "FINAL STEP-UP",
}

enum Run { READY, RIDING, CRASHED, FINISHED }

var track := PackedVector2Array([
	Vector2(-800, 471), Vector2(440, 471), Vector2(710, 446), Vector2(1040, 466),
	# Tip the dump bed into a long landing slope.
	Vector2(1290, 475), Vector2(1435, 445), Vector2(1575, 348), Vector2(1645, 348),
	Vector2(1870, 477), Vector2(2100, 534), Vector2(2250, 534), Vector2(2430, 490),
	# Two short crests and a long tabletop.
	Vector2(2620, 490), Vector2(2750, 438), Vector2(2830, 490), Vector2(2890, 502),
	Vector2(3010, 429), Vector2(3090, 481), Vector2(3200, 492), Vector2(3370, 432),
	Vector2(3550, 432), Vector2(3780, 489), Vector2(4000, 489),
	# Long approach, steep lip, and a shallow way out of the rock bed.
	Vector2(4210, 470), Vector2(4390, 380), Vector2(4450, 345), Vector2(4590, 492),
	Vector2(4660, 511), Vector2(4695, 505), Vector2(4740, 517), Vector2(4785, 508),
	Vector2(4830, 516), Vector2(4890, 507), Vector2(5040, 473), Vector2(5190, 391),
	# A steep shelf down into a catch berm.
	Vector2(5380, 326), Vector2(5715, 326), Vector2(5775, 380), Vector2(5920, 542),
	Vector2(5995, 550), Vector2(6045, 544), Vector2(6105, 490), Vector2(6155, 466),
	Vector2(6250, 474), Vector2(6330, 501), Vector2(6450, 465),
	Vector2(6570, 429), Vector2(6710, 440), Vector2(6840, 516), Vector2(7090, 521),
	# Broad rolling bowl: carry speed out rather than stopping on the climb.
	Vector2(7390, 472), Vector2(7460, 472), Vector2(7590, 501), Vector2(7760, 572),
	Vector2(7910, 600), Vector2(8040, 586), Vector2(8240, 520), Vector2(8440, 433),
	Vector2(8640, 391), Vector2(8810, 420), Vector2(8950, 479),
	# Low speed finish remains reachable by riding up the far bank.
	Vector2(9080, 482), Vector2(9240, 435), Vector2(9360, 358), Vector2(9530, 427),
	Vector2(9660, 401), Vector2(9840, 338), Vector2(9970, 338), Vector2(10180, 391),
	Vector2(10500, 450), Vector2(11600, 450),
])

var bike := Vector2.ZERO
var view := Vector2.ZERO
var speed := 0.0
var angle := 0.0
var wheel_spin := 0.0
var elapsed := 0.0
var stunt_points := 0
var stunt_message := ""
var stunt_message_time := 0.0
var _air_rotation := 0.0
var _was_airborne := false
var _clean_landing_time := 0.0
var _pending_flips := 0
var _pending_front_flip := false
var state := Run.READY
var crushed := false
var scores := Scores.new()
var art: Node2D
var results: CanvasLayer
var moto: RigidBody2D


func _ready() -> void:
	var terrain := StaticBody2D.new()
	terrain.collision_layer = Moto.TRACK_MASK
	terrain.collision_mask = 0
	var outline := ConcavePolygonShape2D.new()
	var segments := PackedVector2Array()
	for i in range(track.size() - 1):
		segments.append(track[i])
		segments.append(track[i + 1])
	outline.segments = segments
	var shape := CollisionShape2D.new()
	shape.shape = outline
	terrain.add_child(shape)
	add_child(terrain)
	moto = Moto.new(self)
	add_child(moto)
	scores.load_scores()
	art = Course.new(self)
	add_child(art)
	results = Results.new(self)
	add_child(results)
	reset_run()


func reset_run() -> void:
	moto.reset_at(Vector2(START, height_at(START) - 23.0))
	bike = moto.axles()
	view = Vector2.ZERO
	speed = 0.0
	angle = 0.0
	wheel_spin = 0.0
	elapsed = 0.0
	stunt_points = 0
	stunt_message = ""
	stunt_message_time = 0.0
	_air_rotation = 0.0
	_was_airborne = false
	_clean_landing_time = 0.0
	_pending_flips = 0
	crushed = false
	state = Run.READY
	results.hide_results()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"restart_run"):
		reset_run()
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	update_race(delta, Input.is_action_pressed(&"throttle"), Input.is_action_pressed(&"brake"),
		Input.get_axis(&"lean_back", &"lean_forward"))


func update_race(delta: float, throttle: bool, brake: bool, lean: float) -> void:
	if state == Run.READY and throttle:
		state = Run.RIDING
		moto.freeze = false
	if state == Run.RIDING:
		var previous := bike
		bike = moto.axles()
		angle = moto.rotation
		speed = moto.linear_velocity.x
		wheel_spin = fposmod(wheel_spin + (bike.x - previous.x) / 10.0, TAU)
		elapsed += delta
		if moto.helmet_hit(previous + Moto.HELMET.rotated(moto.previous_angle), bike + Moto.HELMET.rotated(angle)):
			state = Run.CRASHED
			crushed = true
			moto.freeze = true
		elif bike.x >= FINISH:
			elapsed -= delta * (bike.x - FINISH) / (bike.x - previous.x)
			state = Run.FINISHED
			moto.freeze = true
			results.show_results(roundi(elapsed * 1000.0), stunt_points)
		else:
			moto.drive(throttle, brake, lean)
			_update_stunts(delta)
		moto.previous_angle = angle
	var target := Vector2(maxf(0.0, bike.x - 275.0 + speed * 0.12), clampf((bike.y - 420.0) * 0.85, -165.0, 160.0))
	view = view.lerp(target, 1.0 - exp(-delta * 6.0))
	art.queue_redraw()


func _update_stunts(delta: float) -> void:
	stunt_message_time = maxf(0.0, stunt_message_time - delta)
	var frame_hit := moto.get_contact_count() > 0
	if moto.contacts == 0:
		_pending_flips = 0
		_clean_landing_time = 0.0
		if frame_hit:
			_air_rotation = 0.0
			_was_airborne = false
		else:
			_air_rotation += angle_difference(moto.previous_angle, angle)
			_was_airborne = true
		return
	if _was_airborne:
		_air_rotation += angle_difference(moto.previous_angle, angle)
		_pending_flips = floori((absf(_air_rotation) + FLIP_GRACE) / TAU)
		_pending_front_flip = _air_rotation > 0.0
		_air_rotation = 0.0
		_was_airborne = false
	if _pending_flips == 0:
		return
	if frame_hit:
		_pending_flips = 0
		_clean_landing_time = 0.0
		return
	_clean_landing_time += delta
	if moto.contacts == 2 or _clean_landing_time >= LANDING_HOLD:
		var earned := _pending_flips * FLIP_POINTS
		stunt_points += earned
		var trick_name := "FRONT FLIP" if _pending_front_flip else "BACKFLIP"
		stunt_message = "%s  +%d" % [trick_name, earned]
		stunt_message_time = 1.4
		_pending_flips = 0
		_clean_landing_time = 0.0


func flip_progress() -> float:
	return absf(_air_rotation) / TAU if _was_airborne else 0.0


func segment_at(x: float) -> int:
	var low := 0
	var high := track.size() - 1
	while high - low > 1:
		var mid := (low + high) >> 1
		if track[mid].x <= x:
			low = mid
		else:
			high = mid
	return low


func height_at(x: float) -> float:
	var i := segment_at(x)
	var a := track[i]
	var b := track[i + 1]
	return lerpf(a.y, b.y, clampf((x - a.x) / (b.x - a.x), 0.0, 1.0))


func on_gravel(x: float) -> bool:
	return x >= GRAVEL[0].x and x <= GRAVEL[0].y
