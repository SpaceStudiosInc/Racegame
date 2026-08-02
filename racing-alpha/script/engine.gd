extends AudioStreamPlayer2D

# ── Pitch range (per gear) ──
@export var base_min_pitch := 0.8     # pitch floor in 1st gear
@export var base_max_pitch := 1.3     # pitch ceiling in 1st gear
@export var pitch_gear_step := 0.12   # how much floor + ceiling both rise per gear up

@onready var car: CharacterBody2D = get_parent()


func _ready() -> void:
	play()


func _process(_delta: float) -> void:
	if car == null:
		return

	# current_gear is 0 in reverse — treat that the same as 1st gear's band.
	var gear_index := maxf(car.current_gear - 1, 0)
	var gear_min_pitch := base_min_pitch + gear_index * pitch_gear_step
	var gear_max_pitch := base_max_pitch + gear_index * pitch_gear_step

	var rpm_ratio: float = clampf(car.rpm / car.rpm_redline, 0.0, 1.0)
	pitch_scale = lerpf(gear_min_pitch, gear_max_pitch, rpm_ratio)
