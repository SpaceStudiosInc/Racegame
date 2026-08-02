extends Node

const SAVE_PATH := "user://progress.cfg"

# ── Race mode ──
# Set true by whatever flow starts a quick-play race (not saved, not persisted).
var is_quick_play := false

# ── Money ──
var money := 9999

# ── Race stats ──
var races_completed := 0
var wins := 0
var best_time := 0.0  # 0 = none set yet

# ── Payout by finish place ──
var payout_table := {
	1: 300,
	2: 200,
	3: 150,
	4: 100,
	5: 75,
	6: 50,
	7: 25,
	8: 10,
}
const DEFAULT_PAYOUT := 10

# ── Upgrade tree definition ──
# id -> { name, description, max_tier, base_cost, cost_growth, requires: [ {id, tier}, ... ] }
var upgrade_defs := {
	"engine": {
		"name": "Engine",
		"description": "+20 top speed per tier",
		"max_tier": 5,
		"base_cost": 150,
		"cost_growth": 1.4,
		"requires": [],
	},
	"acceleration": {
		"name": "Acceleration",
		"description": "+60 acceleration per tier",
		"max_tier": 5,
		"base_cost": 150,
		"cost_growth": 1.4,
		"requires": [],
	},
	"handling": {
		"name": "Handling",
		"description": "+120 grip, less turn speed loss per tier",
		"max_tier": 5,
		"base_cost": 150,
		"cost_growth": 1.4,
		"requires": [],
	},
	"brakes": {
		"name": "Brakes",
		"description": "+100 brake power per tier",
		"max_tier": 3,
		"base_cost": 200,
		"cost_growth": 1.5,
		"requires": [{"id": "handling", "tier": 1}],
	},
	"tires": {
		"name": "Tires",
		"description": "-25% tire wear per tier",
		"max_tier": 3,
		"base_cost": 200,
		"cost_growth": 1.5,
		"requires": [{"id": "handling", "tier": 1}],
	},
	"turbo": {
		"name": "Turbo",
		"description": "Stronger, longer pit boost per tier",
		"max_tier": 3,
		"base_cost": 350,
		"cost_growth": 1.6,
		"requires": [{"id": "engine", "tier": 2}, {"id": "acceleration", "tier": 2}],
	},
}

var upgrade_levels := {}

func _ready() -> void:
	for id in upgrade_defs:
		upgrade_levels[id] = 0
	load_data()

# ── Money ──
func add_money(amount: int) -> void:
	money += amount
	save_data()
	Achievements.check_all()

func can_afford(amount: int) -> bool:
	return money >= amount

# ── Race results ──
func register_race_result(place: int) -> int:
	races_completed += 1
	if place == 1:
		wins += 1
	var payout: int = payout_table.get(place, DEFAULT_PAYOUT)
	add_money(payout)
	save_data()
	return payout

func record_best_time(t: float) -> void:
	if best_time <= 0.0 or t < best_time:
		best_time = t
		save_data()
		Achievements.check_all()

# ── Upgrades ──
func get_tier(id: String) -> int:
	return upgrade_levels.get(id, 0)

func get_cost(id: String) -> int:
	if not upgrade_defs.has(id):
		return -1
	var def: Dictionary = upgrade_defs[id]
	var tier := get_tier(id)
	if tier >= def.max_tier:
		return -1
	return int(round(def.base_cost * pow(def.cost_growth, tier)))

func is_unlocked(id: String) -> bool:
	if not upgrade_defs.has(id):
		return false
	var def: Dictionary = upgrade_defs[id]
	for req in def.requires:
		if get_tier(req.id) < req.tier:
			return false
	return true

func is_maxed(id: String) -> bool:
	var def: Dictionary = upgrade_defs[id]
	return get_tier(id) >= def.max_tier

# ── Achievement support ──
func total_upgrade_tiers() -> int:
	var total := 0
	for id in upgrade_levels:
		total += upgrade_levels[id]
	return total

func has_any_maxed_upgrade() -> bool:
	for id in upgrade_defs:
		if is_maxed(id):
			return true
	return false

func all_upgrades_maxed() -> bool:
	for id in upgrade_defs:
		if not is_maxed(id):
			return false
	return true

func can_purchase(id: String) -> bool:
	if is_maxed(id) or not is_unlocked(id):
		return false
	var cost := get_cost(id)
	return cost > 0 and can_afford(cost)

func purchase(id: String) -> bool:
	if not can_purchase(id):
		return false
	var cost := get_cost(id)
	money -= cost
	upgrade_levels[id] += 1
	save_data()
	Achievements.check_all()
	return true

# ── Apply purchased tiers to a car node (call from car.gd _ready) ──
func apply_upgrades(car: Node) -> void:
	if car == null:
		return
	var engine_tier := get_tier("engine")
	var accel_tier := get_tier("acceleration")
	var handling_tier := get_tier("handling")
	var brakes_tier := get_tier("brakes")
	var tires_tier := get_tier("tires")
	var turbo_tier := get_tier("turbo")

	if "max_speed" in car:
		car.max_speed += 20.0 * engine_tier
	if "acceleration" in car:
		car.acceleration += 60.0 * accel_tier
	if "lateral_grip" in car:
		car.lateral_grip += 120.0 * handling_tier
	if "turn_speed_loss" in car:
		car.turn_speed_loss = max(20.0, car.turn_speed_loss - 20.0 * handling_tier)
	if "brake_deceleration" in car:
		car.brake_deceleration += 100.0 * brakes_tier
	if "tire_wear_rate" in car:
		car.tire_wear_rate *= pow(0.75, tires_tier)
	if "tire_wear_slip_rate" in car:
		car.tire_wear_slip_rate *= pow(0.75, tires_tier)
	if "pit_boost_multiplier" in car:
		car.pit_boost_multiplier += 0.1 * turbo_tier
	if "pit_boost_duration" in car:
		car.pit_boost_duration += 0.5 * turbo_tier

# ── Full reset (used by the Options menu's "Reset Game Data") ──
func reset_progress() -> void:
	money = 9999
	races_completed = 0
	wins = 0
	best_time = 0.0
	for id in upgrade_defs:
		upgrade_levels[id] = 0
	save_data()

# ── Save / load ──
func save_data() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "money", money)
	cfg.set_value("progress", "races_completed", races_completed)
	cfg.set_value("progress", "wins", wins)
	cfg.set_value("progress", "best_time", best_time)
	for id in upgrade_levels:
		cfg.set_value("upgrades", id, upgrade_levels[id])
	cfg.save(SAVE_PATH)

func load_data() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	money = cfg.get_value("progress", "money", money)
	races_completed = cfg.get_value("progress", "races_completed", races_completed)
	wins = cfg.get_value("progress", "wins", wins)
	best_time = cfg.get_value("progress", "best_time", best_time)
	for id in upgrade_defs:
		upgrade_levels[id] = cfg.get_value("upgrades", id, 0)
