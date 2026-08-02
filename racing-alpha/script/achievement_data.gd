extends Node

# ── Autoload: register this script as a singleton named "Achievements" ──
# (Project Settings > Autoload > path: res://script/achievement_data.gd, name: Achievements)
#
# Achievements gate two kinds of cosmetic rewards in CustomizationData:
#   - reward_swatch: a color id from CustomizationData.swatch_palette
#   - reward_preset: a preset name from CustomizationData.presets
# A swatch or preset with no achievement pointing at it is free by default
# (see is_swatch_unlocked / is_preset_unlocked).

const SAVE_PATH := "user://achievements.cfg"

signal achievement_unlocked(id: String)

# id -> { name, description, reward_swatch, reward_preset }
# Leave a reward field as "" if this achievement doesn't grant that kind of reward.
var achievement_defs := {
	"identity": {
		"name": "Make It Yours",
		"description": "Set a custom racer name.",
		"reward_swatch": "",
		"reward_preset": "",
	},
	"first_win": {
		"name": "Checkered Flag",
		"description": "Win your first race.",
		"reward_swatch": "chrome_silver",
		"reward_preset": "preset 4",
	},
	"veteran_racer": {
		"name": "Veteran Racer",
		"description": "Complete 10 races.",
		"reward_swatch": "neon_pink",
		"reward_preset": "",
	},
	"five_wins": {
		"name": "Podium Regular",
		"description": "Win 5 races.",
		"reward_swatch": "gold",
		"reward_preset": "preset 5",
	},
	"seasoned_racer": {
		"name": "Seasoned Racer",
		"description": "Complete 25 races.",
		"reward_swatch": "neon_green",
		"reward_preset": "preset 6",
	},
	"speed_demon": {
		"name": "Speed Demon",
		"description": "Finish a race in 45 seconds or less.",
		"reward_swatch": "ice_blue",
		"reward_preset": "preset 7",
	},
	"big_spender": {
		"name": "Big Spender",
		"description": "Hold $5000 or more at once.",
		"reward_swatch": "royal_blue",
		"reward_preset": "preset 8",
	},
	"tuner": {
		"name": "Tuner",
		"description": "Purchase 5 upgrade tiers total.",
		"reward_swatch": "emerald",
		"reward_preset": "preset 9",
	},
	"ten_wins": {
		"name": "Dominant",
		"description": "Win 10 races.",
		"reward_swatch": "crimson",
		"reward_preset": "preset 10",
	},
	"maxed_out": {
		"name": "Maxed Out",
		"description": "Max out any single upgrade.",
		"reward_swatch": "deep_purple",
		"reward_preset": "preset 11",
	},
	"marathoner": {
		"name": "Marathoner",
		"description": "Complete 50 races.",
		"reward_swatch": "titanium",
		"reward_preset": "preset 12",
	},
	"fully_loaded": {
		"name": "Fully Loaded",
		"description": "Max out every upgrade.",
		"reward_swatch": "carbon_black",
		"reward_preset": "preset 13",
	},
}

var unlocked := {}  # id -> bool

func _ready() -> void:
	for id in achievement_defs:
		unlocked[id] = false
	load_data()

func is_unlocked(id: String) -> bool:
	return unlocked.get(id, false)

func _unlock(id: String) -> void:
	if unlocked.get(id, false):
		return
	unlocked[id] = true
	save_data()
	achievement_unlocked.emit(id)

# ── Call this after any stat that could satisfy an achievement changes ──
# (PlayerProgress and RacerData already call this for you.)
func check_all() -> void:
	if not is_unlocked("identity") and RacerData.racer_name != RacerData.DEFAULT_NAME:
		_unlock("identity")
	if not is_unlocked("first_win") and PlayerProgress.wins >= 1:
		_unlock("first_win")
	if not is_unlocked("five_wins") and PlayerProgress.wins >= 5:
		_unlock("five_wins")
	if not is_unlocked("ten_wins") and PlayerProgress.wins >= 10:
		_unlock("ten_wins")
	if not is_unlocked("veteran_racer") and PlayerProgress.races_completed >= 10:
		_unlock("veteran_racer")
	if not is_unlocked("seasoned_racer") and PlayerProgress.races_completed >= 25:
		_unlock("seasoned_racer")
	if not is_unlocked("marathoner") and PlayerProgress.races_completed >= 50:
		_unlock("marathoner")
	if not is_unlocked("speed_demon") and PlayerProgress.best_time > 0.0 and PlayerProgress.best_time <= 45.0:
		_unlock("speed_demon")
	if not is_unlocked("big_spender") and PlayerProgress.money >= 5000:
		_unlock("big_spender")
	if not is_unlocked("tuner") and PlayerProgress.total_upgrade_tiers() >= 5:
		_unlock("tuner")
	if not is_unlocked("maxed_out") and PlayerProgress.has_any_maxed_upgrade():
		_unlock("maxed_out")
	if not is_unlocked("fully_loaded") and PlayerProgress.all_upgrades_maxed():
		_unlock("fully_loaded")

# ── Reward lookups used by CustomizationData / the UI ──
func is_swatch_unlocked(swatch_id: String) -> bool:
	if swatch_id == "":
		return true
	for id in achievement_defs:
		if achievement_defs[id].reward_swatch == swatch_id:
			return is_unlocked(id)
	return true  # not tied to any achievement -> free

func is_preset_unlocked(preset_name: String) -> bool:
	for id in achievement_defs:
		if achievement_defs[id].reward_preset == preset_name:
			return is_unlocked(id)
	return true  # not tied to any achievement -> free

# Human-readable name of whichever achievement guards a given swatch/preset,
# for tooltips and lock labels. Empty string if it isn't locked by anything.
func requirement_label(reward_id: String, is_preset: bool) -> String:
	for id in achievement_defs:
		var def: Dictionary = achievement_defs[id]
		var reward: String = def.reward_preset if is_preset else def.reward_swatch
		if reward == reward_id:
			return def.name
	return ""

## Locks every achievement again (used by the Options menu's "Reset Game Data").
func reset_all() -> void:
	for id in achievement_defs:
		unlocked[id] = false
	save_data()

func save_data() -> void:
	var cfg := ConfigFile.new()
	for id in unlocked:
		cfg.set_value("achievements", id, unlocked[id])
	cfg.save(SAVE_PATH)

func load_data() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	for id in achievement_defs:
		unlocked[id] = cfg.get_value("achievements", id, false)
