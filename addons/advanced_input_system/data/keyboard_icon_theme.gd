@tool 
extends InputIconTheme
class_name KeyboardIconTheme

@export_category("Tools")
@export_tool_button("1. Analyze Folder", "Zoom") var btn_analyze = _analyze_folder
@export_tool_button("2. Apply & Save Prefixes/Styles", "ActionUpdate") var btn_apply = _apply_to_resource
@export_tool_button("3. Generate Style Maps", "Script") var btn_gen_styles = _generate_style_maps
@export_tool_button("4. Clear Style Maps", "Clear") var btn_clear = _clear_style_maps
@export_tool_button("5. Bake Prefixes to Strings", "MoveUp") var btn_bake = _bake_prefixes
@export_tool_button("6. Extract Prefixes from Strings", "MoveDown") var btn_extract = _extract_prefixes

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
	KEY_CAPSLOCK: "capslock", KEY_NUMLOCK: "numlock", KEY_SCROLLLOCK: "question", KEY_PAUSE: "question",
	KEY_PRINT: "printscreen", KEY_META: "win", KEY_MENU: "function", KEY_HYPER: "question",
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
	KEY_ASCIITILDE: "caret",
	KEY_QUESTION: "question",
	KEY_EXCLAM: "exclamation",
	KEY_COLON: "colon",
	KEY_ASTERISK: "asterisk", KEY_KP_MULTIPLY: "asterisk",
	KEY_QUOTEDBL: "question", KEY_NUMBERSIGN: "question", KEY_DOLLAR: "question",
	KEY_PERCENT: "question", KEY_AMPERSAND: "question", KEY_PARENLEFT: "question",
	KEY_PARENRIGHT: "question", KEY_AT: "question", KEY_ASCIICIRCUM: "question",
	KEY_UNDERSCORE: "question", KEY_BRACELEFT: "question", KEY_BAR: "question",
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
	MOUSE_BUTTON_XBUTTON1: "scroll_vertical",
	MOUSE_BUTTON_XBUTTON2: "scroll_vertical" 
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


# ==============================================================================
# --- AUTO GENERATOR TOOLS (EDITOR ONLY) ---
# ==============================================================================

func _apply_to_resource() -> void:
	if folder_path == "":
		printerr("ThemeBuilder: Please assign 'folder_path' first!")
		return
		
	var svgs := _get_all_svgs()
	var dominant_prefix = _get_dominant_prefix(svgs)
			
	print("\n⚙️ 2. APPLYING & SAVING CONFIGURATION...")
	_update_styles_from_folder(svgs, dominant_prefix)
	
	var changes_made := false
	if key_prefix == "" and dominant_prefix != "": key_prefix = dominant_prefix; changes_made = true
	if mouse_prefix == "" and dominant_prefix != "": mouse_prefix = dominant_prefix; changes_made = true
		
	if changes_made: print("   [+] Auto-Assigned Prefixes to: '", dominant_prefix, "'")
	ResourceSaver.save(self, self.resource_path)
	print("=======================================================")
	print("🏆 SUCCESS: Config updated and saved successfully!")
	print("=======================================================\n")


