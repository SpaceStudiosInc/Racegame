extends Node

# ── Autoload: register this script as a singleton named "AudioSettings" ──
# (Project Settings > Autoload > path: res://script/audio_settings.gd, name: AudioSettings)
#
# Applies saved volumes to your existing audio buses (Master, Music, SFX) on
# game start, and lets any menu update + persist them live.

const SAVE_PATH := "user://audio_settings.cfg"
const BUSES := ["Master", "Music", "SFX"]

var volumes := {"Master": 1.0, "Music": 1.0, "SFX": 1.0}  # linear 0.0–1.0

func _ready() -> void:
	load_data()
	for bus_name in BUSES:
		_apply(bus_name)

## linear_value is 0.0 (silent) to 1.0 (full volume) — what an HSlider gives you.
func set_volume(bus_name: String, linear_value: float) -> void:
	volumes[bus_name] = clampf(linear_value, 0.0, 1.0)
	_apply(bus_name)
	save_data()

func get_volume(bus_name: String) -> float:
	return volumes.get(bus_name, 1.0)

func _apply(bus_name: String) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return  # bus doesn't exist in the Audio Bus Layout — check spelling/case
	var linear_value: float = volumes.get(bus_name, 1.0)
	AudioServer.set_bus_mute(idx, linear_value <= 0.0001)
	if linear_value > 0.0001:
		AudioServer.set_bus_volume_db(idx, linear_to_db(linear_value))

func save_data() -> void:
	var cfg := ConfigFile.new()
	for bus_name in volumes:
		cfg.set_value("audio", bus_name, volumes[bus_name])
	cfg.save(SAVE_PATH)

func load_data() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	for bus_name in BUSES:
		volumes[bus_name] = cfg.get_value("audio", bus_name, 1.0)
