@tool
extends Control

@onready var map_list: VBoxContainer = $VBoxContainer/MapScroll/MapList
@onready var preview_image: TextureRect = $Preview/Image
@onready var preview_label: Label = $Preview/Label
@onready var play_button: Button = $Play
@onready var back_button: Button = $Back

var map_buttons: Array[MapButton] = []
var current_button: MapButton = null

func _ready() -> void:
	map_buttons.clear()
	current_button = null
	for child in map_list.get_children():
		if child is MapButton:
			map_buttons.append(child)
			if child.button_pressed:
				current_button = child
			if not child.toggled.is_connected(_on_map_toggled):
				child.toggled.connect(_on_map_toggled.bind(child))

	if not Engine.is_editor_hint():
		back_button.pressed.connect(_on_back_pressed)
		play_button.pressed.connect(_on_play_pressed)

	_refresh_preview()

# ── Fires in-game AND in the editor (button_pressed is a real property, toggling
#    it — by click or Inspector — emits this signal either way) ──
func _on_map_toggled(pressed: bool, button: MapButton) -> void:
	if pressed:
		current_button = button
	_refresh_preview()

func _refresh_preview() -> void:
	var texture: Texture2D = current_button.preview if current_button else null
	preview_image.texture = texture
	preview_label.visible = texture == null
	play_button.disabled = current_button == null

func _on_play_pressed() -> void:
	if current_button and current_button.map_scene:
		Transition.goto_packed(current_button.map_scene)

func _on_back_pressed() -> void:
	Transition.go_back("res://Scene/racer_profile.tscn")
