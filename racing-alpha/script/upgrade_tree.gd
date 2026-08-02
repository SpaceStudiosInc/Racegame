extends Control

# Row order top to bottom. Matches PlayerProgress.upgrade_defs keys.
const CATEGORIES := ["engine", "acceleration", "handling", "brakes", "tires", "turbo"]

# Flat, muted per-category colors. No gradients — pixel-style flat fills with hard borders.
const CATEGORY_COLORS := {
	"engine": Color(0.72, 0.32, 0.28),
	"acceleration": Color(0.80, 0.58, 0.24),
	"handling": Color(0.30, 0.55, 0.68),
	"brakes": Color(0.62, 0.30, 0.42),
	"tires": Color(0.36, 0.58, 0.40),
	"turbo": Color(0.45, 0.40, 0.62),
}

const BOUGHT_COLOR := Color(0.30, 0.30, 0.32)
const LOCKED_ALPHA := 0.32
const BORDER_DIM_FACTOR := 0.5
const BORDER_READY_COLOR := Color(1, 1, 1, 0.9)
const CONNECTOR_LIT := Color(0.75, 0.85, 0.35, 0.9)
const CONNECTOR_DIM := Color(0.5, 0.5, 0.5, 0.35)

const PAN_WHEEL_STEP := 80.0

@onready var scroll: ScrollContainer = $Viewport/Scroll
@onready var rows: VBoxContainer = $Viewport/Scroll/Rows
@onready var money_label: Label = $MoneyLabel
@onready var back_button: Button = $BackButton

var squares := {}      # id -> Array[{button, style, price_label, name_label}]
var connectors := {}   # id -> Array[ColorRect] (tiers - 1 entries)
var progress_labels := {}  # id -> Label

var panning := false

func _ready() -> void:
	back_button.pressed.connect(_on_back_pressed)
	scroll.gui_input.connect(_on_viewport_gui_input)
	_collect_squares()
	_refresh()

# ── Wire up the hand-built rows/squares (Row_<id> in the scene) ──
func _collect_squares() -> void:
	for id in CATEGORIES:
		var row: HBoxContainer = rows.get_node("Row_%s" % id)
		var header: PanelContainer = row.get_node("HeaderChip")
		progress_labels[id] = header.get_node("Box/ProgressLabel")

		var list: Array = []
		var conn_list: Array = []
		for child in row.get_children():
			if child is Button:
				child.pressed.connect(_on_square_pressed.bind(id))
				var info: VBoxContainer = child.get_node("Info")
				var name_label: Label = info.get_node_or_null("NameLabel")
				var price_label: Label = info.get_node("PriceLabel")
				list.append({
					"button": child,
					"style": child.get_theme_stylebox("normal"),
					"name_label": name_label,
					"price_label": price_label,
				})
			elif child is ColorRect:
				conn_list.append(child)
		squares[id] = list
		connectors[id] = conn_list

# ── Refresh colors / lock state ──
func _refresh() -> void:
	money_label.text = "$%d" % PlayerProgress.money

	for id in CATEGORIES:
		var def: Dictionary = PlayerProgress.upgrade_defs[id]
		var base_color: Color = CATEGORY_COLORS.get(id, Color.GRAY)
		var tier := PlayerProgress.get_tier(id)
		var unlocked := PlayerProgress.is_unlocked(id)
		var cost := PlayerProgress.get_cost(id)

		progress_labels[id].text = "%d / %d" % [tier, def.max_tier]

		for i in range(def.max_tier):
			var entry: Dictionary = squares[id][i]
			var btn: Button = entry.button
			var style: StyleBoxFlat = entry.style
			var price_label: Label = entry.price_label
			var tier_cost := _tier_cost(def, i)

			if i < tier:
				# Already bought — grayed out, dim border.
				style.bg_color = BOUGHT_COLOR
				style.border_color = BOUGHT_COLOR.darkened(0.3)
				btn.disabled = true
				btn.tooltip_text = "%s Tier %d — owned" % [def.name, i + 1]
				price_label.text = "Owned"
			elif i == tier and unlocked:
				# Next tier, ready to buy — bright highlighted border.
				style.bg_color = base_color
				style.border_color = BORDER_READY_COLOR
				btn.disabled = not PlayerProgress.can_afford(cost)
				btn.tooltip_text = "%s Tier %d — $%d" % [def.name, i + 1, cost]
				price_label.text = "$%d" % cost
			else:
				# Future tier, not reachable yet.
				var dim := base_color
				dim.a = LOCKED_ALPHA
				style.bg_color = dim
				style.border_color = base_color.darkened(BORDER_DIM_FACTOR)
				btn.disabled = true
				price_label.text = "$%d" % tier_cost
				if not unlocked:
					btn.tooltip_text = _requirement_text(def)
				else:
					btn.tooltip_text = "%s Tier %d" % [def.name, i + 1]

		# Light up the connector bars between squares up to the owned tier.
		var conn_list: Array = connectors[id]
		for c in range(conn_list.size()):
			var connector: ColorRect = conn_list[c]
			# Connector c sits between Tier(c+1) and Tier(c+2), lit once tier c+1 is bought.
			connector.color = CONNECTOR_LIT if (c + 1) <= tier else CONNECTOR_DIM

func _tier_cost(def: Dictionary, tier_index: int) -> int:
	# Mirrors PlayerProgress.get_cost()'s formula so future (not-yet-reached)
	# tiers can show their real price instead of just the very next one.
	return int(round(def.base_cost * pow(def.cost_growth, tier_index)))

func _requirement_text(def: Dictionary) -> String:
	var parts: Array = []
	for req in def.requires:
		var req_name: String = PlayerProgress.upgrade_defs[req.id].name
		parts.append("%s Tier %d" % [req_name, req.tier])
	return "Requires " + ", ".join(parts)

func _on_square_pressed(id: String) -> void:
	PlayerProgress.purchase(id)
	_refresh()

# ── Drag to pan, wheel to nudge — both just move the ScrollContainer's scroll offsets ──
func _on_viewport_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			panning = event.pressed
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			scroll.scroll_vertical -= int(PAN_WHEEL_STEP)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			scroll.scroll_vertical += int(PAN_WHEEL_STEP)
	elif event is InputEventMouseMotion and panning:
		scroll.scroll_horizontal -= int(event.relative.x)
		scroll.scroll_vertical -= int(event.relative.y)

func _on_back_pressed() -> void:
	Transition.goto_scene("res://Scene/main_menu.tscn")
