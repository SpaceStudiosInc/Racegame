extends CharacterBody2D

var racer_name := "Bot"

@export_group("Appearance")
@export_enum("preset_1", "preset_2", "preset_3", "preset_4", "preset_5", "preset_6", "preset_7", "preset_8", "preset_9", "preset_10", "preset_11", "preset_12", "preset_13") var color_preset := "preset_1"
@export var randomize_preset := false

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

@export_group("Movement")
@export var max_speed := 440.0
@export var acceleration := 630.0
@export var brake_deceleration := 700.0
@export var rotation_speed := 3.0
@export var lookahead_distance := 120.0
@export var corner_min_speed_fraction := 0.35

@export_group("Wall Look-ahead")
const WALL_COLLISION_MASK := 1
@export var whisker_angle := 0.6
@export var whisker_distance := 130.0
@export var wall_avoid_strength := 1.2

@export_group("Collision")
@export var wall_collision_speed_loss := 0.55
var _colliding_cars_last_frame: Array = []
var _colliding_walls_last_frame: Array = []

@export_group("Track")
@export var race_line: Path2D

@export_group("Surface")
# See script/surface_sensor.gd. Same tile-tagging rules as the player car.
@export var off_track_accel_mult := 0.5
@export var off_track_speed_mult := 0.45

var _surface: SurfaceSensor

@export_group("Debug")
@export var debug_show_target := false:
	set(value):
		debug_show_target = value
		queue_redraw()
var _debug_target: Vector2

var current_path: Path2D
var controls_locked := true

const WAYPOINT_ADVANCE_WINDOW := 30
var _waypoints: PackedVector2Array = []
var _cumulative_dist: PackedFloat32Array = []
var _wp_index := 0
var _loop_length := 0.0

const STUCK_SPEED_THRESHOLD := 40.0
const STUCK_TIME_TO_TRIGGER := 1.0
const RECOVERY_DURATION := 0.6
const MAX_RECOVERY_TURN := PI / 3.0
const RECOVERY_COOLDOWN := 0.75
var _stuck_timer := 0.0
var _recovery_timer := 0.0
var _recovery_turn_dir := 1.0
var _recovery_rotation_applied := 0.0
var _recovery_cooldown_timer := 0.0

func _ready() -> void:
	add_to_group("npc_car")
	switch_path(race_line)
	_surface = SurfaceSensor.new(get_tree().get_first_node_in_group("track_surface") as TileMapLayer)

	if randomize_preset:
		var keys := CustomizationData.presets.keys()
		color_preset = keys[randi() % keys.size()]
	_apply_preset_colors()

func _apply_preset_colors() -> void:
	if sprite.material == null:
		return
	var mat: ShaderMaterial = sprite.material.duplicate()
	sprite.material = mat
	var colors: Dictionary = CustomizationData.presets.get(color_preset, CustomizationData.defaults)
	for key in colors:
		mat.set_shader_parameter(key, colors[key])

func switch_path(new_path: Path2D) -> void:
	if new_path == current_path:
		return
	current_path = new_path

	if current_path == null:
		_waypoints = PackedVector2Array()
		_cumulative_dist = PackedFloat32Array()
		_wp_index = 0
		_loop_length = 0.0
		return

	_waypoints = current_path.curve.get_baked_points()
	_cumulative_dist = _build_cumulative_distances(_waypoints)
	if _waypoints.size() > 1:
		var last := _waypoints.size() - 1
		_loop_length = _cumulative_dist[last] + _waypoints[last].distance_to(_waypoints[0])
	else:
		_loop_length = 0.0
	# Always start at the beginning of the line, not a nearest-point guess.
	# Near a start/finish loop, the last few points of the curve sit right
	# next to the first few in space — a bot staged a row back on the grid
	# can be spatially closer to the END of the lap than the start, which
	# sends it to the wrong end entirely. The curve's first point should be
	# authored at the actual grid start for this to line up.
	_wp_index = 0

