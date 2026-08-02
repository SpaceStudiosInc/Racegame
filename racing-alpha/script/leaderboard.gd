extends CanvasLayer

@export var main_menu_scene_path := "res://Scene/main_menu.tscn"

@onready var rows_container: VBoxContainer = $Overlay/PanelContainer/VBoxContainer/ScrollContainer/RowsContainer
@onready var retry_button: Button = $Overlay/PanelContainer/VBoxContainer/Buttons/RetryButton
@onready var continue_button: Button = $Overlay/PanelContainer/VBoxContainer/Buttons/ContinueButton

const PLAYER_HIGHLIGHT := Color(1.0, 0.85, 0.2)
const ROW_NORMAL := Color(1.0, 1.0, 1.0)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	retry_button.pressed.connect(_on_retry_pressed)
	continue_button.pressed.connect(_on_continue_pressed)
	retry_button.grab_focus()

func populate(results: Array, payout: int = 0) -> void:
	for child in rows_container.get_children():
		child.queue_free()

	for entry in results:
		var row := _build_row(entry)
		rows_container.add_child(row)

	_show_payout(payout)

func _show_payout(payout: int) -> void:
	var vbox: VBoxContainer = $Overlay/PanelContainer/VBoxContainer
	var existing := vbox.get_node_or_null("PayoutLabel")
	if existing:
		existing.queue_free()
	if payout <= 0:
		return
	var label := Label.new()
	label.name = "PayoutLabel"
	label.text = "+ $%d earned" % payout
	label.add_theme_font_size_override("font_size", 20)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", Color(0.4, 0.9, 0.4))
	vbox.add_child(label)
	vbox.move_child(label, vbox.get_child_count() - 2)

func _build_row(entry: Dictionary) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)

	var place_label := Label.new()
	place_label.text = _place_string(entry.place)
	place_label.custom_minimum_size = Vector2(64, 0)
	place_label.add_theme_font_size_override("font_size", 22)

	var name_label := Label.new()
	name_label.text = entry.name
	name_label.custom_minimum_size = Vector2(220, 0)
	name_label.add_theme_font_size_override("font_size", 22)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var time_label := Label.new()
	time_label.text = entry.get("display_time", _format_time(entry.time))
	time_label.add_theme_font_size_override("font_size", 22)
	time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	time_label.custom_minimum_size = Vector2(120, 0)

	var color := PLAYER_HIGHLIGHT if entry.is_player else ROW_NORMAL
	place_label.add_theme_color_override("font_color", color)
	name_label.add_theme_color_override("font_color", color)
	time_label.add_theme_color_override("font_color", color)

	row.add_child(place_label)
	row.add_child(name_label)
	row.add_child(time_label)
	return row

func _place_string(place: int) -> String:
	match place:
		1: return "1st"
		2: return "2nd"
		3: return "3rd"
		_: return "%dth" % place

func _format_time(t: float) -> String:
	var minutes := floori(t / 60.0)
	var seconds := fmod(t, 60.0)
	return "%02d:%05.2f" % [minutes, seconds]

func _on_retry_pressed() -> void:
	Transition.reload_scene()

func _on_continue_pressed() -> void:
	Transition.goto_scene(main_menu_scene_path)
