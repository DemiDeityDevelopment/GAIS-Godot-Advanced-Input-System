class_name GaisEventMatch
extends RefCounted

## How GaisLocalPlayers matches an input event against a player's own bindings (without the
## InputMap): strength per binding and keys for the binding index.


## -1 = not this binding, otherwise the raw strength (0 = released / below the deadzone, up to 1).
## The device of a joypad binding is ignored: the event already comes from the player's own
## controller (GaisLocalPlayers), and a binding saved with "device 0" must also work for a
## player whose controller has another id.
static func binding_strength(binding: InputEvent, event: InputEvent, deadzone: float) -> float:
	if binding is InputEventJoypadButton and event is InputEventJoypadButton:
		if binding.button_index == JOY_BUTTON_INVALID or binding.button_index != event.button_index:
			return -1.0
		return 1.0 if event.pressed else 0.0
	if binding is InputEventJoypadMotion and event is InputEventJoypadMotion:
		if binding.axis != event.axis:
			return -1.0
		var same_direction: bool = signf(binding.axis_value) == signf(event.axis_value)
		var value: float = absf(event.axis_value)
		return clampf(value, 0.0, 1.0) if same_direction and value >= deadzone else 0.0
	if binding is InputEventKey and event is InputEventKey:
		var matches: bool = false
		if binding.physical_keycode != KEY_NONE:
			matches = binding.physical_keycode == event.physical_keycode
		elif binding.keycode != KEY_NONE:
			matches = binding.keycode == event.keycode
		if not matches:
			return -1.0
		return 1.0 if event.pressed else 0.0
	if binding is InputEventMouseButton and event is InputEventMouseButton:
		if binding.button_index != event.button_index:
			return -1.0
		return 1.0 if event.pressed else 0.0
	return -1.0


## Separates several inputs bound to the same action (stick + D-pad, two keys, ...)
static func source_key(event: InputEvent) -> String:
	if event is InputEventJoypadButton:
		return "b%d" % event.button_index
	if event is InputEventJoypadMotion:
		return "a%d" % event.axis
	if event is InputEventMouseButton:
		return "m%d" % event.button_index
	if event is InputEventKey:
		return "k%d" % (event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode)
	return event.get_class()


## Key of the binding index ("b0" button, "a1" axis, "m1" mouse, "kp87"/"kc87" key)
static func binding_index_key(binding: InputEvent) -> String:
	if binding is InputEventJoypadButton:
		return "b%d" % binding.button_index
	if binding is InputEventJoypadMotion:
		return "a%d" % binding.axis
	if binding is InputEventMouseButton:
		return "m%d" % binding.button_index
	if binding is InputEventKey:
		if binding.physical_keycode != KEY_NONE:
			return "kp%d" % binding.physical_keycode
		if binding.keycode != KEY_NONE:
			return "kc%d" % binding.keycode
	return ""


## Index keys an event can match (a key event: physical and layout keycode)
static func event_index_keys(event: InputEvent) -> Array[String]:
	if event is InputEventKey:
		return ["kp%d" % event.physical_keycode, "kc%d" % event.keycode]
	var keys: Array[String] = []
	var index_key: String = binding_index_key(event)
	if index_key != "":
		keys.append(index_key)
	return keys
