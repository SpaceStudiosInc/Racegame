extends Control

@onready var preview_sprite: Sprite2D = $CarPreview
@onready var reset_button: Button = $VBOX/HBoxContainer/ResetButton
@onready var shop_button: Button = $VBOX/HBoxContainer/ShopButton
@onready var exit_button: Button = $VBOX/HBoxContainer/ExitButton

@onready var name_input: LineEdit = $VBOX/VBoxContainer/NameRow/NameInput
@onready var prev_preset_button: Button = $VBOX/VBoxContainer/PresetRow/PrevPresetButton
@onready var next_preset_button: Button = $VBOX/VBoxContainer/PresetRow/NextPresetButton
@onready var preset_label: Label = $VBOX/VBoxContainer/PresetRow/PresetLabel
@onready var preset_lock_label: Label = $VBOX/VBoxContainer/PresetLockLabel

@onready var prev_part_button: Button = $VBOX/PartRow/PrevPartButton
@onready var next_part_button: Button = $VBOX/PartRow/NextPartButton
@onready var part_name_label: Label = $VBOX/PartRow/PartNameLabel
@onready var part_swatch_button: Button = $VBOX/PartSwatchButton

const CUSTOM_PRESET := "Custom"
const SWATCH_PICKER_SCENE := preload("res://Scene/swatch_picker.tscn")

# One car part per entry. Same 10 parts as before, just navigated one at a
# time instead of all shown at once — cycle with Prev/Next, click the swatch
# below to recolor whichever part is currently selected.
const PART_KEYS := [
	"treads_color",
	"hull_highlight_color",
	"hull_color",
	"stripe_highlight_color",
	"stripe_color",
	"detail_green_color",
	"accent_color",
	"cockpit_color",
	"wheel_color",
	"detail_purple_color",
]
const PART_LABELS := {
	"treads_color": "Rear Wing",
	"hull_highlight_color": "Engine Intake",
	"hull_color": "Right Hull",
	"stripe_highlight_color": "Right Diffuser",
	"stripe_color": "Left Hull",
	"detail_green_color": "Left Diffuser",
	"accent_color": "Front Nose",
	"cockpit_color": "Cockpit",
	"wheel_color": "Wheels",
	"detail_purple_color": "Front Wing",
}

var part_index := 0
var preset_names: Array = []
var preset_index := 0
var swatch_picker: PopupPanel
var car_shop: PopupPanel

func _ready() -> void:
	swatch_picker = SWATCH_PICKER_SCENE.instantiate()
	add_child(swatch_picker)
	swatch_picker.swatch_selected.connect(_on_swatch_selected)

	

	CustomizationData.apply_to_material(preview_sprite.material)

	prev_part_button.pressed.connect(_on_prev_part_pressed)
	next_part_button.pressed.connect(_on_next_part_pressed)
	part_swatch_button.pressed.connect(_on_part_swatch_pressed)
	_update_part_display()

	reset_button.pressed.connect(_on_reset_pressed)
	exit_button.pressed.connect(_on_exit_pressed)

	name_input.text = RacerData.racer_name
	name_input.text_submitted.connect(_on_name_submitted)
	name_input.focus_exited.connect(_on_name_focus_exited)

	# Custom sits alongside the real presets in the same selector, at the front.
	# Buyable presets (1-3) are left out entirely until purchased at the car
	# shop — no "Locked" entry cluttering the cycle for those. Achievement-
	# gated presets still show up locked, as a goal to work toward.
	_rebuild_preset_names()
	preset_index = 0  # current colors haven't been set from a preset yet, so start on Custom
	prev_preset_button.pressed.connect(_on_prev_preset_pressed)
	next_preset_button.pressed.connect(_on_next_preset_pressed)
	_update_preset_label()

func _rebuild_preset_names() -> void:
	preset_names = [CUSTOM_PRESET] + CustomizationData.presets.keys().filter(
		func(preset_name): return not CustomizationData.is_preset_buyable(preset_name) or CustomizationData.is_preset_purchased(preset_name)
	)

