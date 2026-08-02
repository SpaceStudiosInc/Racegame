extends Area2D

@export var speed_boost := 100.0
@export var boost_duration := 3.0

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node) -> void:
	if not (body.is_in_group("car") or body.is_in_group("npc_car")):
		return

	if not ("max_speed" in body):
		return

	body.max_speed += speed_boost

	await get_tree().create_timer(boost_duration).timeout

	if is_instance_valid(body):
		body.max_speed -= speed_boost
