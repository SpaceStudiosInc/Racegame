extends Control

# Garage = one shared background (see Background node) with Customization and
# Upgrades living side by side inside a double-wide Track. Next/Prev slide the
# Track by one viewport-width instead of swapping scenes, so the background
# never changes. Each page is the existing customization_ui.tscn /
# upgrade_tree.tscn scene, unmodified — only their own Exit/Back buttons are
# hidden here, since Garage's own Back button (Overlay) covers that job now.

const CUSTOMIZATION_SCENE := preload("res://Scene/customization_ui.tscn")
const UPGRADE_SCENE := preload("res://Scene/upgrade_tree.tscn")
const SLIDE_TIME := 0.35

const PAGE_TITLES := ["Customization", "Upgrades"]

@onready var track: Control = $Pager/Track
@onready var back_button: Button = $Overlay/BackButton
@onready var page_label: Label = $Overlay/PageLabel
@onready var prev_button: Button = $Overlay/PrevButton
@onready var next_button: Button = $Overlay/NextButton

var customization_page: Control
var upgrades_page: Control
var page_index := 0  # 0 = Customization, 1 = Upgrades
var tweening := false

func _ready() -> void:
	customization_page = CUSTOMIZATION_SCENE.instantiate()
	upgrades_page = UPGRADE_SCENE.instantiate()
	track.add_child(customization_page)
	track.add_child(upgrades_page)
	_half_anchor(customization_page, 0.0, 0.5)
	_half_anchor(upgrades_page, 0.5, 1.0)

	# Garage's own Overlay Back button replaces these.
	var cust_exit: Button = customization_page.get_node_or_null("VBOX/HBoxContainer/ExitButton")
	if cust_exit:
		cust_exit.visible = false
	var upgrade_back: Button = upgrades_page.get_node_or_null("BackButton")
	if upgrade_back:
		upgrade_back.visible = false

	_layout_pages()
	get_viewport().size_changed.connect(_layout_pages)

	back_button.pressed.connect(_on_back_pressed)
	prev_button.pressed.connect(_go_to_page.bind(0))
	next_button.pressed.connect(_go_to_page.bind(1))
	_update_overlay()

func _half_anchor(page: Control, left: float, right: float) -> void:
	page.anchor_left = left
	page.anchor_right = right
	page.anchor_top = 0.0
	page.anchor_bottom = 1.0
	page.offset_left = 0.0
	page.offset_right = 0.0
	page.offset_top = 0.0
	page.offset_bottom = 0.0

func _layout_pages() -> void:
	var size := get_viewport_rect().size
	track.size = Vector2(size.x * 2.0, size.y)
	track.position.x = -page_index * size.x

func _go_to_page(index: int) -> void:
	if tweening or index == page_index:
		return
	page_index = index
	tweening = true
	var target_x := -page_index * get_viewport_rect().size.x
	var tween := create_tween()
	tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(track, "position:x", target_x, SLIDE_TIME)
	tween.finished.connect(func() -> void: tweening = false)
	_update_overlay()

func _update_overlay() -> void:
	page_label.text = PAGE_TITLES[page_index]
	prev_button.visible = page_index == 1
	next_button.visible = page_index == 0

func _on_back_pressed() -> void:
	Transition.go_back("res://Scene/racer_profile.tscn")
