@tool 
extends GaisInputIconTheme
class_name GaisKeyboardIconTheme

# ==============================================================================
# --- KEYBOARD MAPPING ---
# ==============================================================================
@export_category("Keyboard Mapping")
@export var key_prefix: String = "keyboard_"
@export var keys: Dictionary[Key, String] = {
	# --- Base, Navigation & Modifiers ---
	KEY_NONE: "question", KEY_UNKNOWN: "question", KEY_SPECIAL: "question",
	KEY_UP: "arrow_up", KEY_DOWN: "arrow_down", KEY_LEFT: "arrow_left", KEY_RIGHT: "arrow_right",
	KEY_SPACE: "space", KEY_ENTER: "enter", KEY_KP_ENTER: "numpad_enter", KEY_ESCAPE: "escape",
	KEY_SHIFT: "shift", KEY_CTRL: "ctrl", KEY_ALT: "alt", KEY_TAB: "tab", KEY_BACKTAB: "question",
	KEY_BACKSPACE: "backspace", KEY_DELETE: "delete", KEY_INSERT: "insert",
	KEY_CAPSLOCK: "capslock", KEY_NUMLOCK: "numlock", KEY_SCROLLLOCK: "scroll_lock", KEY_PAUSE: "pause",
	KEY_PRINT: "printscreen", KEY_META: "win", KEY_MENU: "question", KEY_HYPER: "question",
	KEY_HOME: "home", KEY_END: "end", KEY_PAGEUP: "page_up", KEY_PAGEDOWN: "page_down",
	KEY_SYSREQ: "question", KEY_CLEAR: "question", KEY_HELP: "question",

	# --- F-Keys ---
	KEY_F1: "f1", KEY_F2: "f2", KEY_F3: "f3", KEY_F4: "f4",
	KEY_F5: "f5", KEY_F6: "f6", KEY_F7: "f7", KEY_F8: "f8",
	KEY_F9: "f9", KEY_F10: "f10", KEY_F11: "f11", KEY_F12: "f12",
	KEY_F13: "question", KEY_F14: "question", KEY_F15: "question", KEY_F16: "question",
	KEY_F17: "question", KEY_F18: "question", KEY_F19: "question", KEY_F20: "question",
	KEY_F21: "question", KEY_F22: "question", KEY_F23: "question", KEY_F24: "question",
	KEY_F25: "question", KEY_F26: "question", KEY_F27: "question", KEY_F28: "question",
	KEY_F29: "question", KEY_F30: "question", KEY_F31: "question", KEY_F32: "question",
	KEY_F33: "question", KEY_F34: "question", KEY_F35: "question",

	# --- Numbers ---
	KEY_0: "0", KEY_KP_0: "0", KEY_1: "1", KEY_KP_1: "1",
	KEY_2: "2", KEY_KP_2: "2", KEY_3: "3", KEY_KP_3: "3",
	KEY_4: "4", KEY_KP_4: "4", KEY_5: "5", KEY_KP_5: "5",
	KEY_6: "6", KEY_KP_6: "6", KEY_7: "7", KEY_KP_7: "7",
	KEY_8: "8", KEY_KP_8: "8", KEY_9: "9", KEY_KP_9: "9",

	# --- Alphabet ---
	KEY_A: "a", KEY_B: "b", KEY_C: "c", KEY_D: "d", KEY_E: "e",
	KEY_F: "f", KEY_G: "g", KEY_H: "h", KEY_I: "i", KEY_J: "j",
	KEY_K: "k", KEY_L: "l", KEY_M: "m", KEY_N: "n", KEY_O: "o",
	KEY_P: "p", KEY_Q: "q", KEY_R: "r", KEY_S: "s", KEY_T: "t",
	KEY_U: "u", KEY_V: "v", KEY_W: "w", KEY_X: "x", KEY_Y: "y", KEY_Z: "z",

	# --- Symbols & Punctuation ---
	KEY_MINUS: "minus", KEY_KP_SUBTRACT: "minus",
	KEY_EQUAL: "equals",
	KEY_PLUS: "plus", KEY_KP_ADD: "numpad_plus",
	KEY_COMMA: "comma",
	KEY_PERIOD: "period", KEY_KP_PERIOD: "period",
	KEY_SLASH: "slash_forward", KEY_KP_DIVIDE: "slash_forward",
	KEY_BACKSLASH: "slash_back",
	KEY_SEMICOLON: "semicolon",
	KEY_APOSTROPHE: "apostrophe",
	KEY_QUOTELEFT: "tilde",
	KEY_BRACKETLEFT: "bracket_open",
	KEY_BRACKETRIGHT: "bracket_close",
	KEY_LESS: "bracket_less",
	KEY_GREATER: "bracket_greater",
	KEY_ASCIITILDE: "tilde",
	KEY_QUESTION: "question",
	KEY_EXCLAM: "exclamation",
	KEY_COLON: "colon",
	KEY_ASTERISK: "asterisk", KEY_KP_MULTIPLY: "asterisk",
	KEY_QUOTEDBL: "quote", KEY_NUMBERSIGN: "question", KEY_DOLLAR: "question",
	KEY_PERCENT: "question", KEY_AMPERSAND: "question", KEY_PARENLEFT: "question",
	KEY_PARENRIGHT: "question", KEY_AT: "question", KEY_ASCIICIRCUM: "caret",
	KEY_UNDERSCORE: "underscore", KEY_BRACELEFT: "question", KEY_BAR: "question",
	KEY_BRACERIGHT: "question", KEY_YEN: "question", KEY_SECTION: "question",

	# --- Media, Launch & Mac/JIS ---
	KEY_BACK: "question", KEY_FORWARD: "question", KEY_STOP: "question", KEY_REFRESH: "question",
	KEY_VOLUMEDOWN: "question", KEY_VOLUMEMUTE: "question", KEY_VOLUMEUP: "question",
	KEY_MEDIAPLAY: "question", KEY_MEDIASTOP: "question", KEY_MEDIAPREVIOUS: "question",
	KEY_MEDIANEXT: "question", KEY_MEDIARECORD: "question", KEY_HOMEPAGE: "question",
	KEY_FAVORITES: "question", KEY_SEARCH: "question", KEY_STANDBY: "question", KEY_OPENURL: "question",
	KEY_LAUNCHMAIL: "question", KEY_LAUNCHMEDIA: "question",
	KEY_LAUNCH0: "question", KEY_LAUNCH1: "question", KEY_LAUNCH2: "question", KEY_LAUNCH3: "question",
	KEY_LAUNCH4: "question", KEY_LAUNCH5: "question", KEY_LAUNCH6: "question", KEY_LAUNCH7: "question",
	KEY_LAUNCH8: "question", KEY_LAUNCH9: "question", KEY_LAUNCHA: "question", KEY_LAUNCHB: "question",
	KEY_LAUNCHC: "question", KEY_LAUNCHD: "question", KEY_LAUNCHE: "question", KEY_LAUNCHF: "question",
	KEY_GLOBE: "question", KEY_KEYBOARD: "question", KEY_JIS_EISU: "question", KEY_JIS_KANA: "question"
}