func _generate_style_maps() -> void:
	if folder_path == "":
		printerr("ThemeBuilder: Please assign 'folder_path' first!")
		return
		
	var svgs := _get_all_svgs()
	print("\n=======================================================")
	print("🎨 3. GENERATING STYLE MAPS...")
	print("=======================================================")
	
	print("\n   [ KEYBOARD KEYS ]")
	var new_key_styles: Dictionary[Key, Array] = {}
	var count_key = 0
	for k in keys:
		match k:
			KEY_UP: print("       --- Navigation & Special ---")
			KEY_F1: print("\n       --- F1-F12 ---")
			KEY_0: print("\n       --- Numbers 0-9 ---")
			KEY_A: print("\n       --- Letters A-Z ---")
			KEY_MINUS: print("\n       --- Symbols & Punctuation ---")
		
		var mapping: Array[int] = []
		var val: String = keys[k]
		var found_strings: Array[String] = []
		var any_found: bool = false
		
		if val != "":
			for i in range(styles.size()):
				var expected = key_prefix + val + styles[i] + data_type
				if svgs.has(expected):
					mapping.append(i)
					found_strings.append('"' + expected + '"')
					any_found = true
				else:
					mapping.append(-1)
					
			if not any_found: print("   ⚠️ WARNING: No file found for '", val, "'")
			else: print("   - '", val, "' -> ", ", ".join(found_strings))
				
		new_key_styles[k] = mapping
		count_key += 1
	key_styles = new_key_styles
		
	print("\n   [ MOUSE BUTTONS ]")
	var new_mouse_styles = _generate_basic_map(mouse_buttons, mouse_prefix, svgs)
	mouse_styles.assign(new_mouse_styles)
		
	ResourceSaver.save(self, self.resource_path)
	notify_property_list_changed()
	print("\n🏆 SUCCESS: Style Maps Generated successfully!")
	print("=======================================================\n")

func _clear_style_maps() -> void:
	print("\n=======================================================")
	print("🧹 4. CLEARING STYLE MAPS...")
	print("=======================================================")
	
	var new_key: Dictionary[Key, Array] = {}
	for k in keys.keys(): new_key[k] = [] as Array[int]
	key_styles = new_key
	
	var new_mouse: Dictionary[MouseButton, Array] = {}
	for k in mouse_buttons.keys(): new_mouse[k] = [] as Array[int]
	mouse_styles = new_mouse
	
	ResourceSaver.save(self, self.resource_path)
	notify_property_list_changed()
	print("🏆 SUCCESS: All Style Maps have been reset to empty []!")
	print("=======================================================\n")

# ==============================================================================
# --- PREFIX MANAGEMENT TOOLS (BAKE & EXTRACT) ---
# ==============================================================================

func _bake_prefixes() -> void:
	print("\n=======================================================")
	print("🍞 5. BAKING PREFIXES INTO STRINGS...")
	print("=======================================================")
	
	var changes_made := false
	
	var old_key_pref = key_prefix
	key_prefix = _shared_bake_prefix(keys, key_prefix, "Keyboard Keys")
	if old_key_pref != "" and key_prefix == "": changes_made = true
		
	var old_mouse_pref = mouse_prefix
	mouse_prefix = _shared_bake_prefix(mouse_buttons, mouse_prefix, "Mouse Buttons")
	if old_mouse_pref != "" and mouse_prefix == "": changes_made = true
			
	if changes_made:
		ResourceSaver.save(self, self.resource_path)
		notify_property_list_changed()
		print("🏆 SUCCESS: Valid prefixes baked and cleared!")
	else:
		print("   ℹ️ No valid prefixes found to bake.")
	print("=======================================================\n")


func _extract_prefixes() -> void:
	print("\n=======================================================")
	print("🧲 6. EXTRACTING PREFIXES FROM STRINGS...")
	print("=======================================================")
	
	var changes_made := false
	
	var k_pref = _shared_extract_prefix(keys, "Keyboard Keys")
	if k_pref != "": key_prefix += k_pref; changes_made = true
		
	var m_pref = _shared_extract_prefix(mouse_buttons, "Mouse Buttons")
	if m_pref != "": mouse_prefix += m_pref; changes_made = true
		
	if changes_made:
		ResourceSaver.save(self, self.resource_path)
		notify_property_list_changed()
		print("🏆 SUCCESS: Prefixes extracted and appended successfully!")
	else:
		print("   ℹ️ No common prefixes with '_' found to extract.")
	print("=======================================================\n")


func get_readable_name(event: InputEvent) -> String:
	if event is InputEventKey:
		var key_to_check: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		if keys.has(key_to_check):
			return _format_raw_name(keys[key_to_check], key_prefix)
			
	elif event is InputEventMouseButton:
		if mouse_buttons.has(event.button_index):
			return _format_raw_name(mouse_buttons[event.button_index], mouse_prefix)
			
	return unknown_icon
