extends CharacterBody2D

@export_group("Identity")
@export var racer_name := "You"

@export_group("Core Driving Feel")
@export var max_speed := 480.0
@export var rotation_speed := 4.2              # F1: sharp turn-in
@export var min_turn_speed_scale := 0.55        # F1: still turns well at high speed (aero grip), was 0.35
@export var turn_ramp_up_speed := 4.0           # F1: snappier response to steering input
@export var turn_ramp_down_speed := 6.0
@export var acceleration := 780.0
@export var friction := 500.0
@export var brake_deceleration := 950.0
@export var reverse_max_speed := 160.0
@export var reverse_acceleration := 500.0
@export var brake_fight_ratio := 0.35
@export var controls_locked := true
@export var wall_collision_speed_loss := 0.55   # hitting a wall scrubs speed; hitting another car does not

@export_group("Track Surface")
# See script/surface_sensor.gd. Tag track tiles with a TileSet custom data
# layer named "is_track" (bool); anything else (grass, gravel, sand, an
# empty cell) is treated as off-track.
#
# NOTE: if the car feels like it's constantly on ice — not just near the
# edges, but all over — the most likely cause is the TileSet's "is_track"
# custom data not actually being painted on the drivable tiles, so the game
# thinks you're off-track almost everywhere. Quick diagnostic: uncheck
# track_surface_enabled below. If the ice feeling disappears, that confirms
# it — go tag the track tiles rather than fighting this with more tuning.
@export var track_surface_enabled := true  # uncheck to skip the on/off-track check entirely (e.g. a track with no surface tagging yet)
# Single knob for "how much does leaving the track hurt". 0 = no penalty,
# 1 = the old severe defaults (half accel, 55% top speed, 65% grip loss).
# Was 3 separate multipliers that always had to be moved together — this
# derives all 3 from one number so there's one thing to tune, not three.
@export_range(0.0, 1.0) var off_track_penalty := 0.6
var off_track_accel_mult: float:
	get: return 1.0 - 0.5 * off_track_penalty
var off_track_speed_mult: float:
	get: return 1.0 - 0.55 * off_track_penalty
var off_track_grip_mult: float:
	get: return 1.0 - 0.65 * off_track_penalty

@export_group("Gears / RPM")
@export var gear_top_speeds: Array[float] = [80.0, 150.0, 213.0, 270.0, 322.0, 368.0, 408.0, 460.0]
@export var rpm_redline := 14.0
@export var auto_upshift_rpm := 13.5
@export var manual_shift := false
@export var min_shift_up_rpm := 3.0

# Mechanical advantage per gear — 1st pulls hardest but caps out early, top gear pulls
# weakest but reaches the highest speed. This is what actually punishes skipping gears.
@export var first_gear_accel_mult := 1.6
@export var top_gear_accel_mult := 0.7

# Being well under a gear's rpm band (i.e. shifted up too early for your current speed)
# lugs the engine — acceleration is further cut down near the bottom of the band.
@export var lug_rpm_threshold := 3.0
@export var lug_min_mult := 0.25

@export_group("Cornering Feel")
@export var lateral_grip := 2600.0              # F1: sticks to the line, was 1400
@export var turn_speed_loss := 110.0            # F1: high grip = less speed scrubbed off in a turn, was 220
# How much actual sideways speed (px/s) counts as "sliding" — drives the
# tire-smoke particles and slip-based tire wear. This is a direct physical
# quantity (how fast the tires are being dragged sideways this frame) so it
# naturally scales with speed on its own: the same steering input produces
# more sideways speed the faster you're going, so smoke shows up more
# readily at speed without needing a separate speed multiplier bolted on.
@export var tire_slip_speed := 90.0

