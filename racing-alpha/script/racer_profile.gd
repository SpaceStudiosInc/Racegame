extends Control

@onready var title_label: Label = $Title
@onready var money_label: Label = $MoneyLabel
@onready var races_label: Label = $VBoxContainer/StatsBox/RacesLabel
@onready var wins_label: Label = $VBoxContainer/StatsBox/WinsLabel
@onready var best_time_label: Label = $VBoxContainer/StatsBox/BestTimeLabel
@onready var back_button: Button = $ButtonsRow/VBoxContainer2/BackButton
@onready var save_button: Button = $ButtonsRow/VBoxContainer2/CustomizeButton
@onready var garage_button: Button = $ButtonsRow/HubButtons/GarageButton
@onready var map_select_button: Button = $ButtonsRow/HubButtons/MapSelectButton
@onready var options_button: Button = $ButtonsRow/HubButtons/OptionsButton

func _ready() -> void:
	back_button.pressed.connect(_on_back_pressed)
	save_button.pressed.connect(_on_save_pressed)
	garage_button.pressed.connect(_on_garage_pressed)
	map_select_button.pressed.connect(_on_map_select_pressed)
	options_button.pressed.connect(_on_options_pressed)
	_refresh()

func _refresh() -> void:
	title_label.text = RacerData.racer_name
	money_label.text = "$%d" % PlayerProgress.money
	races_label.text = "Races: %d" % PlayerProgress.races_completed
	wins_label.text = "Wins: %d" % PlayerProgress.wins
	if PlayerProgress.best_time > 0.0:
		var minutes := floori(PlayerProgress.best_time / 60.0)
		var seconds := fmod(PlayerProgress.best_time, 60.0)
		best_time_label.text = "Best Time: %02d:%05.2f" % [minutes, seconds]
	else:
		best_time_label.text = "Best Time: --:--"

func _on_back_pressed() -> void:
	Transition.go_back()

func _on_map_select_pressed() -> void:
	Transition.goto_scene("res://Scene/map_select.tscn")

func _on_garage_pressed() -> void:
	Transition.goto_scene("res://Scene/garage_hub.tscn")

func _on_options_pressed() -> void:
	Transition.goto_scene("res://Scene/options_menu.tscn")

# Force-persists every save-backed singleton (everything already autosaves —
# this is a "definitely written to disk" action before backing out).
func _on_save_pressed() -> void:
	RacerData.save_data()
	PlayerProgress.save_data()
	CustomizationData.save_data()
	Achievements.save_data()
	Transition.goto_scene("res://Scene/main_menu.tscn")
