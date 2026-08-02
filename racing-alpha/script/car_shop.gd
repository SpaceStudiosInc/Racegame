extends PopupPanel

# Car shop popup: shows the 3 buyable presets (see
# CustomizationData.preset_costs) as cars you can purchase. Buying one marks
# it purchased in CustomizationData, which is what makes it show up back in
# the customization screen's preset cycle.
#
# Instantiated once by customization_ui.gd and opened via its Shop button
# (see open_shop() below) — call open_shop() from anywhere else you want to
# offer the same purchase flow.

signal preset_purchased(preset_name: String)

# Display order for the 3 cars in the shop. Matches the buyable entries in
# CustomizationData.preset_costs (preset 1-3).
const PRESET_ORDER := ["preset 1", "preset 2", "preset 3"]

@onready var list: VBoxContainer = $VBox/List
@onready var close_button: Button = $VBox/CloseButton

func _ready() -> void:
	about_to_popup.connect(_build_list)
	close_button.pressed.connect(hide)

func open_shop() -> void:
	_build_list()
	popup_centered()

func _build_list() -> void:
	for child in list.get_children():
		child.queue_free()
	for preset_name in PRESET_ORDER:
		if CustomizationData.presets.has(preset_name):
			list.add_child(_build_row(preset_name))

func _build_row(preset_name: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)

	var swatch := ColorRect.new()
	swatch.custom_minimum_size = Vector2(48, 48)
	var preset: Dictionary = CustomizationData.presets[preset_name]
	swatch.color = preset.get("hull_color", Color.WHITE)
	row.add_child(swatch)

	var name_label := Label.new()
	name_label.text = preset_name.capitalize()
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)

	var buy_button := Button.new()
	if CustomizationData.is_preset_purchased(preset_name):
		buy_button.text = "Owned"
		buy_button.disabled = true
	else:
		var cost := CustomizationData.get_preset_cost(preset_name)
		buy_button.text = "Buy — $%d" % cost
		buy_button.disabled = not CustomizationData.can_purchase_preset(preset_name)
		buy_button.pressed.connect(_on_buy_pressed.bind(preset_name))
	row.add_child(buy_button)

	return row

func _on_buy_pressed(preset_name: String) -> void:
	if not CustomizationData.purchase_preset(preset_name):
		return
	preset_purchased.emit(preset_name)
	_build_list()  # refresh so this row flips to "Owned" and costs re-check affordability
