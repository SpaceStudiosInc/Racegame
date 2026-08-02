extends AnimatedSprite2D

@export var auto_cycle := true
@export var cycle_seconds := 1.5

const POSES := ["Straight", "Left", "Straight", "Right"]

var _pose_index := 0
var _cycle_timer := 0.0

func _ready() -> void:
	CustomizationData.apply_to_material(material)
	if sprite_frames and sprite_frames.has_animation("Straight"):
		play("Straight")

func _process(delta: float) -> void:
	if not auto_cycle:
		return
	_cycle_timer += delta
	if _cycle_timer >= cycle_seconds:
		_cycle_timer = 0.0
		_pose_index = (_pose_index + 1) % POSES.size()
		var pose: String = POSES[_pose_index]
		if sprite_frames and sprite_frames.has_animation(pose):
			play(pose)

## Call this if you change colors while this node is already on screen
## (e.g. coming back from the customize screen without reloading).
func refresh_colors() -> void:
	CustomizationData.apply_to_material(material)
