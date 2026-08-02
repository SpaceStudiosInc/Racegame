extends Area2D

## Attach this same script to Buy1, Buy2, and Buy3 under Interact. Set
## preset_name per instance in the Inspector to "preset 1" / "preset 2" /
## "preset 3" (must match a key in CustomizationData.preset_costs).
##
## Drag your "Press E to buy" label into prompt_label in the Inspector —
## either one label per zone, or a single shared label under Interact
## dragged into all three (both work, since it's just a node reference).

@export var preset_name := "preset 1"
@export var prompt_label: Label

var _player_inside := false
var _confirm_dialog: ConfirmationDialog

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	# Built at runtime so each zone is self-contained — no extra scene
	# wiring needed beyond the label.
	_confirm_dialog = ConfirmationDialog.new()
	_confirm_dialog.confirmed.connect(_on_confirm_purchase)
	add_child(_confirm_dialog)

	_update_prompt()

func _unhandled_input(event: InputEvent) -> void:
	if not _player_inside:
		return
	if event.is_action_pressed("ui_accept"):
		_try_buy()

func _on_body_entered(body: Node) -> void:
	if not body.is_in_group("car"):
		return
	_player_inside = true
	_update_prompt()

func _on_body_exited(body: Node) -> void:
	if not body.is_in_group("car"):
		return
	_player_inside = false
	_confirm_dialog.hide()
	_update_prompt()

func _update_prompt() -> void:
	if prompt_label == null:
		return
	if not _player_inside:
		prompt_label.visible = false
		return
	prompt_label.visible = true
	if CustomizationData.is_preset_purchased(preset_name):
		prompt_label.text = "Owned"
	else:
		prompt_label.text = "Press E to buy — $%d" % CustomizationData.get_preset_cost(preset_name)

func _try_buy() -> void:
	if CustomizationData.is_preset_purchased(preset_name):
		return

	var cost := CustomizationData.get_preset_cost(preset_name)
	if PlayerProgress.can_afford(cost):
		_confirm_dialog.title = "Buy Car"
		_confirm_dialog.dialog_text = "Buy %s for $%d?" % [preset_name.capitalize(), cost]
		_confirm_dialog.ok_button_text = "Buy"
		_confirm_dialog.get_cancel_button().visible = true
	else:
		_confirm_dialog.title = "Not Enough Money"
		_confirm_dialog.dialog_text = "You need $%d for %s — you have $%d." % [cost, preset_name.capitalize(), PlayerProgress.money]
		_confirm_dialog.ok_button_text = "OK"
		_confirm_dialog.get_cancel_button().visible = false
	_confirm_dialog.popup_centered()

func _on_confirm_purchase() -> void:
	# The "not enough money" dialog's OK button also fires `confirmed`, but
	# purchase_preset() re-checks affordability itself, so this is a no-op
	# in that case rather than a double-charge risk.
	if CustomizationData.purchase_preset(preset_name):
		_update_prompt()