@export_group("Tires / Pit")
# worn_grip_penalty is the single "how bad do worn tires hurt performance" knob.
# Speed loss is derived from it at a fixed ratio (WORN_SPEED_RATIO below) instead
# of being a separate exported stat that had to be hand-tuned in lockstep.
# tire_wear_rate is deliberately small — it's ambient wear that happens no
# matter how you drive. tire_wear_slip_rate (below) is the main driver of
# wear; it only accrues while you're actually sliding, so clean driving is
# rewarded with grip, and grip loss feels earned rather than random. (Was
# 0.02, which alone wore tires to 50% grip in ~25s of driving — grip kept
# draining away even on a car that never slipped once, which read as "the
# car is on ice" rather than "these tires are worn.")
@export var tire_wear_rate := 0.006
@export var tire_wear_slip_rate := 0.08
@export var worn_grip_penalty := 0.5
@export var pit_boost_multiplier := 1.15
@export var pit_boost_duration := 2.0
const WORN_SPEED_RATIO := 0.6   # worn_speed_penalty = worn_grip_penalty * this

@export_group("Nitro Boost")
@export var nitro_max := 100.0
@export var nitro_regen_rate := 10.0     # per second, when not boosting
@export var nitro_drain_rate := 45.0     # per second, while boosting
@export var nitro_min_to_start := 12.0   # meter must have at least this much to trigger a boost
@export var nitro_speed_bonus := 160.0   # added to top speed while boosting
@export var nitro_accel_bonus := 400.0   # added to acceleration while boosting

var nitro_amount := 100.0
var is_boosting := false

var tire_wear := 0.0
var boost_timer := 0.0
var _surface: SurfaceSensor
var _colliding_cars_last_frame: Array = []
var _colliding_walls_last_frame: Array = []

# Pristine, pre-upgrade values of every stat PlayerProgress.apply_upgrades()
# touches, captured once in _ready(). apply_upgrades() adds tier bonuses on
# top of whatever the stat currently is, so re-running it after a purchase
# without resetting back to these first would stack the old tiers' bonuses
# a second time. refresh_upgrades() below resets to this baseline before
# re-applying, making it safe to call anytime (e.g. after the Garage popup closes).
var _base_stats: Dictionary = {}

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
# One emitter per wheel. All 4 are driven together every frame by how much
# the tires are actually slipping (see _update_tire_smoke below) rather than
# being a hard on/off — a light drift gives a wisp from each wheel, a full
# powerslide gives a plume from all four.
@onready var tire_smoke: Array[CPUParticles2D] = [$TireSmoke, $TireSmoke2, $TireSmoke3, $TireSmoke4]

const ANIM_LEFT := "Left"
const ANIM_RIGHT := "Right"
const ANIM_STRAIGHT := "Straight"

var drive_state := "IDLE"
var is_slipping := false
var current_gear := 1
var rpm := 0.0
var turn_strength := 0.0

func _ready() -> void:
	add_to_group("car")
	_cache_base_stats()
	refresh_customization()
	refresh_upgrades()
	nitro_amount = nitro_max
	_surface = SurfaceSensor.new(get_tree().get_first_node_in_group("track_surface") as TileMapLayer)

## gear_top_speeds' last entry IS top gear's top speed, i.e. max_speed — they
## used to be two numbers that had to be hand-kept equal (460.0 in both
## places). Now max_speed is the single source of truth and this just copies
## it into the array, so a stat/upgrade change can't leave them mismatched.
func _sync_top_gear() -> void:
	if gear_top_speeds.size() > 0:
		gear_top_speeds[gear_top_speeds.size() - 1] = max_speed

func _cache_base_stats() -> void:
	_base_stats = {
		"max_speed": max_speed,
		"acceleration": acceleration,
		"lateral_grip": lateral_grip,
		"turn_speed_loss": turn_speed_loss,
		"brake_deceleration": brake_deceleration,
		"tire_wear_rate": tire_wear_rate,
		"tire_wear_slip_rate": tire_wear_slip_rate,
		"pit_boost_multiplier": pit_boost_multiplier,
		"pit_boost_duration": pit_boost_duration,
	}

## Re-paints this car with whatever CustomizationData.current holds right
## now. Called from _ready() — since Customize is now a separate menu screen
## reached from the main hub (not a popup over a live car), a fresh pick just
## needs to be in CustomizationData by the time this car spawns for a race.
func refresh_customization() -> void:
	CustomizationData.apply_to_material(sprite.material)

## Recomputes upgrade-tier bonuses from this car's untouched base stats, so
## it's safe to call more than once (unlike PlayerProgress.apply_upgrades()
## on its own, which just keeps adding on top of the current values). Called
## from _ready() for the same reason as refresh_customization() above.
func refresh_upgrades() -> void:
	for key in _base_stats:
		set(key, _base_stats[key])
	PlayerProgress.apply_upgrades(self)
	_sync_top_gear()

