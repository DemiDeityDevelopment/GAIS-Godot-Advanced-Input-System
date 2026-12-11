@tool 
extends GaisInputIconTheme
class_name GaisControllerIconTheme

# ==============================================================================
# --- BUTTON MAPPING ---
# ==============================================================================
@export_category("Button")
@export var button_prefix: String = ""
@export var buttons: Dictionary[JoyButton, String] = {
	JOY_BUTTON_A: "button_a", JOY_BUTTON_B: "button_b", JOY_BUTTON_X: "button_x", 
	JOY_BUTTON_Y: "button_y", JOY_BUTTON_BACK: "button_view", JOY_BUTTON_GUIDE: "guide",
	JOY_BUTTON_START: "button_menu", JOY_BUTTON_LEFT_STICK: "stick_l_press", 
	JOY_BUTTON_RIGHT_STICK: "stick_r_press", JOY_BUTTON_LEFT_SHOULDER: "lb", 
	JOY_BUTTON_RIGHT_SHOULDER: "rb", JOY_BUTTON_DPAD_UP: "dpad_up", 
	JOY_BUTTON_DPAD_DOWN: "dpad_down", JOY_BUTTON_DPAD_LEFT: "dpad_left", 
	JOY_BUTTON_DPAD_RIGHT: "dpad_right",
	# Extra buttons (not every controller has them, empty = no icon)
	JOY_BUTTON_MISC1: "", JOY_BUTTON_PADDLE1: "", JOY_BUTTON_PADDLE2: "",
	JOY_BUTTON_PADDLE3: "", JOY_BUTTON_PADDLE4: "", JOY_BUTTON_TOUCHPAD: "",
	JOY_BUTTON_MISC2: "", JOY_BUTTON_MISC3: "", JOY_BUTTON_MISC4: "",
	JOY_BUTTON_MISC5: "", JOY_BUTTON_MISC6: ""
}
@export var button_styles: Dictionary[JoyButton, Array] = {
	JOY_BUTTON_A: [] as Array[int], JOY_BUTTON_B: [] as Array[int], JOY_BUTTON_X: [] as Array[int], JOY_BUTTON_Y: [] as Array[int],
	JOY_BUTTON_BACK: [] as Array[int], JOY_BUTTON_GUIDE: [] as Array[int], JOY_BUTTON_START: [] as Array[int],
	JOY_BUTTON_LEFT_STICK: [] as Array[int], JOY_BUTTON_RIGHT_STICK: [] as Array[int],
	JOY_BUTTON_LEFT_SHOULDER: [] as Array[int], JOY_BUTTON_RIGHT_SHOULDER: [] as Array[int],
	JOY_BUTTON_DPAD_UP: [] as Array[int], JOY_BUTTON_DPAD_DOWN: [] as Array[int], 
	JOY_BUTTON_DPAD_LEFT: [] as Array[int], JOY_BUTTON_DPAD_RIGHT: [] as Array[int],
	JOY_BUTTON_MISC1: [] as Array[int], JOY_BUTTON_PADDLE1: [] as Array[int], JOY_BUTTON_PADDLE2: [] as Array[int],
	JOY_BUTTON_PADDLE3: [] as Array[int], JOY_BUTTON_PADDLE4: [] as Array[int], JOY_BUTTON_TOUCHPAD: [] as Array[int],
	JOY_BUTTON_MISC2: [] as Array[int], JOY_BUTTON_MISC3: [] as Array[int], JOY_BUTTON_MISC4: [] as Array[int],
	JOY_BUTTON_MISC5: [] as Array[int], JOY_BUTTON_MISC6: [] as Array[int]
}

# ==============================================================================
# --- AXIS MAPPING (STICKS) ---
# ==============================================================================
@export_category("Axis Sticks")
@export var axis_prefix: String = ""
@export var axes: Dictionary[JoyAxis, PackedStringArray] = {
	JOY_AXIS_LEFT_X: PackedStringArray(["stick_l_left", "stick_l_right"]), 
	JOY_AXIS_LEFT_Y: PackedStringArray(["stick_l_up", "stick_l_down"]), 
	JOY_AXIS_RIGHT_X: PackedStringArray(["stick_r_left", "stick_r_right"]),
	JOY_AXIS_RIGHT_Y: PackedStringArray(["stick_r_up", "stick_r_down"])
}
@export var axis_styles: Dictionary[JoyAxis, Array] = {
	JOY_AXIS_LEFT_X: [] as Array[int], JOY_AXIS_LEFT_Y: [] as Array[int],
	JOY_AXIS_RIGHT_X: [] as Array[int], JOY_AXIS_RIGHT_Y: [] as Array[int]
}

