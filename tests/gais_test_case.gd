extends RefCounted
class_name GaisTestCase

## Base class for GAIS tests. Every method starting with "test_" is run by the test runner.
## Optional hooks: before_each() / after_each(). Tests may use await.

var _failures: PackedStringArray = []
var _skip_reason: String = ""
## Set by the runner so tests can reach the scene tree and autoloads
var tree: SceneTree


func before_each() -> void:
	pass


func after_each() -> void:
	pass


func skip(reason: String) -> void:
	_skip_reason = reason


func fail(message: String) -> void:
	_failures.append(message)


func assert_true(value: bool, message: String = "expected true") -> void:
	if not value:
		fail(message)


func assert_false(value: bool, message: String = "expected false") -> void:
	if value:
		fail(message)


func assert_eq(actual: Variant, expected: Variant, message: String = "") -> void:
	if typeof(actual) != typeof(expected) and not (_is_number(actual) and _is_number(expected)):
		fail("%s expected %s (%s), got %s (%s)" % [message, var_to_str(expected), type_string(typeof(expected)), var_to_str(actual), type_string(typeof(actual))])
	elif actual != expected:
		fail("%s expected %s, got %s" % [message, var_to_str(expected), var_to_str(actual)])


func assert_ne(actual: Variant, unexpected: Variant, message: String = "") -> void:
	if typeof(actual) == typeof(unexpected) and actual == unexpected:
		fail("%s did not expect %s" % [message, var_to_str(actual)])


func assert_has(container: Variant, value: Variant, message: String = "") -> void:
	if not container.has(value):
		fail("%s %s does not contain %s" % [message, var_to_str(container), var_to_str(value)])


func _is_number(value: Variant) -> bool:
	return typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT


# --- Input helpers ---

## Key press/release with a physical keycode (like the bindings in project.godot)
static func key(physical_keycode: Key, pressed: bool = true) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = physical_keycode
	# Also set keycode: built-in actions (ui_accept, ...) are bound by keycode
	event.keycode = physical_keycode
	event.pressed = pressed
	return event


static func joy_button(button: JoyButton, pressed: bool = true, device: int = 0) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = pressed
	event.device = device
	return event


static func joy_motion(axis: JoyAxis, value: float, device: int = 0) -> InputEventJoypadMotion:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	event.device = device
	return event
