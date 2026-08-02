extends Control

signal advanced

@onready var dialogue_label: Label = $Panel/Dialogue
@onready var portrait_rect: TextureRect = $TextEdit

@export var chars_per_second := 40.0

var _full_text := ""
var _visible_chars := 0.0
var _typing := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP

func show_line(speaker: String, text: String, portrait: Texture2D = null) -> void:
	_full_text = ("%s\n%s" % [speaker, text]) if speaker != "" else text
	_visible_chars = 0.0
	_typing = true
	dialogue_label.text = ""
	if portrait_rect:
		portrait_rect.visible = portrait != null
		if portrait:
			portrait_rect.texture = portrait

func _process(delta: float) -> void:
	if not _typing:
		return
	_visible_chars += chars_per_second * delta
	var count := mini(int(_visible_chars), _full_text.length())
	dialogue_label.text = _full_text.substr(0, count)
	if count >= _full_text.length():
		_typing = false

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_advance()
	elif event.is_action_pressed("ui_accept"):
		_advance()

## Connect your Next button's "pressed" signal to this in the editor (Node tab > Signals).
func _on_next_pressed() -> void:
	_advance()

func _advance() -> void:
	if _typing:
		# Skip to the end of the current line instead of advancing.
		_visible_chars = _full_text.length()
		dialogue_label.text = _full_text
		_typing = false
	else:
		advanced.emit()
