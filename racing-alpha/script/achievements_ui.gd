extends Control

## Row layout lives entirely in achievements_ui.tscn: one achievement_row
## instance per achievement id, already placed under Panel/ScrollContainer/List
## in the editor. This script only looks each row up by id and fills in data —
## no nodes are created or freed at runtime.

@onready var list_container: VBoxContainer = $Panel/ScrollContainer/List
@onready var back_button: Button = $BackButton

func _ready() -> void:
	back_button.pressed.connect(_on_back_pressed)
	Achievements.achievement_unlocked.connect(_on_achievement_unlocked)
	_refresh_all()

func _on_achievement_unlocked(_id: String) -> void:
	_refresh_all()

func _refresh_all() -> void:
	for id in Achievements.achievement_defs:
		var row: PanelContainer = list_container.get_node(id)
		var def: Dictionary = Achievements.achievement_defs[id]
		var unlocked: bool = Achievements.is_unlocked(id)
		row.setup(def, unlocked)

func _on_back_pressed() -> void:
	Transition.go_back()
