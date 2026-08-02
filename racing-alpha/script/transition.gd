extends CanvasLayer

## Autoload singleton — register in Project Settings > Autoload as
## name "Transition", path res://script/transition.gd.
##
## Quick fade-to-black scene swap, used everywhere a menu screen used to
## call get_tree().change_scene_to_file() directly. Keeps every menu-to-menu
## jump feeling the same (arcade cabinet style: hard cut, no lingering).
##
## Usage:
##   Transition.goto_scene("res://Scene/main_menu.tscn")
##   Transition.goto_packed(some_packed_scene)   # e.g. a map picked in Map Select
##   Transition.go_back()                        # returns to whichever scene opened this one
##   Transition.reload_scene()                    # fade + reload_current_scene()

const FADE_TIME := 0.12

var _rect: ColorRect
var _busy := false
var _history: Array[String] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100  # always draw above whatever menu/HUD is currently active
	_rect = ColorRect.new()
	_rect.color = Color(0, 0, 0, 1)
	_rect.anchor_right = 1.0
	_rect.anchor_bottom = 1.0
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.modulate.a = 0.0
	add_child(_rect)

func goto_scene(path: String) -> void:
	if _busy:
		return
	_remember_current()
	await _change_to(path)

# Pops the last scene pushed by goto_scene and returns to it. Falls back to
# the given scene (Main Menu by default) if there's nothing to pop — e.g. the
# app was just launched straight into this screen.
func go_back(fallback: String = "res://Scene/main_menu.tscn") -> void:
	if _busy:
		return
	var path := fallback
	if not _history.is_empty():
		path = _history.pop_back()
	await _change_to(path)

func _remember_current() -> void:
	var tree := get_tree()
	if tree.current_scene:
		var p: String = tree.current_scene.scene_file_path
		if p != "":
			_history.append(p)

func goto_packed(scene: PackedScene) -> void:
	if _busy:
		return
	_busy = true
	await _fade_out()
	var tree := get_tree()
	tree.paused = false
	tree.change_scene_to_packed(scene)
	await tree.process_frame
	await _fade_in()
	_busy = false

func reload_scene() -> void:
	if _busy:
		return
	_busy = true
	await _fade_out()
	var tree := get_tree()
	tree.paused = false
	tree.reload_current_scene()
	await tree.process_frame
	await _fade_in()
	_busy = false

func _change_to(path: String) -> void:
	_busy = true
	await _fade_out()
	var tree := get_tree()
	tree.paused = false  # in case we're leaving a paused screen (leaderboard, a confirm dialog)
	tree.change_scene_to_file(path)
	await tree.process_frame  # let the new scene finish entering the tree before revealing it
	await _fade_in()
	_busy = false

func _fade_out() -> void:
	_rect.mouse_filter = Control.MOUSE_FILTER_STOP  # block input while covered
	var tween := create_tween()
	tween.tween_property(_rect, "modulate:a", 1.0, FADE_TIME)
	await tween.finished

func _fade_in() -> void:
	var tween := create_tween()
	tween.tween_property(_rect, "modulate:a", 0.0, FADE_TIME)
	await tween.finished
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