func set_track_surface_enabled(enabled: bool) -> void:
	track_surface_enabled = enabled

func toggle_shift_mode() -> void:
	manual_shift = not manual_shift

func _physics_process(delta: float) -> void:
	if controls_locked:
		is_boosting = false
		is_slipping = false
		for smoke in tire_smoke:
			smoke.emitting = false
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
		move_and_slide()
		return

	var on_track := _surface.update(global_position) if track_surface_enabled else true
	var surface_accel_mult := 1.0 if on_track else off_track_accel_mult
	var surface_speed_mult := 1.0 if on_track else off_track_speed_mult
	var surface_grip_mult := 1.0 if on_track else off_track_grip_mult

	var turn := 0.0
	if Input.is_action_pressed("ui_left"):
		turn -= 1.0
	if Input.is_action_pressed("ui_right"):
		turn += 1.0

	_update_turn_animation(turn)

	if turn != 0.0:
		turn_strength = move_toward(turn_strength, turn, turn_ramp_up_speed * delta)
	else:
		turn_strength = move_toward(turn_strength, 0.0, turn_ramp_down_speed * delta)

	if Input.is_action_just_pressed("toggle_shift_mode"):
		toggle_shift_mode()

	var up_held := Input.is_action_pressed("ui_up")
	var down_held := Input.is_action_pressed("ui_down")

	var forward_before := Vector2.UP.rotated(rotation)
	var forward_speed_before := velocity.dot(forward_before)

	if not is_zero_approx(velocity.length()):
		var turn_dir := signf(forward_speed_before) if not is_zero_approx(forward_speed_before) else 1.0
		var turn_speed_ratio := clampf(absf(forward_speed_before) / max_speed, 0.0, 1.0)
		var effective_rotation_speed := lerpf(rotation_speed, rotation_speed * min_turn_speed_scale, turn_speed_ratio)
		rotation += turn_strength * effective_rotation_speed * delta * turn_dir

	var forward := Vector2.UP.rotated(rotation)
	var right := forward.rotated(PI / 2.0)
	var forward_speed := velocity.dot(forward)
	# Raw sideways speed this frame, before grip pulls it back toward zero
	# below — this is the actual physical slip amount, used for tire smoke
	# and slip-based wear.
	var lateral_speed := velocity.dot(right)

	# ── Nitro boost ──
	var boost_requested := _is_boost_pressed() and up_held
	if is_boosting:
		if not boost_requested or nitro_amount <= 0.0:
			is_boosting = false
	elif boost_requested and nitro_amount >= nitro_min_to_start:
		is_boosting = true

	if is_boosting:
		nitro_amount = maxf(0.0, nitro_amount - nitro_drain_rate * delta)
		if nitro_amount <= 0.0:
			is_boosting = false
	else:
		nitro_amount = minf(nitro_max, nitro_amount + nitro_regen_rate * delta)

	var effective_max_speed := max_speed + (nitro_speed_bonus if is_boosting else 0.0)

	if up_held and down_held and forward_speed >= 0.0:
		drive_state = "BOTH"
	elif down_held and forward_speed > 10.0:
		drive_state = "BRAKE"
	elif down_held:
		drive_state = "REVERSE"
	elif up_held:
		drive_state = "DRIVE"
	else:
		drive_state = "IDLE"

	match drive_state:
		"DRIVE":
			forward_speed = _apply_drive_accel(forward_speed, delta, surface_accel_mult, 0.0)
			forward_speed = maxf(forward_speed, -reverse_max_speed)
		"BOTH":
			forward_speed = _apply_drive_accel(forward_speed, delta, surface_accel_mult, brake_fight_ratio)
			forward_speed = maxf(forward_speed, 0.0)
		"BRAKE":
			forward_speed = move_toward(forward_speed, 0.0, brake_deceleration * delta)
		"REVERSE":
			forward_speed = move_toward(forward_speed, -reverse_max_speed, reverse_acceleration * delta)
		"IDLE":
			forward_speed = move_toward(forward_speed, 0.0, friction * delta)

	# ── Gear / RPM ──
	if drive_state == "REVERSE":
		current_gear = 0
		rpm = remap(absf(forward_speed), 0.0, reverse_max_speed, 0.0, rpm_redline)
	else:
		if current_gear == 0:
			current_gear = 1
		var gear_min: float = 0.0 if current_gear == 1 else gear_top_speeds[current_gear - 2]
		var gear_top: float = gear_top_speeds[current_gear - 1]
		rpm = remap(clampf(forward_speed, gear_min, gear_top), gear_min, gear_top, 0.0, rpm_redline)

		if manual_shift:
			if Input.is_action_just_pressed("shift_up") and current_gear < gear_top_speeds.size() and rpm >= min_shift_up_rpm:
				current_gear += 1
			if Input.is_action_just_pressed("shift_down") and current_gear > 1:
				current_gear -= 1
		else:
			if rpm >= auto_upshift_rpm and current_gear < gear_top_speeds.size():
				current_gear += 1
			elif current_gear > 1 and forward_speed < gear_min * 0.85:
				current_gear -= 1

	var speed_ratio := clampf(absf(forward_speed) / max_speed, 0.0, 1.0)
	var turn_demand := absf(turn_strength) * speed_ratio
	is_slipping = absf(lateral_speed) > tire_slip_speed
	_update_tire_smoke(lateral_speed, speed_ratio)

	if turn_strength != 0.0:
		forward_speed = move_toward(forward_speed, 0.0, turn_speed_loss * turn_demand * delta)

	# ── Tire wear ──
	tire_wear = clampf(tire_wear + tire_wear_rate * delta + (tire_wear_slip_rate * delta if is_slipping else 0.0), 0.0, 1.0)
	if boost_timer > 0.0:
		boost_timer = maxf(0.0, boost_timer - delta)

	var effective_grip := lateral_grip * (1.0 - worn_grip_penalty * tire_wear) * surface_grip_mult
	var speed_multiplier := (1.0 - worn_grip_penalty * WORN_SPEED_RATIO * tire_wear) * (pit_boost_multiplier if boost_timer > 0.0 else 1.0) * surface_speed_mult
	var speed_cap := effective_max_speed * speed_multiplier
	if forward_speed > speed_cap:
		forward_speed = move_toward(forward_speed, speed_cap, brake_deceleration * 0.5 * delta)
	else:
		forward_speed = maxf(forward_speed, -reverse_max_speed)

	lateral_speed = move_toward(lateral_speed, 0.0, effective_grip * delta)

	velocity = forward * forward_speed + right * lateral_speed

	move_and_slide()
	_clamp_collision_velocity()