func _on_name_submitted(new_text: String) -> void:
	RacerData.set_racer_name(new_text)
	name_input.text = RacerData.racer_name
	_update_preset_label()  # the "identity" achievement may have just unlocked a preset

func _on_name_focus_exited() -> void:
	RacerData.set_racer_name(name_input.text)
	name_input.text = RacerData.racer_name
	_update_preset_label()

# ── Part navigation ──
func _on_prev_part_pressed() -> void:
	part_index = (part_index - 1 + PART_KEYS.size()) % PART_KEYS.size()
	_update_part_display()

func _on_next_part_pressed() -> void:
	part_index = (part_index + 1) % PART_KEYS.size()
	_update_part_display()

func _current_part_key() -> String:
	return PART_KEYS[part_index]

func _update_part_display() -> void:
	var key := _current_part_key()
	part_name_label.text = PART_LABELS[key]
	_refresh_part_swatch()

func _refresh_part_swatch() -> void:
	var color: Color = CustomizationData.current[_current_part_key()]
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.border_width_left = 3
	sb.border_width_top = 3
	sb.border_width_right = 3
	sb.border_width_bottom = 3
	sb.border_color = Color(0, 0, 0, 1)
	part_swatch_button.add_theme_stylebox_override("normal", sb)
	part_swatch_button.add_theme_stylebox_override("hover", sb)
	part_swatch_button.add_theme_stylebox_override("pressed", sb)

# ── Swatch picking ──
func _on_part_swatch_pressed() -> void:
	swatch_picker.open_picker()

func _on_swatch_selected(color: Color) -> void:
	CustomizationData.set_color(_current_part_key(), color)
	CustomizationData.apply_to_material(preview_sprite.material)
	CustomizationData.save_data()
	_refresh_part_swatch()
	_select_custom()

func _on_reset_pressed() -> void:
	CustomizationData.reset_to_defaults()
	CustomizationData.apply_to_material(preview_sprite.material)
	_refresh_part_swatch()
	_select_custom()

# ── Car shop (buy preset 1-3 paint jobs) ──
func _on_shop_pressed() -> void:
	car_shop.open_shop()

func _on_preset_purchased(_preset_name: String) -> void:
	# A newly bought car needs to show up in the preset cycle now.
	_rebuild_preset_names()
	_update_preset_label()

func _on_prev_preset_pressed() -> void:
	if preset_names.is_empty():
		return
	preset_index = (preset_index - 1 + preset_names.size()) % preset_names.size()
	_apply_current_preset()

func _on_next_preset_pressed() -> void:
	if preset_names.is_empty():
		return
	preset_index = (preset_index + 1) % preset_names.size()
	_apply_current_preset()

# Editing colors directly overrides whatever preset was active — jump the
# selector to the Custom entry without touching the colors themselves.
func _select_custom() -> void:
	preset_index = preset_names.find(CUSTOM_PRESET)
	_update_preset_label()

func _apply_current_preset() -> void:
	var preset_name: String = preset_names[preset_index]
	if preset_name == CUSTOM_PRESET:
		_update_preset_label()
		return
	if not CustomizationData.is_preset_unlocked(preset_name):
		_update_preset_label()  # shows the lock requirement, doesn't apply colors
		return
	CustomizationData.apply_preset(preset_name)
	CustomizationData.apply_to_material(preview_sprite.material)
	_refresh_part_swatch()
	_update_preset_label()

func _update_preset_label() -> void:
	if preset_names.is_empty():
		return
	var preset_name: String = preset_names[preset_index]
	preset_label.text = preset_name
	if preset_name == CUSTOM_PRESET or CustomizationData.is_preset_unlocked(preset_name):
		preset_lock_label.text = ""
	else:
		var req := Achievements.requirement_label(preset_name, true)
		preset_lock_label.text = ("Locked — %s" % req) if req != "" else "Locked"

func _on_exit_pressed() -> void:
	Transition.goto_scene("res://Scene/main_menu.tscn")