@export var key_styles: Dictionary[Key, Array] = {
	# --- Base, Navigation & Modifiers ---
	KEY_NONE: [] as Array[int], KEY_UNKNOWN: [] as Array[int], KEY_SPECIAL: [] as Array[int],
	KEY_UP: [] as Array[int], KEY_DOWN: [] as Array[int], KEY_LEFT: [] as Array[int], KEY_RIGHT: [] as Array[int],
	KEY_SPACE: [] as Array[int], KEY_ENTER: [] as Array[int], KEY_KP_ENTER: [] as Array[int], KEY_ESCAPE: [] as Array[int],
	KEY_SHIFT: [] as Array[int], KEY_CTRL: [] as Array[int], KEY_ALT: [] as Array[int], KEY_TAB: [] as Array[int], KEY_BACKTAB: [] as Array[int],
	KEY_BACKSPACE: [] as Array[int], KEY_DELETE: [] as Array[int], KEY_INSERT: [] as Array[int],
	KEY_CAPSLOCK: [] as Array[int], KEY_NUMLOCK: [] as Array[int], KEY_SCROLLLOCK: [] as Array[int], KEY_PAUSE: [] as Array[int],
	KEY_PRINT: [] as Array[int], KEY_META: [] as Array[int], KEY_MENU: [] as Array[int], KEY_HYPER: [] as Array[int],
	KEY_HOME: [] as Array[int], KEY_END: [] as Array[int], KEY_PAGEUP: [] as Array[int], KEY_PAGEDOWN: [] as Array[int],
	KEY_SYSREQ: [] as Array[int], KEY_CLEAR: [] as Array[int], KEY_HELP: [] as Array[int],

	# --- F-Keys ---
	KEY_F1: [] as Array[int], KEY_F2: [] as Array[int], KEY_F3: [] as Array[int], KEY_F4: [] as Array[int],
	KEY_F5: [] as Array[int], KEY_F6: [] as Array[int], KEY_F7: [] as Array[int], KEY_F8: [] as Array[int],
	KEY_F9: [] as Array[int], KEY_F10: [] as Array[int], KEY_F11: [] as Array[int], KEY_F12: [] as Array[int],
	KEY_F13: [] as Array[int], KEY_F14: [] as Array[int], KEY_F15: [] as Array[int], KEY_F16: [] as Array[int],
	KEY_F17: [] as Array[int], KEY_F18: [] as Array[int], KEY_F19: [] as Array[int], KEY_F20: [] as Array[int],
	KEY_F21: [] as Array[int], KEY_F22: [] as Array[int], KEY_F23: [] as Array[int], KEY_F24: [] as Array[int],
	KEY_F25: [] as Array[int], KEY_F26: [] as Array[int], KEY_F27: [] as Array[int], KEY_F28: [] as Array[int],
	KEY_F29: [] as Array[int], KEY_F30: [] as Array[int], KEY_F31: [] as Array[int], KEY_F32: [] as Array[int],
	KEY_F33: [] as Array[int], KEY_F34: [] as Array[int], KEY_F35: [] as Array[int],

	# --- Numbers ---
	KEY_0: [] as Array[int], KEY_KP_0: [] as Array[int], KEY_1: [] as Array[int], KEY_KP_1: [] as Array[int],
	KEY_2: [] as Array[int], KEY_KP_2: [] as Array[int], KEY_3: [] as Array[int], KEY_KP_3: [] as Array[int],
	KEY_4: [] as Array[int], KEY_KP_4: [] as Array[int], KEY_5: [] as Array[int], KEY_KP_5: [] as Array[int],
	KEY_6: [] as Array[int], KEY_KP_6: [] as Array[int], KEY_7: [] as Array[int], KEY_KP_7: [] as Array[int],
	KEY_8: [] as Array[int], KEY_KP_8: [] as Array[int], KEY_9: [] as Array[int], KEY_KP_9: [] as Array[int],

	# --- Alphabet ---
	KEY_A: [] as Array[int], KEY_B: [] as Array[int], KEY_C: [] as Array[int], KEY_D: [] as Array[int], KEY_E: [] as Array[int],
	KEY_F: [] as Array[int], KEY_G: [] as Array[int], KEY_H: [] as Array[int], KEY_I: [] as Array[int], KEY_J: [] as Array[int],
	KEY_K: [] as Array[int], KEY_L: [] as Array[int], KEY_M: [] as Array[int], KEY_N: [] as Array[int], KEY_O: [] as Array[int],
	KEY_P: [] as Array[int], KEY_Q: [] as Array[int], KEY_R: [] as Array[int], KEY_S: [] as Array[int], KEY_T: [] as Array[int],
	KEY_U: [] as Array[int], KEY_V: [] as Array[int], KEY_W: [] as Array[int], KEY_X: [] as Array[int], KEY_Y: [] as Array[int], KEY_Z: [] as Array[int],

	# --- Symbols & Punctuation ---
	KEY_MINUS: [] as Array[int], KEY_KP_SUBTRACT: [] as Array[int],
	KEY_EQUAL: [] as Array[int],
	KEY_PLUS: [] as Array[int], KEY_KP_ADD: [] as Array[int],
	KEY_COMMA: [] as Array[int],
	KEY_PERIOD: [] as Array[int], KEY_KP_PERIOD: [] as Array[int],
	KEY_SLASH: [] as Array[int], KEY_KP_DIVIDE: [] as Array[int],
	KEY_BACKSLASH: [] as Array[int],
	KEY_SEMICOLON: [] as Array[int],
	KEY_APOSTROPHE: [] as Array[int],
	KEY_QUOTELEFT: [] as Array[int],
	KEY_BRACKETLEFT: [] as Array[int],
	KEY_BRACKETRIGHT: [] as Array[int],
	KEY_LESS: [] as Array[int],
	KEY_GREATER: [] as Array[int],
	KEY_ASCIITILDE: [] as Array[int],
	KEY_QUESTION: [] as Array[int],
	KEY_EXCLAM: [] as Array[int],
	KEY_COLON: [] as Array[int],
	KEY_ASTERISK: [] as Array[int], KEY_KP_MULTIPLY: [] as Array[int],
	KEY_QUOTEDBL: [] as Array[int], KEY_NUMBERSIGN: [] as Array[int], KEY_DOLLAR: [] as Array[int],
	KEY_PERCENT: [] as Array[int], KEY_AMPERSAND: [] as Array[int], KEY_PARENLEFT: [] as Array[int],
	KEY_PARENRIGHT: [] as Array[int], KEY_AT: [] as Array[int], KEY_ASCIICIRCUM: [] as Array[int],
	KEY_UNDERSCORE: [] as Array[int], KEY_BRACELEFT: [] as Array[int], KEY_BAR: [] as Array[int],
	KEY_BRACERIGHT: [] as Array[int], KEY_YEN: [] as Array[int], KEY_SECTION: [] as Array[int],

	# --- Media, Launch & Mac/JIS ---
	KEY_BACK: [] as Array[int], KEY_FORWARD: [] as Array[int], KEY_STOP: [] as Array[int], KEY_REFRESH: [] as Array[int],
	KEY_VOLUMEDOWN: [] as Array[int], KEY_VOLUMEMUTE: [] as Array[int], KEY_VOLUMEUP: [] as Array[int],
	KEY_MEDIAPLAY: [] as Array[int], KEY_MEDIASTOP: [] as Array[int], KEY_MEDIAPREVIOUS: [] as Array[int],
	KEY_MEDIANEXT: [] as Array[int], KEY_MEDIARECORD: [] as Array[int], KEY_HOMEPAGE: [] as Array[int],
	KEY_FAVORITES: [] as Array[int], KEY_SEARCH: [] as Array[int], KEY_STANDBY: [] as Array[int], KEY_OPENURL: [] as Array[int],
	KEY_LAUNCHMAIL: [] as Array[int], KEY_LAUNCHMEDIA: [] as Array[int],
	KEY_LAUNCH0: [] as Array[int], KEY_LAUNCH1: [] as Array[int], KEY_LAUNCH2: [] as Array[int], KEY_LAUNCH3: [] as Array[int],
	KEY_LAUNCH4: [] as Array[int], KEY_LAUNCH5: [] as Array[int], KEY_LAUNCH6: [] as Array[int], KEY_LAUNCH7: [] as Array[int],
	KEY_LAUNCH8: [] as Array[int], KEY_LAUNCH9: [] as Array[int], KEY_LAUNCHA: [] as Array[int], KEY_LAUNCHB: [] as Array[int],
	KEY_LAUNCHC: [] as Array[int], KEY_LAUNCHD: [] as Array[int], KEY_LAUNCHE: [] as Array[int], KEY_LAUNCHF: [] as Array[int],
	KEY_GLOBE: [] as Array[int], KEY_KEYBOARD: [] as Array[int], KEY_JIS_EISU: [] as Array[int], KEY_JIS_KANA: [] as Array[int]
}

