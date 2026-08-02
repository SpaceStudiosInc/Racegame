extends PanelContainer

@export var locked_style: StyleBox
@export var unlocked_style: StyleBox
@export var unlocked_icon: Texture2D
@export var locked_icon: Texture2D
@onready var status_label: TextureRect = $HBoxContainer/StatusLabel
@onready var name_label: Label = $HBoxContainer/TextBox/NameLabel
@onready var description_label: Label = $HBoxContainer/TextBox/DescriptionLabel
@onready var reward_label: Label = $HBoxContainer/TextBox/RewardLabel
const UNLOCKED_NAME_COLOR := Color(0, 0, 0, 1)
const LOCKED_NAME_COLOR := Color(1, 1, 1, 1)
const UNLOCKED_DESC_COLOR := Color(0, 0, 0, 1)
const LOCKED_DESC_COLOR := Color(0.6, 0.6, 0.6, 1)
const UNLOCKED_REWARD_COLOR := Color(0, 0, 0, 1)
const LOCKED_REWARD_COLOR := Color(0.5, 0.5, 0.5, 1)
func setup(def: Dictionary, is_unlocked: bool) -> void:
	status_label.texture = unlocked_icon if is_unlocked else locked_icon
	name_label.text = def.name
	description_label.text = def.description
	add_theme_stylebox_override("panel", unlocked_style if is_unlocked else locked_style)
	name_label.add_theme_color_override("font_color", UNLOCKED_NAME_COLOR if is_unlocked else LOCKED_NAME_COLOR)
	description_label.add_theme_color_override("font_color", UNLOCKED_DESC_COLOR if is_unlocked else LOCKED_DESC_COLOR)
	var reward_bits: Array = []
	if def.reward_swatch != "":
		reward_bits.append("Color: %s" % String(def.reward_swatch).capitalize())
	if def.reward_preset != "":
		reward_bits.append("Preset: %s" % def.reward_preset)
	if reward_bits.is_empty():
		reward_label.visible = false
	else:
		reward_label.visible = true
		reward_label.text = "Reward — " + ", ".join(reward_bits)
		reward_label.add_theme_color_override("font_color", UNLOCKED_REWARD_COLOR if is_unlocked else LOCKED_REWARD_COLOR)
