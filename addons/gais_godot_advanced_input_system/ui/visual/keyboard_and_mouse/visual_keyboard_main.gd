extends GaisVisualKeyboardBase
class_name GaisVisualKeyboardMain

# ==============================================================================
# --- LAYOUT SELECTION ---
# ==============================================================================
enum LayoutVariant {
	AUTO,   ## Player's OS layout: every key shows the character the OS reports for it (any layout)
	QWERTY, ## US
	QWERTZ, ## German
	AZERTY  ## French
}


@export_category("Layout Selection")
@export var selected_layout: LayoutVariant = LayoutVariant.AUTO

@export var debug_layout: bool = false
# ==============================================================================
# --- LAYOUT DICTIONARIES (as constants) ---
# ==============================================================================

const MAIN_LAYOUT_QWERTY: Dictionary = {
	-1: [KEY_ESCAPE, KEY_NONE, KEY_NONE, KEY_F1, KEY_F2, KEY_F3, KEY_F4, KEY_NONE, KEY_F5, KEY_F6, KEY_F7, KEY_F8, KEY_NONE, KEY_F9, KEY_F10, KEY_F11, KEY_F12],
	0:  [KEY_QUOTELEFT, KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0, KEY_MINUS, KEY_EQUAL, KEY_BACKSPACE],
	1:  [KEY_TAB, KEY_Q, KEY_W, KEY_E, KEY_R, KEY_T, KEY_Y, KEY_U, KEY_I, KEY_O, KEY_P, KEY_BRACKETLEFT, KEY_BRACKETRIGHT, KEY_ENTER],
	2:  [KEY_CAPSLOCK, KEY_A, KEY_S, KEY_D, KEY_F, KEY_G, KEY_H, KEY_J, KEY_K, KEY_L, KEY_SEMICOLON, KEY_APOSTROPHE, KEY_BACKSLASH, KEY_ENTER],
	3:  [KEY_SHIFT, KEY_LESS, KEY_Z, KEY_X, KEY_C, KEY_V, KEY_B, KEY_N, KEY_M, KEY_COMMA, KEY_PERIOD, KEY_SLASH, KEY_SHIFT],
	4:  [KEY_CTRL, KEY_META, KEY_ALT, KEY_SPACE, KEY_ALT, KEY_MENU, KEY_CTRL]
}

# Keys without a Key constant use their Unicode code point (that is the keycode Godot reports):
# ß = 223, ´ = 180, Ü = 220, Ö = 214, Ä = 196, ² = 178, É = 201, È = 200, Ç = 199, À = 192, Ù = 217
const MAIN_LAYOUT_QWERTZ: Dictionary = {
	-1: [KEY_ESCAPE, KEY_NONE, KEY_NONE, KEY_F1, KEY_F2, KEY_F3, KEY_F4, KEY_NONE, KEY_F5, KEY_F6, KEY_F7, KEY_F8, KEY_NONE, KEY_F9, KEY_F10, KEY_F11, KEY_F12],
	0:  [KEY_ASCIICIRCUM, KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0, 223, 180, KEY_BACKSPACE],
	1:  [KEY_TAB, KEY_Q, KEY_W, KEY_E, KEY_R, KEY_T, KEY_Z, KEY_U, KEY_I, KEY_O, KEY_P, 220, KEY_PLUS, KEY_ENTER],
	2:  [KEY_CAPSLOCK, KEY_A, KEY_S, KEY_D, KEY_F, KEY_G, KEY_H, KEY_J, KEY_K, KEY_L, 214, 196, KEY_NUMBERSIGN, KEY_ENTER],
	3:  [KEY_SHIFT, KEY_LESS, KEY_Y, KEY_X, KEY_C, KEY_V, KEY_B, KEY_N, KEY_M, KEY_COMMA, KEY_PERIOD, KEY_MINUS, KEY_SHIFT],
	4:  [KEY_CTRL, KEY_META, KEY_ALT, KEY_SPACE, KEY_ALT, KEY_MENU, KEY_CTRL]
}

const MAIN_LAYOUT_AZERTY: Dictionary = {
	-1: [KEY_ESCAPE, KEY_NONE, KEY_NONE, KEY_F1, KEY_F2, KEY_F3, KEY_F4, KEY_NONE, KEY_F5, KEY_F6, KEY_F7, KEY_F8, KEY_NONE, KEY_F9, KEY_F10, KEY_F11, KEY_F12],
	0:  [178, KEY_AMPERSAND, 201, KEY_QUOTEDBL, KEY_APOSTROPHE, KEY_PARENLEFT, KEY_MINUS, 200, KEY_UNDERSCORE, 199, 192, KEY_PARENRIGHT, KEY_EQUAL, KEY_BACKSPACE],
	1:  [KEY_TAB, KEY_A, KEY_Z, KEY_E, KEY_R, KEY_T, KEY_Y, KEY_U, KEY_I, KEY_O, KEY_P, KEY_ASCIICIRCUM, KEY_DOLLAR, KEY_ENTER],
	2:  [KEY_CAPSLOCK, KEY_Q, KEY_S, KEY_D, KEY_F, KEY_G, KEY_H, KEY_J, KEY_K, KEY_L, KEY_M, 217, KEY_ASTERISK, KEY_ENTER],
	3:  [KEY_SHIFT, KEY_LESS, KEY_W, KEY_X, KEY_C, KEY_V, KEY_B, KEY_N, KEY_COMMA, KEY_SEMICOLON, KEY_COLON, KEY_EXCLAM, KEY_SHIFT],
	4:  [KEY_CTRL, KEY_META, KEY_ALT, KEY_SPACE, KEY_ALT, KEY_MENU, KEY_CTRL]
}

