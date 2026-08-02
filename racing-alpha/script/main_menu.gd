extends Control

## Front-door screen with just three choices: Start (goes to the Race
## Profile hub, which is where Map Select / Garage / Customize / Options
## actually live), Options, and Exit. Race Profile's Back button returns
## straight back to this one.

func _ready() -> void:
	# Catches anything that was already true in an existing save (e.g. a
	# player who already had 10 wins before achievements existed).
	Achievements.check_all()

func _on_race_profile_pressed() -> void:
	Transition.goto_scene("res://Scene/racer_profile.tscn")

func _on_options_pressed() -> void:
	Transition.goto_scene("res://Scene/options_menu.tscn")

func _on_exit_pressed() -> void:
	get_tree().quit()