## Smoke scales with how much the tires are actually slipping, not a hard
## on/off. A light drift gives a faint wisp from each wheel, a full
## powerslide gives a dense plume from all four. slip_ratio also folds in
## speed_ratio so smoke barely shows at a crawl even if you're sliding a
## little — the same steering input naturally produces more sideways speed
## the faster you're going (see tire_slip_speed comment above), and this
## makes the smoke follow that same curve instead of popping instantly at
## the threshold.
##
## Note: CPUParticles2D has no amount_ratio (that's a GPUParticles2D-only
## property, unlike its `amount`, which is fixed at scene load and isn't
## meant to be changed per-frame) — so intensity is conveyed through opacity
## and velocity instead, which are safe to animate every frame.
func _update_tire_smoke(lateral_speed: float, speed_ratio: float) -> void:
	var slip_amount := maxf(0.0, absf(lateral_speed) - tire_slip_speed)
	var slip_ratio := clampf(slip_amount / tire_slip_speed, 0.0, 1.0) * lerpf(0.4, 1.0, speed_ratio)
	var is_emitting := slip_ratio > 0.02
	for smoke in tire_smoke:
		smoke.emitting = is_emitting
		smoke.modulate.a = lerpf(0.3, 1.0, slip_ratio)
		smoke.initial_velocity_min = 15.0 + slip_ratio * 60.0
		smoke.initial_velocity_max = 35.0 + slip_ratio * 100.0