func _build_cumulative_distances(points: PackedVector2Array) -> PackedFloat32Array:
	var dists := PackedFloat32Array()
	dists.resize(points.size())
	if points.size() > 0:
		dists[0] = 0.0
	var total := 0.0
	for i in range(1, points.size()):
		total += points[i - 1].distance_to(points[i])
		dists[i] = total
	return dists

func get_progress_fraction() -> float:
	if _waypoints.is_empty() or _loop_length <= 0.0:
		return 0.0
	return clampf(_cumulative_dist[_wp_index] / _loop_length, 0.0, 1.0)

func _advance_waypoint(local_pos: Vector2) -> void:
	var count := _waypoints.size()
	if count < 2:
		return
	var best_i := _wp_index
	var best_d := (_waypoints[_wp_index] as Vector2).distance_squared_to(local_pos)
	for step in range(1, WAYPOINT_ADVANCE_WINDOW + 1):
		var i := (_wp_index + step) % count
		var d := _waypoints[i].distance_squared_to(local_pos)
		if d < best_d:
			best_d = d
			best_i = i
	_wp_index = best_i

func _lookahead_point() -> Vector2:
	var count := _waypoints.size()
	if count < 2:
		return _waypoints[_wp_index] if count == 1 else global_position
	var last := count - 1
	var target_dist := _cumulative_dist[_wp_index] + lookahead_distance

	if target_dist <= _cumulative_dist[last]:
		var i := _wp_index
		while i < last and _cumulative_dist[i] < target_dist:
			i += 1
		return _waypoints[i]

	var overflow := target_dist - _loop_length
	var i := 0
	while i < last and _cumulative_dist[i] < overflow:
		i += 1
	return _waypoints[i]

func _physics_process(delta: float) -> void:
	if controls_locked:
		velocity = velocity.move_toward(Vector2.ZERO, brake_deceleration * delta)
		move_and_slide()
		return

	if _recovery_timer > 0.0:
		_drive_recovery(delta)
		return

	if current_path == null or _waypoints.is_empty():
		return

	var local_pos: Vector2 = current_path.to_local(global_position)
	_advance_waypoint(local_pos)

	var target_local: Vector2 = _lookahead_point()
	var target_global: Vector2 = current_path.to_global(target_local)

	if debug_show_target:
		_debug_target = target_global
		queue_redraw()

	var forward := Vector2.UP.rotated(rotation)
	var to_target := (target_global - global_position).normalized()
	var angle_diff := forward.angle_to(to_target) + _wall_avoid_offset(forward)

	rotation += clampf(angle_diff, -rotation_speed * delta, rotation_speed * delta)
	_update_turn_animation(angle_diff)

	forward = Vector2.UP.rotated(rotation)
	var forward_speed := velocity.dot(forward)

	var on_track := _surface.update(global_position)
	var surface_accel_mult := 1.0 if on_track else off_track_accel_mult
	var surface_speed_mult := 1.0 if on_track else off_track_speed_mult

	var turn_severity := clampf(absf(angle_diff) / (PI * 0.5), 0.0, 1.0)
	var target_speed := lerpf(max_speed, max_speed * corner_min_speed_fraction, turn_severity) * surface_speed_mult

	if forward_speed < target_speed:
		forward_speed = move_toward(forward_speed, target_speed, acceleration * surface_accel_mult * delta)
	else:
		forward_speed = move_toward(forward_speed, target_speed, brake_deceleration * delta)

	velocity = forward * forward_speed
	move_and_slide()
	_clamp_collision_velocity()
	_update_stuck_timer(delta, target_speed)

func _update_stuck_timer(delta: float, target_speed: float) -> void:
	if _recovery_cooldown_timer > 0.0:
		_recovery_cooldown_timer -= delta
		_stuck_timer = 0.0
		return
	if target_speed > 20.0 and velocity.length() < STUCK_SPEED_THRESHOLD:
		_stuck_timer += delta
		if _stuck_timer >= STUCK_TIME_TO_TRIGGER:
			_start_recovery()
	else:
		_stuck_timer = 0.0