func _ready() -> void:
	super._ready() 
	#_build_block()

# ==============================================================================
# --- AUTO-DETECT LOGIC ---
# ==============================================================================
func _detect_system_layout() -> LayoutVariant:
	if DisplayServer.get_name() == "headless":
		return LayoutVariant.QWERTY
	# Ask the OS which logical character sits on the hardware keys Q and Z
	var q_mapped = DisplayServer.keyboard_get_keycode_from_physical(KEY_Q)
	var z_mapped = DisplayServer.keyboard_get_keycode_from_physical(KEY_Z)
	
	if q_mapped == KEY_A:
		if debug_layout:
			print("⌨️ Auto-Detect: AZERTY!")
		return LayoutVariant.AZERTY
	elif z_mapped == KEY_Y:
		if debug_layout:
			print("⌨️ Auto-Detect: QWERTZ!")
		return LayoutVariant.QWERTZ
	else:
		if debug_layout:
			print("⌨️ Auto-Detect: QWERTY!")
		return LayoutVariant.QWERTY

## Character keys of the US layout translated by the OS into the player's layout.
## Keys the OS cannot translate keep the value from the fallback table.
func _layout_from_os(fallback: Dictionary) -> Dictionary:
	if DisplayServer.get_name() == "headless":
		return fallback
	var result: Dictionary = {}
	for row_index: int in MAIN_LAYOUT_QWERTY:
		var row: Array = []
		var physical_row: Array = MAIN_LAYOUT_QWERTY[row_index]
		for i: int in physical_row.size():
			var physical_key: int = physical_row[i]
			var key: int = fallback[row_index][i]
			# Only character keys (special keys like Shift or F1 have the KEY_SPECIAL bit)
			if physical_key != KEY_NONE and (physical_key & KEY_SPECIAL) == 0:
				var os_key: int = DisplayServer.keyboard_get_keycode_from_physical(physical_key)
				if os_key != KEY_NONE:
					key = os_key
			row.append(key)
		result[row_index] = row
	return result

