extends Control

@onready var master_slider: HSlider = $Panel/VBoxContainer/MasterRow/MasterSlider
@onready var music_slider: HSlider = $Panel/VBoxContainer/MusicRow/MusicSlider
@onready var sfx_slider: HSlider = $Panel/VBoxContainer/SFXRow/SFXSlider
@onready var achievements_button: Button = $Panel/VBoxContainer/AchievementsButton
@onready var resets_button: Button = $Panel/VBoxContainer/ResetsButton
@onready var back_button: Button = $BackButton

@onready var resets_popup: PopupPanel = $ResetsPopup
@onready var reset_profile_button: Button = $ResetsPopup/VBoxContainer/ResetProfileButton
@onready var reset_data_button: Button = $ResetsPopup/VBoxContainer/ResetDataButton
@onready var reset_profile_dialog: ConfirmationDialog = $ResetProfileDialog
@onready var reset_data_dialog: ConfirmationDialog = $ResetDataDialog

func _ready() -> void:
	master_slider.value = AudioSettings.get_volume("Master")
	music_slider.value = AudioSettings.get_volume("Music")
	sfx_slider.value = AudioSettings.get_volume("SFX")

	master_slider.value_changed.connect(func(v: float) -> void: AudioSettings.set_volume("Master", v))
	music_slider.value_changed.connect(func(v: float) -> void: AudioSettings.set_volume("Music", v))
	sfx_slider.value_changed.connect(func(v: float) -> void: AudioSettings.set_volume("SFX", v))

	achievements_button.pressed.connect(_on_achievements_pressed)
	resets_button.pressed.connect(_on_resets_pressed)
	reset_profile_button.pressed.connect(_on_reset_profile_button_pressed)
	reset_data_button.pressed.connect(_on_reset_data_button_pressed)
	reset_profile_dialog.confirmed.connect(_on_reset_profile_confirmed)
	reset_data_dialog.confirmed.connect(_on_reset_data_confirmed)

	back_button.pressed.connect(_on_back_pressed)

func _on_achievements_pressed() -> void:
	Transition.goto_scene("res://Scene/achievements_ui.tscn")

func _on_resets_pressed() -> void:
	resets_popup.popup_centered()

func _on_reset_profile_button_pressed() -> void:
	resets_popup.hide()
	reset_profile_dialog.popup_centered()

func _on_reset_data_button_pressed() -> void:
	resets_popup.hide()
	reset_data_dialog.popup_centered()

# Just the racer's name/identity — leaves money, wins, upgrades,
# achievements, and paint job untouched.
func _on_reset_profile_confirmed() -> void:
	RacerData.reset_profile()

# Full wipe: every save file goes back to its default state.
func _on_reset_data_confirmed() -> void:
	RacerData.reset_profile()
	PlayerProgress.reset_progress()
	CustomizationData.reset_to_defaults()
	CustomizationData.reset_purchases()
	Achievements.reset_all()
	Transition.reload_scene()

func _on_back_pressed() -> void:
	Transition.go_back()
