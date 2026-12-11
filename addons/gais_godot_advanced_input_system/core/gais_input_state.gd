@tool
class_name GaisInputState
extends RefCounted

## Shared "is this binding held right now?" check for the press feedback of prompts.
## One place instead of a copy per UI script; local players pass their own joypad.

## Use the joypad that is active in the GaisDeviceManager
const ACTIVE_JOYPAD: int = -1


## true while the input of ev is held. joy_device: the joypad to read (ACTIVE_JOYPAD = active
## one). keyboard: false for a player without the keyboard, so their prompts don't light up
## when someone else types.
static func is_event_held(ev: InputEvent, joy_device: int = ACTIVE_JOYPAD, keyboard: bool = true) -> bool:
	if ev is InputEventKey:
		if not keyboard:
			return false
		var device_manager: Node = _device_manager()
		# Special cases (Pause/Num Lock, Print Screen, left/right, AltGr) are handled by the GaisDeviceManager
		if device_manager != null:
			return device_manager.is_key_display_pressed(ev)
		if ev.physical_keycode != KEY_NONE:
			return Input.is_physical_key_pressed(ev.physical_keycode)
		return ev.keycode != KEY_NONE and Input.is_key_pressed(ev.keycode)
	if ev is InputEventMouseButton:
		return keyboard and Input.is_mouse_button_pressed(ev.button_index)
	if ev is InputEventJoypadButton:
		return Input.is_joy_button_pressed(_joypad(joy_device), ev.button_index)
	if ev is InputEventJoypadMotion:
		var value: float = Input.get_joy_axis(_joypad(joy_device), ev.axis)
		return value > 0.5 if ev.axis_value > 0.0 else value < -0.5
	return false


static func _joypad(joy_device: int) -> int:
	if joy_device >= 0:
		return joy_device
	var device_manager: Node = _device_manager()
	return maxi(0, device_manager.current_device_id) if device_manager != null else 0


static func _device_manager() -> Node:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null(^"GaisDeviceManager") if tree != null and tree.root != null else null
