extends AudioStreamPlayer2D

# ── Pitch range ──
@export var min_pitch := 0.8   # pitch when stopped
@export var max_pitch := 2   # pitch at top speed

@onready var bot: CharacterBody2D = get_parent()


func _ready() -> void:
	play()


func _process(_delta: float) -> void:
	if bot == null:
		return

	# No gears/rpm on bots, so just track how close to top speed they're
	# currently going — same "revs up as it speeds up" feel, no reset needed
	# since there's nothing to reset between.
	var speed_ratio: float = clampf(bot.velocity.length() / bot.max_speed, 0.0, 1.0)
	pitch_scale = lerpf(min_pitch, max_pitch, speed_ratio)