func _start_recovery() -> void:
	_stuck_timer = 0.0
	_recovery_timer = RECOVERY_DURATION
	_recovery_rotation_applied = 0.0
	var collision := get_last_slide_collision()
	if collision:
		_recovery_turn_dir = signf(collision.get_normal().cross(Vector2.UP.rotated(rotation)))
		if _recovery_turn_dir == 0.0:
			_recovery_turn_dir = 1.0
	else:
		_recovery_turn_dir = 1.0 if randf() < 0.5 else -1.0

func _drive_recovery(delta: float) -> void:
	_recovery_timer -= delta

	var turn_step := _recovery_turn_dir * rotation_speed * delta
	if _recovery_rotation_applied + absf(turn_step) > MAX_RECOVERY_TURN:
		turn_step = (MAX_RECOVERY_TURN - _recovery_rotation_applied) * signf(_recovery_turn_dir)
	rotation += turn_step
	_recovery_rotation_applied += absf(turn_step)

	_update_turn_animation(_recovery_turn_dir)
	var forward := Vector2.UP.rotated(rotation)
	velocity = -forward * (max_speed * 0.5)
	move_and_slide()

	if _recovery_timer <= 0.0:
		_recovery_cooldown_timer = RECOVERY_COOLDOWN

func _wall_avoid_offset(forward: Vector2) -> float:
	var space_state := get_world_2d().direct_space_state
	var left_dist := _whisker_hit_distance(space_state, forward.rotated(-whisker_angle))
	var right_dist := _whisker_hit_distance(space_state, forward.rotated(whisker_angle))
	var left_closeness := 1.0 - clampf(left_dist / whisker_distance, 0.0, 1.0)
	var right_closeness := 1.0 - clampf(right_dist / whisker_distance, 0.0, 1.0)
	return (left_closeness - right_closeness) * wall_avoid_strength

func _whisker_hit_distance(space_state: PhysicsDirectSpaceState2D, direction: Vector2) -> float:
	var query := PhysicsRayQueryParameters2D.create(
		global_position, global_position + direction * whisker_distance
	)
	query.collision_mask = WALL_COLLISION_MASK
	query.exclude = [self]
	var result := space_state.intersect_ray(query)
	if result.is_empty():
		return whisker_distance
	return global_position.distance_to(result.position)

func _clamp_collision_velocity() -> void:
	if velocity.length() > max_speed:
		velocity = velocity.limit_length(max_speed)

	var touching_cars_now: Array = []
	var touching_walls_now: Array = []
	for i in get_slide_collision_count():
		var collision := get_slide_collision(i)
		var collider := collision.get_collider()
		var normal := collision.get_normal()
		velocity -= normal * velocity.dot(normal)

		if collider and (collider.is_in_group("car") or collider.is_in_group("npc_car")):
			touching_cars_now.append(collider)
		elif collider:
			touching_walls_now.append(collider)
			if not _colliding_walls_last_frame.has(collider):
				velocity *= wall_collision_speed_loss

	_colliding_cars_last_frame = touching_cars_now
	_colliding_walls_last_frame = touching_walls_now

func _update_turn_animation(angle_diff: float) -> void:
	var target_anim := "Straight"
	if angle_diff < -0.05:
		target_anim = "Left"
	elif angle_diff > 0.05:
		target_anim = "Right"
	if sprite.animation != target_anim:
		sprite.play(target_anim)

func _draw() -> void:
	if not debug_show_target:
		return
	var local_target := to_local(_debug_target)
	draw_line(Vector2.ZERO, local_target, Color.YELLOW, 2.0)
	draw_circle(local_target, 5.0, Color.YELLOW)
