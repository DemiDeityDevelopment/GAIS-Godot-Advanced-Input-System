extends GaisTestCase

## Rebinding slot (GaisPromptKeyButton): hold ui_cancel/ui_delete to cancel/delete,
## a short press binds the input (so controller B stays bindable).

const KEY_BUTTON_SCENE: String = "res://addons/gais_godot_advanced_input_system/ui/components/prompt_key_button.tscn"

var _saved_hold: Variant
var _remapped: Array[InputEvent] = []
var _added_cancel: InputEventJoypadButton = null


func before_each() -> void:
	_saved_hold = GaisSettings.get_value(GaisSettings.INPUT_CANCEL_HOLD_TIME)
	GaisSettings.set_value(GaisSettings.INPUT_CANCEL_HOLD_TIME, 0.5)
	_remapped.clear()
	# Godot's default ui_cancel has no controller button: add B for the test.
	if _cancel_button() == JOY_BUTTON_INVALID:
		_added_cancel = joy_button(JOY_BUTTON_B, false, -1)
		InputMap.action_add_event(&"ui_cancel", _added_cancel)


func after_each() -> void:
	if _added_cancel != null:
		InputMap.action_erase_event(&"ui_cancel", _added_cancel)
		_added_cancel = null
	GaisSettings.set_value(GaisSettings.INPUT_CANCEL_HOLD_TIME, _saved_hold)


func _cancel_button() -> JoyButton:
	for ev in InputMap.action_get_events(&"ui_cancel"):
		if ev is InputEventJoypadButton:
			return ev.button_index
	return JOY_BUTTON_INVALID


## Controller slot that is already listening
func _listening_joy_slot() -> GaisPromptKeyButton:
	var button: GaisPromptKeyButton = load(KEY_BUTTON_SCENE).instantiate()
	button.force_device_type = GaisDeviceThemeMapping.DeviceType.KEYBOARD_MOUSE + 1
	tree.root.add_child(button)
	button.setup(joy_button(JOY_BUTTON_A, false), false, true, 0, 0, 1, true)
	button.request_remap.connect(func(ev: InputEvent) -> void: _remapped.append(ev))
	button._start_listening()
	return button


func test_short_press_binds_cancel_button() -> void:
	var b: JoyButton = _cancel_button()
	if b == JOY_BUTTON_INVALID:
		skip("ui_cancel has no controller button")
		return
	var button: GaisPromptKeyButton = _listening_joy_slot()
	button._input(joy_button(b, true))
	assert_true(button._is_listening, "still listening while held")
	button._process(0.1)
	button._input(joy_button(b, false))
	assert_false(button._is_listening)
	assert_eq(_remapped.size(), 1, "short press is bound")
	assert_eq((_remapped[0] as InputEventJoypadButton).button_index, b)
	button.free()


func test_hold_cancels() -> void:
	var b: JoyButton = _cancel_button()
	if b == JOY_BUTTON_INVALID:
		skip("ui_cancel has no controller button")
		return
	var button: GaisPromptKeyButton = _listening_joy_slot()
	button._input(joy_button(b, true))
	button._process(0.3)
	assert_true(button._is_listening)
	button._process(0.3)
	assert_false(button._is_listening, "held long enough -> cancelled")
	assert_eq(_remapped.size(), 0, "nothing bound")
	button._input(joy_button(b, false))
	assert_eq(_remapped.size(), 0, "late release binds nothing")
	button.free()


func test_other_device_cancels_instantly() -> void:
	var button: GaisPromptKeyButton = _listening_joy_slot()
	button._input(key(KEY_ESCAPE))
	assert_false(button._is_listening, "Escape cancels a controller slot at once")
	assert_eq(_remapped.size(), 0)
	button.free()


func test_hold_time_zero_cancels_instantly() -> void:
	var b: JoyButton = _cancel_button()
	if b == JOY_BUTTON_INVALID:
		skip("ui_cancel has no controller button")
		return
	GaisSettings.set_value(GaisSettings.INPUT_CANCEL_HOLD_TIME, 0.0)
	var button: GaisPromptKeyButton = _listening_joy_slot()
	button._input(joy_button(b, true))
	assert_false(button._is_listening)
	assert_eq(_remapped.size(), 0)
	button.free()


func test_normal_button_binds_on_press() -> void:
	var button: GaisPromptKeyButton = _listening_joy_slot()
	button._input(joy_button(JOY_BUTTON_Y, true))
	assert_false(button._is_listening)
	assert_eq(_remapped.size(), 1)
	button.free()
