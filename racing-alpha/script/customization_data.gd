extends Node

const SAVE_PATH := "user://customization.cfg"

var defaults := {
	"hull_color": Color(0.012, 0.663, 0.957),
	"hull_highlight_color": Color(1.0, 1.0, 1.0),
	"stripe_color": Color(1.0, 0.596, 0.0),
	"stripe_highlight_color": Color(1.0, 0.922, 0.231),
	"treads_color": Color(0.475, 0.333, 0.282),
	"accent_color": Color(0.957, 0.263, 0.212),
	"cockpit_color": Color(0.988, 0.733, 0.682),
	"detail_purple_color": Color(0.612, 0.153, 0.690),
	"detail_green_color": Color(0.545, 0.765, 0.290),
	"wheel_color": Color(0.196, 0.804, 0.196),
}

# ── Presets you have to buy (money, not achievements) ──
# preset 1/2/3 are gated by purchase instead of an achievement. Cost scales
# up with the preset index. Everything from preset 4 on is still gated by
# Achievements (see achievement_data.gd).
var preset_costs := {
	"preset 1": 150,
	"preset 2": 300,
	"preset 3": 450,
}
var purchased_presets := {}  # preset name -> bool, only used for preset_costs entries

# ── Presets based on 2026 F1 liveries ──
var presets := {
	"preset 1": {
		"hull_color": Color(0.02, 0.16, 0.46),
		"hull_highlight_color": Color(0.05, 0.05, 0.05),
		"stripe_color": Color(0.02, 0.16, 0.46),
		"stripe_highlight_color": Color(1.0, 0.8, 0.0),
		"treads_color": Color(0.05, 0.05, 0.05),
		"accent_color": Color(0.85, 0.1, 0.15),
		"cockpit_color": Color(0.05, 0.05, 0.05),
		"detail_purple_color": Color(0.02, 0.16, 0.46),
		"detail_green_color": Color(1.0, 0.8, 0.0),
		"wheel_color": Color(1.0, 0.0, 0.0, 1.0),
	},
	"preset 2": {
		"hull_color": Color(0.05, 0.05, 0.05),
		"hull_highlight_color": Color(0.75, 0.75, 0.78),
		"stripe_color": Color(0.05, 0.05, 0.05),
		"stripe_highlight_color": Color(0.75, 0.75, 0.78),
		"treads_color": Color(0.05, 0.05, 0.05),
		"accent_color": Color(0.0, 0.668, 0.565, 1.0),
		"cockpit_color": Color(0.05, 0.05, 0.05),
		"detail_purple_color": Color(0.05, 0.05, 0.05),
		"detail_green_color": Color(0.0, 0.65, 0.55),
		"wheel_color": Color(0.0, 0.668, 0.565, 1.0),
	},
	"preset 3": {
		"hull_color": Color(0.8, 0.8, 0.82),
		"hull_highlight_color": Color(0.05, 0.05, 0.05),
		"stripe_color": Color(0.05, 0.05, 0.05),
		"stripe_highlight_color": Color(0.0, 0.65, 0.55),
		"treads_color": Color(0.05, 0.05, 0.05),
		"accent_color": Color(0.85, 0.1, 0.15),
		"cockpit_color": Color(0.05, 0.05, 0.05),
		"detail_purple_color": Color(0.8, 0.8, 0.82),
		"detail_green_color": Color(0.0, 0.65, 0.55),
		"wheel_color": Color(0.978, 0.981, 0.979, 1.0),
	},
	"preset 4": {
		"hull_color": Color(0.78, 0.05, 0.05),
		"hull_highlight_color": Color(0.05, 0.05, 0.05),
		"stripe_color": Color(0.78, 0.05, 0.05),
		"stripe_highlight_color": Color(1.0, 0.82, 0.0),
		"treads_color": Color(0.05, 0.05, 0.05),
		"accent_color": Color(0.95, 0.95, 0.95),
		"cockpit_color": Color(0.05, 0.05, 0.05),
		"detail_purple_color": Color(0.78, 0.05, 0.05),
		"detail_green_color": Color(1.0, 0.82, 0.0),
		"wheel_color": Color(0.9, 0.9, 0.9, 1.0),
	},
	"preset 5": {
		"hull_color": Color(1.0, 0.435, 0.0),
		"hull_highlight_color": Color(0.05, 0.1, 0.2),
		"stripe_color": Color(1.0, 0.435, 0.0),
		"stripe_highlight_color": Color(0.05, 0.1, 0.2),
		"treads_color": Color(0.05, 0.05, 0.05),
		"accent_color": Color(0.05, 0.1, 0.2),
		"cockpit_color": Color(0.05, 0.05, 0.05),
		"detail_purple_color": Color(1.0, 0.435, 0.0),
		"detail_green_color": Color(0.05, 0.1, 0.2),
		"wheel_color": Color(1.0, 0.6, 0.0, 1.0),
	},
	"preset 6": {
		"hull_color": Color(0.0, 0.24, 0.2),
		"hull_highlight_color": Color(0.05, 0.05, 0.05),
		"stripe_color": Color(0.0, 0.24, 0.2),
		"stripe_highlight_color": Color(0.55, 0.9, 0.2),
		"treads_color": Color(0.05, 0.05, 0.05),
		"accent_color": Color(0.9, 0.1, 0.35),
		"cockpit_color": Color(0.05, 0.05, 0.05),
		"detail_purple_color": Color(0.0, 0.24, 0.2),
		"detail_green_color": Color(0.55, 0.9, 0.2),
		"wheel_color": Color(0.55, 0.9, 0.2, 1.0),
	},
	"preset 7": {
		"hull_color": Color(0.0, 0.1, 0.45),
		"hull_highlight_color": Color(0.95, 0.95, 0.95),
		"stripe_color": Color(0.0, 0.1, 0.45),
		"stripe_highlight_color": Color(1.0, 0.35, 0.6),
		"treads_color": Color(0.05, 0.05, 0.05),
		"accent_color": Color(1.0, 0.35, 0.6),
		"cockpit_color": Color(0.05, 0.05, 0.05),
		"detail_purple_color": Color(0.0, 0.1, 0.45),
		"detail_green_color": Color(1.0, 0.35, 0.6),
		"wheel_color": Color(0.95, 0.95, 0.95, 1.0),
	},
	"preset 8": {
		"hull_color": Color(0.0, 0.28, 0.62),
		"hull_highlight_color": Color(0.95, 0.95, 0.95),
		"stripe_color": Color(0.95, 0.95, 0.95),
		"stripe_highlight_color": Color(0.0, 0.28, 0.62),
		"treads_color": Color(0.05, 0.05, 0.05),
		"accent_color": Color(0.4, 0.75, 1.0),
		"cockpit_color": Color(0.05, 0.05, 0.05),
		"detail_purple_color": Color(0.0, 0.28, 0.62),
		"detail_green_color": Color(0.4, 0.75, 1.0),
		"wheel_color": Color(0.95, 0.95, 0.95, 1.0),
	},
	"preset 9": {
		"hull_color": Color(0.02, 0.35, 0.18),
		"hull_highlight_color": Color(0.05, 0.05, 0.05),
		"stripe_color": Color(0.05, 0.05, 0.05),
		"stripe_highlight_color": Color(0.85, 0.65, 0.15),
		"treads_color": Color(0.05, 0.05, 0.05),
		"accent_color": Color(0.85, 0.65, 0.15),
		"cockpit_color": Color(0.05, 0.05, 0.05),
		"detail_purple_color": Color(0.02, 0.35, 0.18),
		"detail_green_color": Color(0.85, 0.65, 0.15),
		"wheel_color": Color(0.9, 0.9, 0.9, 1.0),
	},
	"preset 10": {
		"hull_color": Color(0.92, 0.92, 0.92),
		"hull_highlight_color": Color(0.05, 0.05, 0.05),
		"stripe_color": Color(0.05, 0.05, 0.05),
		"stripe_highlight_color": Color(0.8, 0.05, 0.1),
		"treads_color": Color(0.05, 0.05, 0.05),
		"accent_color": Color(0.8, 0.05, 0.1),
		"cockpit_color": Color(0.05, 0.05, 0.05),
		"detail_purple_color": Color(0.92, 0.92, 0.92),
		"detail_green_color": Color(0.8, 0.05, 0.1),
		"wheel_color": Color(0.9, 0.9, 0.9, 1.0),
	},
	"preset 11": {
		"hull_color": Color(0.03, 0.08, 0.28),
		"hull_highlight_color": Color(0.95, 0.95, 0.95),
		"stripe_color": Color(0.03, 0.08, 0.28),
		"stripe_highlight_color": Color(0.95, 0.95, 0.95),
		"treads_color": Color(0.05, 0.05, 0.05),
		"accent_color": Color(0.8, 0.05, 0.1),
		"cockpit_color": Color(0.05, 0.05, 0.05),
		"detail_purple_color": Color(0.03, 0.08, 0.28),
		"detail_green_color": Color(0.8, 0.05, 0.1),
		"wheel_color": Color(0.95, 0.95, 0.95, 1.0),
	},
	"preset 12": {
		"hull_color": Color(0.06, 0.06, 0.07),
		"hull_highlight_color": Color(0.75, 0.75, 0.78),
		"stripe_color": Color(0.06, 0.06, 0.07),
		"stripe_highlight_color": Color(0.8, 0.05, 0.1),
		"treads_color": Color(0.05, 0.05, 0.05),
		"accent_color": Color(0.8, 0.05, 0.1),
		"cockpit_color": Color(0.05, 0.05, 0.05),
		"detail_purple_color": Color(0.06, 0.06, 0.07),
		"detail_green_color": Color(0.75, 0.75, 0.78),
		"wheel_color": Color(0.9, 0.9, 0.9, 1.0),
	},
	"preset 13": {
		"hull_color": Color(0.08, 0.08, 0.08),
		"hull_highlight_color": Color(0.85, 0.68, 0.2),
		"stripe_color": Color(0.08, 0.08, 0.08),
		"stripe_highlight_color": Color(0.85, 0.68, 0.2),
		"treads_color": Color(0.05, 0.05, 0.05),
		"accent_color": Color(0.7, 0.1, 0.15),
		"cockpit_color": Color(0.05, 0.05, 0.05),
		"detail_purple_color": Color(0.08, 0.08, 0.08),
		"detail_green_color": Color(0.85, 0.68, 0.2),
		"wheel_color": Color(0.85, 0.68, 0.2, 1.0),
	},
}