# ==============================================================================
# --- THE BUILDER ---
# ==============================================================================
func _build_block() -> void:
	for child in get_children(): child.queue_free()
		
	var current_y: float = margin_top 
	var max_x: float = margin_left
	
	var real_enter_btn: GaisPromptKeyButton = null
	var dummy_enter_btn: Control = null
	
	# Determine the active layout
	var active_layout_enum: LayoutVariant = selected_layout
	if active_layout_enum == LayoutVariant.AUTO:
		active_layout_enum = _detect_system_layout()
		
	var raw_layout: Dictionary
	match active_layout_enum:
		LayoutVariant.QWERTZ: raw_layout = MAIN_LAYOUT_QWERTZ
		LayoutVariant.AZERTY: raw_layout = MAIN_LAYOUT_AZERTY
		_: raw_layout = MAIN_LAYOUT_QWERTY # Default Fallback
	# AUTO: ask the OS for every key, so any layout (Swiss, Nordic, Spanish, ...) shows its real characters
	if selected_layout == LayoutVariant.AUTO:
		raw_layout = _layout_from_os(raw_layout)
	
	# ==========================================================================
	# Filter: applies show_top_row_keys from the base class
	# ==========================================================================
	var active_layout = _prepare_layout(raw_layout)
	
	
	for row_index: int in active_layout.keys():
		if row_index == -1 and not show_function_row: continue
		if row_index == 0 and show_function_row: current_y += function_row_gap
			
		var current_x: float = margin_left
		var keys_in_row: Array = active_layout[row_index]
		
		for i in range(keys_in_row.size()):
			var key_enum: Key = keys_in_row[i] as Key
			# Width comes from the physical key, so layouts with other characters keep the same shape
			var weight: float = key_weights.get(MAIN_LAYOUT_QWERTY[row_index][i] as Key, 1.0)
			var height: float = 1.0
			var is_prompt_type: bool = true
			
			if row_index == 1 and key_enum == KEY_ENTER:
				is_prompt_type = false 
			elif row_index == 2 and key_enum == KEY_ENTER:
				weight = 1.25 
				height = 2.0 # two full rows
			elif row_index == 3 and key_enum == KEY_SHIFT and i > 0:
				weight = 2.75 
			
			var pixel_w: float = (weight * base_key_size) + ((weight - 1.0) * gap.x)
			var pixel_h: float = (height * base_key_size) + ((height - 1.0) * gap.y)
			var pixel_y: float = current_y
			
			var btn_w: float = pixel_w
			
			# ======================================================================
			# Enter key puzzle (no overlap)
			# ======================================================================
			
			# 1. The stem (row 2) moves up at the full size of two rows
			if row_index == 2 and key_enum == KEY_ENTER:
				pixel_y -= (base_key_size + gap.y) 
			
			# 2. The dummy (row 1) shrinks to the width of the protruding left lip
			if row_index == 1 and key_enum == KEY_ENTER:
				var stem_w: float = (1.25 * base_key_size) + ((1.25 - 1.0) * gap.x)
				btn_w = pixel_w - stem_w
			
			if key_enum == KEY_NONE:
				current_x += pixel_w + gap.x
				continue
				
			var physical_key_enum: Key = MAIN_LAYOUT_QWERTY[row_index][i] as Key
			
			# Pass btn_w instead of pixel_w to the builder
			# Duplicate modifier keys: first occurrence in the row = left, second = right
			var key_location: KeyLocation = KEY_LOCATION_UNSPECIFIED
			if physical_key_enum in [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META]:
				var first_index: int = (MAIN_LAYOUT_QWERTY[row_index] as Array).find(physical_key_enum)
				key_location = KEY_LOCATION_LEFT if first_index == i else KEY_LOCATION_RIGHT
			
			var btn = _create_button(physical_key_enum, key_enum, Vector2(current_x, pixel_y), Vector2(btn_w, pixel_h), is_prompt_type, self, key_location)
			
			if key_enum == KEY_ENTER:
				if row_index == 1: dummy_enter_btn = btn
				elif row_index == 2:
					real_enter_btn = btn as GaisPromptKeyButton
					btn.z_index = 1 
			
			# current_x still advances by the full width,
			# so the panel's maximum size stays correct
			current_x += pixel_w + gap.x
			
		if current_x > max_x: max_x = current_x
		current_y += base_key_size + gap.y
		
	if is_instance_valid(real_enter_btn) and is_instance_valid(dummy_enter_btn):
		# ======================================================================
		# 1. FIRST flatten the corners (so the overrides are created)
		# ======================================================================
		_flatten_corners(dummy_enter_btn, false, true, true, false)
		_flatten_corners(real_enter_btn, true, false, false, false)

		# ======================================================================
		# 2. Store the flattened "normal" styles in variables
		# ======================================================================
		var real_flat_normal = real_enter_btn.get_theme_stylebox("normal")
		var dummy_flat_normal = dummy_enter_btn.get_theme_stylebox("normal")

		# ======================================================================
		# 3. CONNECT SIGNALS (uses the stored flat styles)
		# ======================================================================
		# Hover Sync
		dummy_enter_btn.mouse_entered.connect(func(): if is_instance_valid(real_enter_btn): real_enter_btn.add_theme_stylebox_override("normal", real_enter_btn.get_theme_stylebox("hover")))
		dummy_enter_btn.mouse_exited.connect(func(): if is_instance_valid(real_enter_btn): real_enter_btn.add_theme_stylebox_override("normal", real_flat_normal))
		
		real_enter_btn.mouse_entered.connect(func(): if is_instance_valid(dummy_enter_btn): dummy_enter_btn.add_theme_stylebox_override("normal", dummy_enter_btn.get_theme_stylebox("hover")))
		real_enter_btn.mouse_exited.connect(func(): if is_instance_valid(dummy_enter_btn): dummy_enter_btn.add_theme_stylebox_override("normal", dummy_flat_normal))
		
		
	_resize_container(max_x - gap.x + margin_right, current_y - gap.y + margin_bottom)
	_finalize_build()

# ==============================================================================
# --- STYLEBOX HELPERS ---
# ==============================================================================
func _flatten_corners(btn: Control, flat_tl: bool, flat_tr: bool, flat_br: bool, flat_bl: bool) -> void:
	# Edit all 4 important visual states of the button
	var states = ["normal", "hover", "pressed", "focus"]
	
	for state in states:
		# Get the StyleBox (from the theme or from existing overrides)
		var sb = btn.get_theme_stylebox(state)
		
		if sb and sb is StyleBoxFlat:
			# duplicate() is important so the change only affects this one key
			var new_sb = sb.duplicate() as StyleBoxFlat
			
			if flat_tl: new_sb.corner_radius_top_left = 0
			if flat_tr: new_sb.corner_radius_top_right = 0
			if flat_br: new_sb.corner_radius_bottom_right = 0
			if flat_bl: new_sb.corner_radius_bottom_left = 0
			
			# Override the button's style with the new square version
			btn.add_theme_stylebox_override(state, new_sb)
