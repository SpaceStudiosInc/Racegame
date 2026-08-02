extends Control

# Free-world counterpart to hud.gd — same speed/gear/RPM/nitro/tire readouts,
# but drops everything race_manager.gd/strip_manager.gd drive (Lap, Timer,
# LastLap, BestLap, Countdown) since there's no race here, and adds a money
# counter instead. Use this on the free-roam car scene; keep Hud.tscn/hud.gd
# for actual races.

@onready var speed_label: Label = $Panel/VBoxContainer/Speed
@onready var gear_label: Label = $Panel/VBoxContainer/Gear
@onready var tire_label: Label = $Panel/VBoxContainer/Tires
@onready var rpm_bar: ProgressBar = $Panel/VBoxContainer/RPM
@onready var nitro_bar: ProgressBar = $Panel/VBoxContainer/Nitro
@onready var money_label: Label = $Panel/MoneyLabel
@onready var traction_label: Label = get_node_or_null("%Traction")

const RPM_MAX := 20.0
const RPM_GREEN_START := 0.0
const RPM_RED_START := 13.0
@export var mph_conversion_factor := .4

var car: CharacterBody2D
var style_white := StyleBoxFlat.new()
var style_green := StyleBoxFlat.new()
var style_red := StyleBoxFlat.new()
var style_nitro_charged := StyleBoxFlat.new()
var style_nitro_boosting := StyleBoxFlat.new()
var style_nitro_empty := StyleBoxFlat.new()

func _ready() -> void:
	rpm_bar.min_value = 0.0
	rpm_bar.max_value = RPM_MAX
	nitro_bar.min_value = 0.0
	nitro_bar.max_value = 100.0
	style_white.bg_color = Color(0.9, 0.9, 0.9)
	style_green.bg_color = Color(1.0, 0.0, 0.0, 1.0)
	style_red.bg_color = Color(0.2, 1.0, 0.0, 1.0)
	style_nitro_charged.bg_color = Color(0.25, 0.65, 1.0, 1.0)
	style_nitro_boosting.bg_color = Color(0.5, 0.95, 1.0, 1.0)
	style_nitro_empty.bg_color = Color(0.35, 0.35, 0.35, 1.0)
	var existing := rpm_bar.get_theme_stylebox("fill")
	if existing is StyleBoxFlat:
		for style in [style_white, style_green, style_red, style_nitro_charged, style_nitro_boosting, style_nitro_empty]:
			style.corner_radius_top_left = existing.corner_radius_top_left
			style.corner_radius_top_right = existing.corner_radius_top_right
			style.corner_radius_bottom_left = existing.corner_radius_bottom_left
			style.corner_radius_bottom_right = existing.corner_radius_bottom_right
	_update_money()

func _process(_delta: float) -> void:
	if car == null:
		car = get_tree().get_first_node_in_group("car")
		if car == null:
			return
	var mph := car.velocity.length() * mph_conversion_factor
	speed_label.text = "Speed: %d mph" % int(round(mph))
	gear_label.text = "Gear: %s" % ("R" if car.current_gear == 0 else str(car.current_gear))
	rpm_bar.value = car.rpm
	_update_rpm_color(car.rpm)
	if traction_label:
		traction_label.text = "SLIP" if car.is_slipping else "GRIP"
	tire_label.text = "Tires: %d%%" % int((1.0 - car.tire_wear) * 100.0)
	_update_nitro_bar(car)
	_update_money()

func _update_rpm_color(rpm: float) -> void:
	var style := style_white
	if rpm >= RPM_RED_START:
		style = style_red
	elif rpm >= RPM_GREEN_START:
		style = style_green
	rpm_bar.add_theme_stylebox_override("fill", style)

func _update_nitro_bar(target_car: CharacterBody2D) -> void:
	if not ("nitro_amount" in target_car and "nitro_max" in target_car):
		return
	nitro_bar.max_value = target_car.nitro_max
	nitro_bar.value = target_car.nitro_amount

	var style := style_nitro_charged
	if "is_boosting" in target_car and target_car.is_boosting:
		style = style_nitro_boosting
	elif target_car.nitro_amount <= 0.0:
		style = style_nitro_empty
	nitro_bar.add_theme_stylebox_override("fill", style)

func _on_shift_toggle_toggled(button_pressed: bool) -> void:
	if car:
		car.manual_shift = button_pressed

func _update_money() -> void:
	money_label.text = "$%d" % PlayerProgress.money