# ── Swatches ──
# A shared palette used by every paintable part. Some are free from the
# start; the rest unlock through Achievements (see achievement_data.gd).
# Order here is display order in the swatch picker.
var swatch_palette: Array[Dictionary] = [
	{"id": "white", "color": Color(0.95, 0.95, 0.95)},
	{"id": "black", "color": Color(0.05, 0.05, 0.05)},
	{"id": "red", "color": Color(0.85, 0.1, 0.15)},
	{"id": "blue", "color": Color(0.02, 0.16, 0.46)},
	{"id": "yellow", "color": Color(1.0, 0.82, 0.0)},
	{"id": "green", "color": Color(0.196, 0.804, 0.196)},
	{"id": "orange", "color": Color(1.0, 0.596, 0.0)},
	{"id": "grey", "color": Color(0.5, 0.5, 0.5)},
	{"id": "chrome_silver", "color": Color(0.75, 0.75, 0.78)},
	{"id": "gold", "color": Color(0.85, 0.68, 0.2)},
	{"id": "crimson", "color": Color(0.6, 0.0, 0.1)},
	{"id": "neon_pink", "color": Color(1.0, 0.1, 0.6)},
	{"id": "neon_green", "color": Color(0.55, 0.9, 0.2)},
	{"id": "titanium", "color": Color(0.55, 0.58, 0.6)},
	{"id": "ice_blue", "color": Color(0.6, 0.85, 1.0)},
	{"id": "royal_blue", "color": Color(0.1, 0.2, 0.7)},
	{"id": "emerald", "color": Color(0.0, 0.55, 0.35)},
	{"id": "deep_purple", "color": Color(0.3, 0.05, 0.4)},
	{"id": "carbon_black", "color": Color(0.03, 0.03, 0.03)},
]

