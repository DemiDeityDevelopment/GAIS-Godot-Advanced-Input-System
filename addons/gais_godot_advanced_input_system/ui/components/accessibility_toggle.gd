@tool
extends Node
class_name GaisAccessibilityToggle

## Connects a button of your options menu (CheckButton, CheckBox, any toggle button) with an
## accessibility switch: toggle mode of an action or an inverted axis. Add it as a separate node
## and point target at the button, so the button can keep its own script. Without a target the
## parent is used if it is a BaseButton. Reads and writes the save profile through GaisInput
## (needs the GaisInput autoload). The button text stays yours.

enum Option {
	TOGGLE_MODE, ## action: one press switches on, the next one off (instead of holding)
	INVERT_AXIS, ## negative_action / positive_action swap direction
}

## The button (toggle_mode is switched on). Empty = parent BaseButton.
@export var target: BaseButton:
	set(value):
		target = value
		update_configuration_warnings()
@export var option: Option = Option.TOGGLE_MODE
## TOGGLE_MODE: the action. INVERT_AXIS: the negative action (e.g. look_up).
@export var action: StringName = &""
## INVERT_AXIS only: the positive action (e.g. look_down)
@export var positive_action: StringName = &""
## 0 = single player (active profile), 1-8 = this local player's profile
@export_range(0, 8, 1) var player_number: int = 0

var _button: BaseButton = null


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_button = get_button()
	if _button == null:
		push_warning("GaisAccessibilityToggle '%s': no target button." % name)
		return
	_button.toggle_mode = true
	_button.toggled.connect(_on_toggled)
	var gais_input: Node = _gais_input()
	if gais_input != null:
		gais_input.accessibility_changed.connect(func(_player: int) -> void: refresh())
	var input_loader: Node = get_node_or_null(^"/root/GaisInputLoader")
	if input_loader != null:
		input_loader.profile_changed.connect(func(_profile: String) -> void: refresh())
	refresh()


func _get_configuration_warnings() -> PackedStringArray:
	var warnings: PackedStringArray = []
	if get_button() == null:
		warnings.append("No target button assigned (and the parent is no BaseButton).")
	return warnings


## The button in use: target, or the parent if it is a BaseButton
func get_button() -> BaseButton:
	if target != null:
		return target
	return get_parent() as BaseButton


## Shows the saved value on the button (without writing it)
func refresh() -> void:
	if _button == null:
		return
	var gais_input: Node = _gais_input()
	if gais_input == null:
		_button.disabled = true
		return
	var value: bool = gais_input.is_toggle_mode(action, _player()) if option == Option.TOGGLE_MODE \
		else gais_input.is_axis_inverted(action, positive_action, _player())
	_button.set_pressed_no_signal(value)


func _on_toggled(on: bool) -> void:
	var gais_input: Node = _gais_input()
	if gais_input == null:
		return
	if option == Option.TOGGLE_MODE:
		gais_input.set_toggle_mode(action, on, _player())
	else:
		gais_input.set_axis_inverted(action, positive_action, on, _player())


func _player() -> int:
	return player_number - 1


func _gais_input() -> Node:
	return get_node_or_null(^"/root/GaisInput") if is_inside_tree() else null