# ==============================================================================
# --- MOUSE MAPPING ---
# ==============================================================================
@export_category("Mouse Mapping")
@export var mouse_prefix: String = "mouse_"
@export var mouse_buttons: Dictionary[MouseButton, String] = {
	MOUSE_BUTTON_LEFT: "left",
	MOUSE_BUTTON_RIGHT: "right",
	MOUSE_BUTTON_MIDDLE: "scroll",
	MOUSE_BUTTON_WHEEL_UP: "scroll_up",
	MOUSE_BUTTON_WHEEL_DOWN: "scroll_down",
	MOUSE_BUTTON_WHEEL_LEFT: "horizontal",
	MOUSE_BUTTON_WHEEL_RIGHT: "horizontal",
	MOUSE_BUTTON_XBUTTON1: "side_back",
	MOUSE_BUTTON_XBUTTON2: "side_forward"
}

@export var mouse_styles: Dictionary[MouseButton, Array] = {
	MOUSE_BUTTON_LEFT: [] as Array[int], MOUSE_BUTTON_RIGHT: [] as Array[int],
	MOUSE_BUTTON_MIDDLE: [] as Array[int], MOUSE_BUTTON_WHEEL_UP: [] as Array[int],
	MOUSE_BUTTON_WHEEL_DOWN: [] as Array[int],  MOUSE_BUTTON_WHEEL_LEFT: [] as Array[int],
	MOUSE_BUTTON_WHEEL_RIGHT: [] as Array[int], MOUSE_BUTTON_XBUTTON1: [] as Array[int],
	MOUSE_BUTTON_XBUTTON2: [] as Array[int]
}

