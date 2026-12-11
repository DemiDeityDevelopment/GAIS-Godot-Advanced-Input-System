class_name GaisIconThemeLiveInput
extends RefCounted

## Live input test of the icon theme editor: turns a raw input (InputEvent or XR tracker
## action) into the table rows it belongs to. Without UI, the editor only draws the frames.
## A hit: {"id": row id, "active": held, "text": what Godot reports, "device": joypad or -1}

## Axis movement needed before the live test highlights a stick / trigger row
const STICK_DEADZONE: float = 0.5
const TRIGGER_DEADZONE: float = 0.3

const JOY_BUTTON_NAMES: Dictionary = {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_BACK: "BACK", JOY_BUTTON_GUIDE: "GUIDE", JOY_BUTTON_START: "START",
	JOY_BUTTON_LEFT_STICK: "LEFT_STICK", JOY_BUTTON_RIGHT_STICK: "RIGHT_STICK",
	JOY_BUTTON_LEFT_SHOULDER: "LEFT_SHOULDER", JOY_BUTTON_RIGHT_SHOULDER: "RIGHT_SHOULDER",
	JOY_BUTTON_DPAD_UP: "DPAD_UP", JOY_BUTTON_DPAD_DOWN: "DPAD_DOWN",
	JOY_BUTTON_DPAD_LEFT: "DPAD_LEFT", JOY_BUTTON_DPAD_RIGHT: "DPAD_RIGHT",
	JOY_BUTTON_MISC1: "MISC1", JOY_BUTTON_PADDLE1: "PADDLE1", JOY_BUTTON_PADDLE2: "PADDLE2",
	JOY_BUTTON_PADDLE3: "PADDLE3", JOY_BUTTON_PADDLE4: "PADDLE4", JOY_BUTTON_TOUCHPAD: "TOUCHPAD",
	JOY_BUTTON_MISC2: "MISC2", JOY_BUTTON_MISC3: "MISC3", JOY_BUTTON_MISC4: "MISC4",
	JOY_BUTTON_MISC5: "MISC5", JOY_BUTTON_MISC6: "MISC6"
}
const JOY_AXIS_NAMES: Dictionary = {
	JOY_AXIS_LEFT_X: "LEFT_X", JOY_AXIS_LEFT_Y: "LEFT_Y", JOY_AXIS_RIGHT_X: "RIGHT_X",
	JOY_AXIS_RIGHT_Y: "RIGHT_Y", JOY_AXIS_TRIGGER_LEFT: "TRIGGER_LEFT", JOY_AXIS_TRIGGER_RIGHT: "TRIGGER_RIGHT"
}
const MOUSE_BUTTON_NAMES: Dictionary = {
	MOUSE_BUTTON_LEFT: "LEFT", MOUSE_BUTTON_RIGHT: "RIGHT", MOUSE_BUTTON_MIDDLE: "MIDDLE",
	MOUSE_BUTTON_WHEEL_UP: "WHEEL_UP", MOUSE_BUTTON_WHEEL_DOWN: "WHEEL_DOWN",
	MOUSE_BUTTON_WHEEL_LEFT: "WHEEL_LEFT", MOUSE_BUTTON_WHEEL_RIGHT: "WHEEL_RIGHT",
	MOUSE_BUTTON_XBUTTON1: "XBUTTON1", MOUSE_BUTTON_XBUTTON2: "XBUTTON2"
}


## Row id as used by the editor's tables. Keys are ints (joypad, keyboard, mouse) or action names (VR)
static func row_id(dict_name: String, key: Variant, sub: int) -> String:
	return "%s:%s:%d" % [dict_name, key, sub]


static func hits_for_event(event: InputEvent) -> Array[Dictionary]:
	var hits: Array[Dictionary] = []
	if event is InputEventJoypadButton:
		hits.append(_hit(row_id("buttons", event.button_index, -1), event.pressed,
			"Joypad button %d %s" % [event.button_index, JOY_BUTTON_NAMES.get(event.button_index, "")], event.device))
	elif event is InputEventJoypadMotion:
		var axis: int = event.axis
		var value: float = event.axis_value
		if axis == JOY_AXIS_TRIGGER_LEFT or axis == JOY_AXIS_TRIGGER_RIGHT:
			hits.append(_hit(row_id("triggers", axis, -1), value > TRIGGER_DEADZONE,
				"Trigger %d %s" % [axis, JOY_AXIS_NAMES.get(axis, "")], event.device))
		else:
			var axis_name: String = "Axis %d %s" % [axis, JOY_AXIS_NAMES.get(axis, "")]
			hits.append(_hit(row_id("axes", axis, 0), value < -STICK_DEADZONE, axis_name + " −", event.device))
			hits.append(_hit(row_id("axes", axis, 1), value > STICK_DEADZONE, axis_name + " +", event.device))
	elif event is InputEventKey and not event.echo:
		var keycode: int = GaisKeyboardIconTheme.get_display_keycode(event)
		hits.append(_hit(row_id("keys", keycode, -1), event.pressed,
			"Key %s (%d)" % [OS.get_keycode_string(keycode), keycode], -1))
	elif event is InputEventMouseButton:
		hits.append(_hit(row_id("mouse_buttons", event.button_index, -1), event.pressed,
			"Mouse button %d %s" % [event.button_index, MOUSE_BUTTON_NAMES.get(event.button_index, "")], -1))
	return hits


## VR button or trigger of the XR tracker of one hand (side "left" / "right")
static func hits_for_xr_button(theme: GaisVRIconTheme, action: String, side: String, pressed: bool) -> Array[Dictionary]:
	var key: String = GaisVRIconTheme.resolve_input_name(theme.get(side + "_inputs"), action)
	return [_hit(row_id(side + "_inputs", key if key != "" else action, -1), pressed,
		"%s hand: %s" % [side.capitalize(), action], -1)] as Array[Dictionary]


## VR stick / trackpad of one hand: one hit per direction row
static func hits_for_xr_vector(action: String, side: String, value: Vector2) -> Array[Dictionary]:
	var base: String = GaisVRIconTheme.ALIASES.get(action, action)
	var text: String = "%s hand: %s (%.2f, %.2f)" % [side.capitalize(), action, value.x, value.y]
	var axes: String = side + "_axes"
	return [
		_hit(row_id(axes, base + "_x", 0), value.x < -STICK_DEADZONE, text, -1),
		_hit(row_id(axes, base + "_x", 1), value.x > STICK_DEADZONE, text, -1),
		_hit(row_id(axes, base + "_y", 0), value.y < -STICK_DEADZONE, text, -1),
		_hit(row_id(axes, base + "_y", 1), value.y > STICK_DEADZONE, text, -1),
	] as Array[Dictionary]


static func _hit(id: String, active: bool, text: String, device: int) -> Dictionary:
	return {"id": id, "active": active, "text": text, "device": device}
