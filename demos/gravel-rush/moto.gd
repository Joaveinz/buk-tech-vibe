extends RigidBody2D

const TRACK_MASK := 2
const HELMET := Vector2(1, -34)
const HELMET_RADIUS := 6.5
const TIRE_RADIUS := 10.0
const PROBE_LENGTH := 30.0
const SPRING := 116.0
const SHOCK := 8.5
const ENGINE_SPEED := 595.0
const AIR_SPIN := 12.8

var course: Node2D
var previous_angle := 0.0
var contacts := 0
var tire_offsets := Vector2.ZERO
var _air_control_used := false


func _init(race: Node2D) -> void:
	course = race
	collision_layer = 1
	collision_mask = TRACK_MASK
	center_of_mass_mode = CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector2.ZERO
	inertia = 267.0
	continuous_cd = CCD_MODE_CAST_SHAPE
	contact_monitor = true
	max_contacts_reported = 4
	can_sleep = false
	linear_damp_mode = DAMP_MODE_REPLACE
	linear_damp = 0.045
	angular_damp_mode = DAMP_MODE_REPLACE
	angular_damp = 1.25
	var skid := CollisionShape2D.new()
	var frame := CapsuleShape2D.new()
	frame.height = 35
	frame.radius = 5.0
	skid.shape = frame
	skid.position.y = 2.0
	skid.rotation = PI * 0.5
	add_child(skid)
	var material := PhysicsMaterial.new()
	material.friction = 0.42
	physics_material_override = material


func reset_at(spawn: Vector2) -> void:
	freeze = true
	global_transform = Transform2D(0.0, spawn)
	PhysicsServer2D.body_set_state(get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, global_transform)
	linear_velocity = Vector2.ZERO
	angular_velocity = 0.0
	previous_angle = 0.0
	contacts = 0
	tire_offsets = Vector2.ZERO
	_air_control_used = false


func axles() -> Vector2:
	return position + Vector2(0, 9).rotated(rotation)


func drive(throttle: bool, brake: bool, lean: float) -> void:
	var down := transform.y
	contacts = 0
	for i in 2:
		var x := -21.0 if i == 0 else 21.0
		var hub := Vector2(x, -5.0).rotated(rotation)
		var anchor := position + hub
		var ray := PhysicsRayQueryParameters2D.create(anchor, anchor + down * PROBE_LENGTH, TRACK_MASK)
		var hit := get_world_2d().direct_space_state.intersect_ray(ray)
		if hit.is_empty():
			tire_offsets[i] = 5.0
			continue
		var normal: Vector2 = hit["normal"]
		if normal.y > 0.0 or normal.dot(-down) < 0.2:
			tire_offsets[i] = 5.0
			continue
		var point: Vector2 = hit["position"]
		var arm := point - position
		var compression := PROBE_LENGTH - anchor.distance_to(point)
		tire_offsets[i] = clampf(6.0 - compression, -9.0, 5.0)
		var velocity := linear_velocity + Vector2(-arm.y, arm.x) * angular_velocity
		var load := maxf(0.0, compression * SPRING - velocity.dot(normal) * SHOCK)
		if load <= 0.0:
			continue
		contacts += 1
		apply_force(normal * load, hub)
		var tangent := Vector2(-normal.y, normal.x)
		var rolling_speed := velocity.dot(tangent)
		var loose: bool = course.on_gravel(point.x)
		var rolling := -rolling_speed * (1.48 if loose else 0.12)
		if brake:
			# Holding both pedals is a controlled crawl on the technical sections.
			var crawl := 270.0 if throttle else 0.0
			var correction := (crawl - rolling_speed) * 9.0
			rolling += clampf(correction, -960.0, 960.0 if i == 0 or not throttle else 0.0)
		elif throttle and i == 0:
			rolling += clampf((ENGINE_SPEED - rolling_speed) * 7.3, 0.0, 1060.0)
		var grip := load * (0.62 if loose else 1.9)
		apply_force(tangent * clampf(rolling, -grip, grip), hub + down * 10.0)
	# The rider can pitch the chassis through weight shift, not translate it in midair.
	if contacts == 0:
		# Keep natural takeoff momentum until the rider shifts their weight.
		_air_control_used = _air_control_used or not is_zero_approx(lean)
		if _air_control_used:
			# Releasing the key arrests a deliberate spin without auto-leveling.
			var target_spin := lean * AIR_SPIN
			apply_torque(clampf((target_spin - angular_velocity) * 4000.0, -57000.0, 57000.0))
	else:
		_air_control_used = false
		apply_torque(lean * 4000.0)
		apply_torque(-angular_velocity * 250.0)


func helmet_hit(from: Vector2, to: Vector2) -> bool:
	# The render pose uses this same helmet center and radius. Sweep across the tick
	# to avoid missing a thin hill crest when the rider is moving quickly.
	for s in 5:
		var p := from.lerp(to, s / 4.0)
		if p.y >= course.height_at(p.x):
			return true
		var first: int = course.segment_at(p.x - HELMET_RADIUS)
		var last: int = course.segment_at(p.x + HELMET_RADIUS)
		for i in range(first, last + 1):
			var nearest := Geometry2D.get_closest_point_to_segment(p, course.track[i], course.track[i + 1])
			if p.distance_squared_to(nearest) <= HELMET_RADIUS * HELMET_RADIUS:
				return true
	return false