func _clamp_collision_velocity() -> void:
	var cap := maxf(max_speed, reverse_max_speed)
	if velocity.length() > cap:
		velocity = velocity.limit_length(cap)

	var touching_cars_now: Array = []
	var touching_walls_now: Array = []
	for i in get_slide_collision_count():
		var collision := get_slide_collision(i)
		var collider := collision.get_collider()
		var normal := collision.get_normal()
		velocity -= normal * velocity.dot(normal)

		if collider and (collider.is_in_group("car") or collider.is_in_group("npc_car")):
			# Bumping another racer doesn't cost speed — only redirect out of them.
			touching_cars_now.append(collider)
		elif collider:
			# Everything else is track geometry — scrub some speed off, but only
			# on the frame contact starts (not continuously while sliding along it).
			touching_walls_now.append(collider)
			if not _colliding_walls_last_frame.has(collider):
				velocity *= wall_collision_speed_loss

	_colliding_cars_last_frame = touching_cars_now
	_colliding_walls_last_frame = touching_walls_now

func _update_turn_animation(turn: float) -> void:
	var target_anim := ANIM_STRAIGHT
	if turn < 0.0:
		target_anim = ANIM_LEFT
	elif turn > 0.0:
		target_anim = ANIM_RIGHT

	if sprite.animation != target_anim:
		sprite.play(target_anim)

## Resets gear, RPM, and nitro to a fresh starting state. Call this whenever
## a car is placed back on the grid for a new round (e.g. from StripManager),
## so it doesn't carry over the previous round's gear or an empty boost meter.
func reset_drivetrain() -> void:
	current_gear = 1
	rpm = 0.0
	is_boosting = false
	nitro_amount = nitro_max
	tire_wear = 0.0
	boost_timer = 0.0
	drive_state = "IDLE"

func enter_pit_stop() -> void:
	controls_locked = true

func exit_pit_stop() -> void:
	tire_wear = 0.0
	boost_timer = pit_boost_duration
	controls_locked = false

func get_nitro_fraction() -> float:
	return nitro_amount / nitro_max if nitro_max > 0.0 else 0.0

## DRIVE and BOTH (throttle+brake held together) used to be two copies of this
## same block, differing only in whether brake fights the throttle. One copy now.
func _apply_drive_accel(forward_speed: float, delta: float, surface_accel_mult: float, brake_fight: float) -> float:
	var gear_top: float = gear_top_speeds[current_gear - 1] + (nitro_speed_bonus if is_boosting else 0.0)
	var gear_mult := _gear_accel_multiplier(current_gear) * _lug_multiplier(current_gear, rpm)
	var effective_acceleration := (acceleration * gear_mult * surface_accel_mult) + (nitro_accel_bonus if is_boosting else 0.0)
	if forward_speed > gear_top:
		# Boost just ended and the cap dropped — bleed off smoothly instead
		# of snapping down in one frame.
		return move_toward(forward_speed, gear_top, brake_deceleration * 0.5 * delta)
	var taper := 1.0 - clampf(forward_speed / gear_top, 0.0, 1.0)
	var net_accel := effective_acceleration * taper - brake_deceleration * brake_fight
	return minf(forward_speed + net_accel * delta, gear_top)

# ── Gear feel: mechanical advantage falls off the higher you shift ──
func _gear_accel_multiplier(gear: int) -> float:
	if gear <= 1 or gear_top_speeds.size() <= 1:
		return first_gear_accel_mult
	var t := float(gear - 1) / float(gear_top_speeds.size() - 1)
	return lerpf(first_gear_accel_mult, top_gear_accel_mult, t)

# Shifted up before your speed caught up to this gear's band? Engine lugs near the bottom of it.
func _lug_multiplier(gear: int, current_rpm: float) -> float:
	if gear <= 1 or current_rpm >= lug_rpm_threshold:
		return 1.0
	return lerpf(lug_min_mult, 1.0, clampf(current_rpm / lug_rpm_threshold, 0.0, 1.0))

func _is_boost_pressed() -> bool:
	# Uses a "boost" input action if you've mapped one in Project Settings > Input Map.
	# Falls back to Left Shift so it works immediately without extra setup.
	if InputMap.has_action("boost"):
		return Input.is_action_pressed("boost")
	return Input.is_physical_key_pressed(KEY_SHIFT)
