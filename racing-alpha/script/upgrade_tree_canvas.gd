extends Control

var lines: Array = []  # Array of { from: Vector2, to: Vector2, unlocked: bool }

func set_lines(new_lines: Array) -> void:
	lines = new_lines
	queue_redraw()

func _draw() -> void:
	for line in lines:
		var color: Color = Color(0.35, 0.9, 0.4, 1.0) if line.unlocked else Color(0.6, 0.6, 0.6, 0.4)
		draw_line(line.from, line.to, color, 4.0, true)
