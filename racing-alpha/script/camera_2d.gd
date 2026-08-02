extends Camera2D

# ── Target ──
@export var target: CharacterBody2D

# ── Look-ahead ──
# Separate budgets per axis so a wide horizontal look-ahead doesn't push the
# car off-screen when it's heading (or turns to face) vertically.
@export var look_ahead_distance_x := 290.0
@export var look_ahead_distance_y := 160.0
@export var look_ahead_speed_scale := 0.6
@export var look_ahead_smoothing := 2.5

# ── Position follow ──
@export var position_smoothing := 5.0

var current_look_ahead := Vector2.ZERO

func _ready() -> void:
	top_level = true
	if target:
		global_position = target.global_position

func _physics_process(delta: float) -> void:
	if target == null:
		return

	var forward: Vector2 = Vector2.UP.rotated(target.rotation)
	var speed_ratio: float = clampf(target.velocity.length() / target.max_speed, 0.0, 1.0)
	var speed_mult: float = 1.0 + speed_ratio * look_ahead_speed_scale

	# Apply each axis of the forward direction against its own distance budget,
	# instead of scaling the whole vector by a single look_ahead_distance.
	var desired_look_ahead := Vector2(
		forward.x * look_ahead_distance_x,
		forward.y * look_ahead_distance_y
	) * speed_mult

	current_look_ahead = current_look_ahead.lerp(desired_look_ahead, look_ahead_smoothing * delta)
	var desired_position: Vector2 = target.global_position + current_look_ahead
	global_position = global_position.lerp(desired_position, position_smoothing * delta)