# ==============================================================================
# --- RUNTIME LOOKUP (INGAME) ---
# ==============================================================================

func get_key_path_by_name(keycode: Key, style_name: String, fallback: bool = true) -> String:
	var style_idx: int = styles.find(style_name)
	if style_idx == -1 and not fallback: return get_unknown_path(-1)
	return get_key_path(keycode, style_idx, fallback)

func get_key_path(keycode: Key, request_style: int, fallback: bool = true) -> String:
	if keys.has(keycode) and keys[keycode] != "":
		var resolved = _resolve_style_index(key_styles.get(keycode, []), request_style, fallback)
		if resolved != -1: return get_full_path(keys[keycode], resolved, key_prefix)
	return get_unknown_path(request_style)


func get_mouse_button_path_by_name(button_index: MouseButton, style_name: String, fallback: bool = true) -> String:
	var style_idx: int = styles.find(style_name)
	if style_idx == -1 and not fallback: return get_unknown_path(-1)
	return get_mouse_button_path(button_index, style_idx, fallback)

func get_mouse_button_path(button_index: MouseButton, request_style: int, fallback: bool = true) -> String:
	if mouse_buttons.has(button_index) and mouse_buttons[button_index] != "":
		var resolved = _resolve_style_index(mouse_styles.get(button_index, []), request_style, fallback)
		if resolved != -1: return get_full_path(mouse_buttons[button_index], resolved, mouse_prefix)
	return get_unknown_path(request_style)


