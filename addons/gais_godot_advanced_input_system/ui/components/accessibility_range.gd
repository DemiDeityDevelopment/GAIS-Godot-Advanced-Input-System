@tool
extends Node
class_name GaisAccessibilityRange

## Connects a slider or spin box of your options menu (any Range: HSlider, VSlider, SpinBox) with
## the stick deadzone or a named sensitivity value. Add it as a separate node and point target at
## the control, so the control can keep its own script. Without a target the parent is used if it
## is a Range. Reads and writes the save profile through GaisInput (needs the GaisInput autoload).
## Set min/max/step on the control (e.g. deadzone 0-0.9, sensitivity 0.1-3).

enum Option {
	STICK_DEADZONE, ## GaisInput.set_stick_deadzone (used by GaisInput.get_axis/get_vector)
	SENSITIVITY,    ## GaisInput.set_sensitivity(sensitivity_name) (the game multiplies with it)
}

## The slider / spin box. Empty = parent Range.
@export var target: Range:
	set(value):
		target = value
		update_configuration_warnings()
@export var option: Option = Option.SENSITIVITY
## SENSITIVITY only: name of the value (e.g. "camera")
@export var sensitivity_name: String = "camera"
## Shown when nothing was saved yet (deadzone: shown for "InputMap deadzone")
@export var default_value: float = 1.0
## 0 = single player (active profile), 1-8 = this local player's profile
@export_range(0, 8, 1) var player_number: int = 0

var _range: Range = null


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_range = get_range()
	if _range == null:
		push_warning("GaisAccessibilityRange '%s': no target Range." % name)
		return
	_range.value_changed.connect(_on_value_changed)
	var gais_input: Node = _gais_input()
	if gais_input != null:
		gais_input.accessibility_changed.connect(func(_player: int) -> void: refresh())
	var input_loader: Node = get_node_or_null(^"/root/GaisInputLoader")
	if input_loader != null:
		input_loader.profile_changed.connect(func(_profile: String) -> void: refresh())
	refresh()


func _get_configuration_warnings() -> PackedStringArray:
	var warnings: PackedStringArray = []
	if get_range() == null:
		warnings.append("No target Range assigned (and the parent is no Range).")
	return warnings


## The control in use: target, or the parent if it is a Range
func get_range() -> Range:
	if target != null:
		return target
	return get_parent() as Range


## Shows the saved value on the control (without writing it)
func refresh() -> void:
	if _range == null:
		return
	var gais_input: Node = _gais_input()
	if gais_input == null:
		_range.editable = false
		return
	var saved: float
	if option == Option.STICK_DEADZONE:
		saved = gais_input.get_stick_deadzone(_player())
		if saved < 0.0:
			saved = default_value
	else:
		saved = gais_input.get_sensitivity(sensitivity_name, _player(), default_value)
	_range.set_value_no_signal(saved)


func _on_value_changed(new_value: float) -> void:
	var gais_input: Node = _gais_input()
	if gais_input == null:
		return
	if option == Option.STICK_DEADZONE:
		gais_input.set_stick_deadzone(new_value, _player())
	else:
		gais_input.set_sensitivity(sensitivity_name, new_value, _player())


func _player() -> int:
	return player_number - 1


func _gais_input() -> Node:
	return get_node_or_null(^"/root/GaisInput") if is_inside_tree() else null