var current := {}

func _ready() -> void:
	current = defaults.duplicate()
	load_data()

func get_swatch(id: String) -> Dictionary:
	for swatch in swatch_palette:
		if swatch.id == id:
			return swatch
	return {}

func is_swatch_unlocked(id: String) -> bool:
	return Achievements.is_swatch_unlocked(id)

func is_preset_buyable(preset_name: String) -> bool:
	return preset_costs.has(preset_name)

func get_preset_cost(preset_name: String) -> int:
	return preset_costs.get(preset_name, -1)

func is_preset_purchased(preset_name: String) -> bool:
	return purchased_presets.get(preset_name, false)

func can_purchase_preset(preset_name: String) -> bool:
	if not is_preset_buyable(preset_name) or is_preset_purchased(preset_name):
		return false
	return PlayerProgress.can_afford(get_preset_cost(preset_name))

func purchase_preset(preset_name: String) -> bool:
	if not can_purchase_preset(preset_name):
		return false
	PlayerProgress.money -= get_preset_cost(preset_name)
	PlayerProgress.save_data()
	purchased_presets[preset_name] = true
	save_data()
	return true

func is_preset_unlocked(preset_name: String) -> bool:
	if is_preset_buyable(preset_name):
		return is_preset_purchased(preset_name)
	return Achievements.is_preset_unlocked(preset_name)

func set_color(key: String, color: Color) -> void:
	current[key] = color

func apply_to_material(mat: ShaderMaterial) -> void:
	if mat == null:
		return
	for key in current:
		mat.set_shader_parameter(key, current[key])

func apply_preset(preset_name: String) -> void:
	if not presets.has(preset_name):
		return
	if not is_preset_unlocked(preset_name):
		return
	current = presets[preset_name].duplicate()
	save_data()

func reset_to_defaults() -> void:
	current = defaults.duplicate()
	save_data()

## Wipes purchased presets (used by the Options menu's "Reset Game Data" — kept
## separate from reset_to_defaults so the in-UI color Reset button doesn't
## also refund/re-lock purchases).
func reset_purchases() -> void:
	for preset_name in preset_costs:
		purchased_presets[preset_name] = false
	save_data()

func save_data() -> void:
	var cfg := ConfigFile.new()
	for key in current:
		cfg.set_value("colors", key, current[key])
	for preset_name in preset_costs:
		cfg.set_value("purchases", preset_name, is_preset_purchased(preset_name))
	cfg.save(SAVE_PATH)

func load_data() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	for key in defaults:
		current[key] = cfg.get_value("colors", key, defaults[key])
	for preset_name in preset_costs:
		purchased_presets[preset_name] = cfg.get_value("purchases", preset_name, false)
