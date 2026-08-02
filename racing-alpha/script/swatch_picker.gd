extends PopupPanel

# A shared color-swatch grid. customization_ui opens this once per row click
# and listens for swatch_selected to know which color the player picked.
# Locked swatches show a lock glyph and a tooltip naming the achievement
# that unlocks them, but cannot be pressed.

signal swatch_selected(color: Color)

@onready var grid: GridContainer = $Grid

func _ready() -> void:
	about_to_popup.connect(_build_grid)

func open_picker() -> void:
	_build_grid()
	popup_centered()

func _build_grid() -> void:
	for child in grid.get_children():
		child.queue_free()

	for swatch in CustomizationData.swatch_palette:
		var unlocked: bool = CustomizationData.is_swatch_unlocked(swatch.id)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(56, 56)
		btn.focus_mode = Control.FOCUS_NONE

		var sb := StyleBoxFlat.new()
		sb.bg_color = swatch.color if unlocked else swatch.color.darkened(0.65)
		sb.set_corner_radius_all(6)
		sb.border_width_left = 3
		sb.border_width_top = 3
		sb.border_width_right = 3
		sb.border_width_bottom = 3
		sb.border_color = Color(1, 1, 1, 1) if unlocked else Color(0.35, 0.35, 0.35, 1)
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb)
		btn.add_theme_stylebox_override("pressed", sb)
		btn.add_theme_stylebox_override("disabled", sb)

		if unlocked:
			btn.tooltip_text = swatch.id.capitalize()
			btn.pressed.connect(_on_swatch_pressed.bind(swatch.color))
		else:
			btn.text = "🔒"
			btn.disabled = true
			var req := Achievements.requirement_label(swatch.id, false)
			btn.tooltip_text = ("Locked — %s" % req) if req != "" else "Locked"

		grid.add_child(btn)

func _on_swatch_pressed(color: Color) -> void:
	swatch_selected.emit(color)
	hide()