## Returns the keycode that is really printed on the player's key.
## physical_keycode is always the US position (QWERTY). On QWERTZ, however, the
## physical Y position has a Z. So it is translated into the current layout via the OS.
## Events without physical_keycode (e.g. the display events of the virtual keyboard)
## use their keycode directly.
static func get_display_keycode(event: InputEventKey) -> int:
	if event == null:
		return KEY_NONE
	if event.physical_keycode != KEY_NONE:
		# The headless display server (tests, dedicated servers) has no keyboard layout
		if DisplayServer.get_name() == "headless":
			return event.physical_keycode
		var layout_key: int = DisplayServer.keyboard_get_keycode_from_physical(event.physical_keycode)
		if layout_key != KEY_NONE:
			return layout_key
		return event.physical_keycode
	return event.keycode


func get_readable_name(event: InputEvent) -> String:
	if event is InputEventKey:
		var key_to_check: int = get_display_keycode(event)
		# "question" is only a placeholder icon (e.g. for $ or %), not a name:
		# then the GaisDeviceManager returns the real name from the OS.
		if keys.has(key_to_check) and keys[key_to_check] != "question":
			return _format_raw_name(keys[key_to_check], key_prefix)
			
	elif event is InputEventMouseButton:
		if mouse_buttons.has(event.button_index):
			return _format_raw_name(mouse_buttons[event.button_index], mouse_prefix)
			
	return ""
