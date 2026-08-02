extends Control

@onready var options_button: Button = $VBoxContainer/OptionsButton
@onready var resets_button: Button = $VBoxContainer/ResetsButton
@onready var achievements_button: Button = $VBoxContainer/AchievementsButton
@onready var back_button: Button = $BackButton

@onready var resets_popup: PopupPanel = $ResetsPopup
@onready var reset_profile_button: Button = $ResetsPopup/VBoxContainer/ResetProfileButton
@onready var reset_data_button: Button = $ResetsPopup/VBoxContainer/ResetDataButton
@onready var reset_profile_dialog: ConfirmationDialog = $ResetProfileDialog
@onready var reset_data_dialog: ConfirmationDialog = $ResetDataDialog

func _ready() -> void:
	options_button.pressed.connect(_on_options_pressed)
	resets_button.pressed.connect(_on_resets_pressed)
	achievements_button.pressed.connect(_on_achievements_pressed)
	back_button.pressed.connect(_on_back_pressed)

	reset_profile_button.pressed.connect(_on_reset_profile_button_pressed)
	reset_data_button.pressed.connect(_on_reset_data_button_pressed)
	reset_profile_dialog.confirmed.connect(_on_reset_profile_confirmed)
	reset_data_dialog.confirmed.connect(_on_reset_data_confirmed)

func _on_options_pressed() -> void:
	Transition.goto_scene("res://Scene/options_menu.tscn")

func _on_achievements_pressed() -> void:
	Transition.goto_scene("res://Scene/achievements_ui.tscn")

func _on_back_pressed() -> void:
	Transition.go_back("res://Scene/racer_profile.tscn")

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