# ==============================================================================
# --- AXIS MAPPING (TRIGGERS) ---
# ==============================================================================
@export_category("Axis Triggers")
@export var trigger_prefix: String = ""
@export var triggers: Dictionary[JoyAxis, String] = {
	JOY_AXIS_TRIGGER_LEFT: "lt", JOY_AXIS_TRIGGER_RIGHT: "rt"
}
@export var trigger_styles: Dictionary[JoyAxis, Array] = {
	JOY_AXIS_TRIGGER_LEFT: [] as Array[int], JOY_AXIS_TRIGGER_RIGHT: [] as Array[int]
}

# ==============================================================================
# --- RUNTIME LOOKUP (INGAME) ---
# ==============================================================================

func get_button_path_by_name(button_index: JoyButton, style_name: String, fallback: bool = true) -> String:
	var style_idx: int = styles.find(style_name)
	if style_idx == -1 and not fallback: return get_unknown_path(-1)
	return get_button_path(button_index, style_idx, fallback)

func get_button_path(button_index: JoyButton, request_style: int, fallback: bool = true) -> String:
	if buttons.has(button_index) and buttons[button_index] != "":
		var resolved = _resolve_style_index(button_styles.get(button_index, []), request_style, fallback)
		if resolved != -1: return get_full_path(buttons[button_index], resolved, button_prefix)
	return get_unknown_path(request_style)

func get_axis_path_by_name(axis_index: JoyAxis, axis_value: float, style_name: String, fallback: bool = true) -> String:
	var style_idx: int = styles.find(style_name)
	if style_idx == -1 and not fallback: return get_unknown_path(-1)
	return get_axis_path(axis_index, axis_value, style_idx, fallback)

func get_axis_path(axis_index: JoyAxis, axis_value: float, request_style: int, fallback: bool = true) -> String:
	if axes.has(axis_index) and axes[axis_index].size() >= 2:
		var is_positive: bool = axis_value > 0
		var arr_idx: int = 1 if is_positive else 0
		var icon_name: String = axes[axis_index][arr_idx]
		
		if icon_name != "":
			var allowed: Array = axis_styles.get(axis_index, [])
			if allowed.is_empty(): return get_unknown_path(request_style)
				
			var start_idx: int = 1 if is_positive else 0
			var resolved: int = -1
			var direct_map_idx: int = (request_style * 2) + start_idx
			
			if request_style >= 0 and direct_map_idx < allowed.size():
				if allowed[direct_map_idx] != -1: resolved = request_style
					
			if resolved == -1 and fallback:
				for i in range(start_idx, allowed.size(), 2):
					if allowed[i] != -1:
						resolved = allowed[i]
						break
						
			if resolved != -1: return get_full_path(icon_name, resolved, axis_prefix)
			
	elif triggers.has(axis_index) and triggers[axis_index] != "":
		var resolved = _resolve_style_index(trigger_styles.get(axis_index, []), request_style, fallback)
		if resolved != -1: return get_full_path(triggers[axis_index], resolved, trigger_prefix)
			
	return get_unknown_path(request_style)

func get_readable_name(event: InputEvent) -> String:
	if event is InputEventJoypadButton:
		if buttons.has(event.button_index):
			return _format_raw_name(buttons[event.button_index], button_prefix)
			
	elif event is InputEventJoypadMotion:
		if axes.has(event.axis) and axes[event.axis].size() >= 2:
			var arr_idx = 1 if event.axis_value > 0 else 0
			return _format_raw_name(axes[event.axis][arr_idx], axis_prefix)
		elif triggers.has(event.axis):
			return _format_raw_name(triggers[event.axis], trigger_prefix)
			
	return ""
