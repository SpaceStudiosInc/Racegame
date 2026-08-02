extends Node

# ── Autoload: register this script as a singleton named "RacerData" ──
# (Project Settings > Autoload > path: res://script/racer_data.gd, name: RacerData)

const SAVE_PATH := "user://racer_data.cfg"
const DEFAULT_NAME := "You"

var racer_name := DEFAULT_NAME

func _ready() -> void:
	load_data()

func set_racer_name(new_name: String) -> void:
	var trimmed := new_name.strip_edges()
	if trimmed.is_empty():
		return
	racer_name = trimmed
	save_data()
	Achievements.check_all()

## Resets just the racer's identity (name) back to default.
## Does not touch money, wins, upgrades, achievements, or customization.
func reset_profile() -> void:
	racer_name = DEFAULT_NAME
	save_data()

func save_data() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("racer", "name", racer_name)
	cfg.save(SAVE_PATH)

func load_data() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	racer_name = cfg.get_value("racer", "name", DEFAULT_NAME)
