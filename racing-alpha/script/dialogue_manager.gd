extends Node

# ── Autoload: register this script as a singleton named "Dialogue" ──
# (Project Settings > Autoload > path: res://script/dialogue_manager.gd, name: Dialogue)

const DIALOGUE_BOX_SCENE := preload("res://Scene/UI/dialogue_box.tscn")

signal dialogue_started
signal dialogue_finished

var _box: Control = null
var _queue: Array = []
var _on_finished: Callable = Callable()
var _active := false

## lines: Array[DialogueLine]
## on_finished: optional callback fired once every line has been dismissed
func play(lines: Array, on_finished: Callable = Callable()) -> void:
	if lines.is_empty():
		if on_finished.is_valid():
			on_finished.call()
		return

	_queue = lines.duplicate()
	_on_finished = on_finished
	_active = true

	_box = DIALOGUE_BOX_SCENE.instantiate()
	_box.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().current_scene.add_child(_box)
	if _box.has_signal("advanced"):
		_box.advanced.connect(_on_box_advanced)

	dialogue_started.emit()
	_show_next_line()

func is_active() -> bool:
	return _active

func _on_box_advanced() -> void:
	_show_next_line()

func _show_next_line() -> void:
	if _queue.is_empty():
		_end_dialogue()
		return
	var line: DialogueLine = _queue.pop_front()
	_box.show_line(line.speaker, line.text, line.portrait)

func _end_dialogue() -> void:
	_active = false
	if is_instance_valid(_box):
		_box.queue_free()
	_box = null
	var callback := _on_finished
	_on_finished = Callable()
	dialogue_finished.emit()
	if callback.is_valid():
		callback.call()
