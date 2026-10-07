extends VisualKeyboardBase
class_name VisualKeyboardMain

# ==============================================================================
# --- LAYOUT AUSWAHL ---
# ==============================================================================
enum LayoutVariant {
	AUTO,   # Auto
	QWERTY, # US / Standard
	QWERTZ, # German
	AZERTY  # Franz
}


@export_category("Layout Selection")
@export var selected_layout: LayoutVariant = LayoutVariant.AUTO

@export var debug_layout: bool = false
# ==============================================================================
# --- LAYOUT DICTIONARIES (Als Konstanten) ---
# ==============================================================================

const MAIN_LAYOUT_QWERTY: Dictionary = {
	-1: [KEY_ESCAPE, KEY_NONE, KEY_NONE, KEY_F1, KEY_F2, KEY_F3, KEY_F4, KEY_NONE, KEY_F5, KEY_F6, KEY_F7, KEY_F8, KEY_NONE, KEY_F9, KEY_F10, KEY_F11, KEY_F12],
	0:  [KEY_QUOTELEFT, KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0, KEY_MINUS, KEY_EQUAL, KEY_BACKSPACE],
	1:  [KEY_TAB, KEY_Q, KEY_W, KEY_E, KEY_R, KEY_T, KEY_Y, KEY_U, KEY_I, KEY_O, KEY_P, KEY_BRACKETLEFT, KEY_BRACKETRIGHT, KEY_ENTER],
	2:  [KEY_CAPSLOCK, KEY_A, KEY_S, KEY_D, KEY_F, KEY_G, KEY_H, KEY_J, KEY_K, KEY_L, KEY_SEMICOLON, KEY_APOSTROPHE, KEY_BACKSLASH, KEY_ENTER],
	3:  [KEY_SHIFT, KEY_LESS, KEY_Z, KEY_X, KEY_C, KEY_V, KEY_B, KEY_N, KEY_M, KEY_COMMA, KEY_PERIOD, KEY_SLASH, KEY_SHIFT],
	4:  [KEY_CTRL, KEY_META, KEY_ALT, KEY_SPACE, KEY_ALT, KEY_MENU, KEY_CTRL]
}

const MAIN_LAYOUT_QWERTZ: Dictionary = {
	-1: [KEY_ESCAPE, KEY_NONE, KEY_NONE, KEY_F1, KEY_F2, KEY_F3, KEY_F4, KEY_NONE, KEY_F5, KEY_F6, KEY_F7, KEY_F8, KEY_NONE, KEY_F9, KEY_F10, KEY_F11, KEY_F12],
	0:  [KEY_ASCIITILDE, KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0, KEY_MINUS, KEY_EQUAL, KEY_BACKSPACE],
	1:  [KEY_TAB, KEY_Q, KEY_W, KEY_E, KEY_R, KEY_T, KEY_Z, KEY_U, KEY_I, KEY_O, KEY_P, KEY_BRACKETLEFT, KEY_BRACKETRIGHT, KEY_ENTER],
	2:  [KEY_CAPSLOCK, KEY_A, KEY_S, KEY_D, KEY_F, KEY_G, KEY_H, KEY_J, KEY_K, KEY_L, KEY_SEMICOLON, KEY_APOSTROPHE, KEY_BACKSLASH, KEY_ENTER],
	3:  [KEY_SHIFT, KEY_LESS, KEY_Y, KEY_X, KEY_C, KEY_V, KEY_B, KEY_N, KEY_M, KEY_COMMA, KEY_PERIOD, KEY_SLASH, KEY_SHIFT],
	4:  [KEY_CTRL, KEY_META, KEY_ALT, KEY_SPACE, KEY_ALT, KEY_MENU, KEY_CTRL]
}

const MAIN_LAYOUT_AZERTY: Dictionary = {
	-1: [KEY_ESCAPE, KEY_NONE, KEY_NONE, KEY_F1, KEY_F2, KEY_F3, KEY_F4, KEY_NONE, KEY_F5, KEY_F6, KEY_F7, KEY_F8, KEY_NONE, KEY_F9, KEY_F10, KEY_F11, KEY_F12],
	0:  [KEY_QUOTELEFT, KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0, KEY_MINUS, KEY_EQUAL, KEY_BACKSPACE],
	1:  [KEY_TAB, KEY_A, KEY_Z, KEY_E, KEY_R, KEY_T, KEY_Y, KEY_U, KEY_I, KEY_O, KEY_P, KEY_BRACKETLEFT, KEY_BRACKETRIGHT, KEY_ENTER],
	2:  [KEY_CAPSLOCK, KEY_Q, KEY_S, KEY_D, KEY_F, KEY_G, KEY_H, KEY_J, KEY_K, KEY_L, KEY_M, KEY_APOSTROPHE, KEY_BACKSLASH, KEY_ENTER],
	3:  [KEY_SHIFT, KEY_LESS, KEY_W, KEY_X, KEY_C, KEY_V, KEY_B, KEY_N, KEY_COMMA, KEY_SEMICOLON, KEY_COLON, KEY_EXCLAM, KEY_SHIFT],
	4:  [KEY_CTRL, KEY_META, KEY_ALT, KEY_SPACE, KEY_ALT, KEY_MENU, KEY_CTRL]
}

func _ready() -> void:
	super._ready() 
	#_build_block()

# ==============================================================================
# --- AUTO-DETECT LOGIK ---
# ==============================================================================
func _detect_system_layout() -> LayoutVariant:
	# Fragt das Betriebssystem, welches logische Zeichen auf den Hardware-Tasten Q und Z liegt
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

# ==============================================================================
# --- DER BUILDER ---
# ==============================================================================
func _build_block() -> void:
	for child in get_children(): child.queue_free()
		
	var current_y: float = margin_top 
	var max_x: float = margin_left
	
	var real_enter_btn: PromptKeyButton = null
	var dummy_enter_btn: Control = null
	
	# Bestimme das aktive Layout
	var active_layout_enum: LayoutVariant = selected_layout
	if active_layout_enum == LayoutVariant.AUTO:
		active_layout_enum = _detect_system_layout()
		
	var raw_layout: Dictionary
	match active_layout_enum:
		LayoutVariant.QWERTZ: raw_layout = MAIN_LAYOUT_QWERTZ
		LayoutVariant.AZERTY: raw_layout = MAIN_LAYOUT_AZERTY
		_: raw_layout = MAIN_LAYOUT_QWERTY # Default Fallback
	
	# ==========================================================================
	# HIER IST DER FILTER: Wendet show_top_row_keys aus der Base-Class an!
	# ==========================================================================
	var active_layout = _prepare_layout(raw_layout)
	
	
	for row_index: int in active_layout.keys():
		if row_index == -1 and not show_function_row: continue
		if row_index == 0 and show_function_row: current_y += function_row_gap
			
		var current_x: float = margin_left
		var keys_in_row: Array = active_layout[row_index]
		
		for i in range(keys_in_row.size()):
			var key_enum: Key = keys_in_row[i] as Key
			var weight: float = key_weights.get(key_enum, 1.0)
			var height: float = 1.0
			var is_prompt_type: bool = true
			
			if row_index == 1 and key_enum == KEY_ENTER:
				is_prompt_type = false 
			elif row_index == 2 and key_enum == KEY_ENTER:
				weight = 1.25 
				height = 2.0 # <--- ZURÜCK AUF 2 VOLLE ZEILEN!
			elif row_index == 3 and key_enum == KEY_SHIFT and i > 0:
				weight = 2.75 
			
			var pixel_w: float = (weight * base_key_size) + ((weight - 1.0) * gap.x)
			var pixel_h: float = (height * base_key_size) + ((height - 1.0) * gap.y)
			var pixel_y: float = current_y
			
			var btn_w: float = pixel_w
			
			# ======================================================================
			# DAS PERFEKTE PUZZLE (Keine Überlappung)
			# ======================================================================
			
			# 1. Der Stamm (Zeile 2) schiebt sich in voller 2-Zeilen-Größe nach oben
			if row_index == 2 and key_enum == KEY_ENTER:
				pixel_y -= (base_key_size + gap.y) 
			
			# 2. Der Dummy (Zeile 1) schrumpft auf die Breite der überstehenden linken Lippe!
			if row_index == 1 and key_enum == KEY_ENTER:
				var stem_w: float = (1.25 * base_key_size) + ((1.25 - 1.0) * gap.x)
				btn_w = pixel_w - stem_w
			
			if key_enum == KEY_NONE:
				current_x += pixel_w + gap.x
				continue
				
			var physical_key_enum: Key = MAIN_LAYOUT_QWERTY[row_index][i] as Key
			
			# Wir übergeben dem Ersteller jetzt `btn_w` statt `pixel_w`
			var btn = _create_button(physical_key_enum, key_enum, Vector2(current_x, pixel_y), Vector2(btn_w, pixel_h), is_prompt_type, self)
			
			if key_enum == KEY_ENTER:
				if row_index == 1: dummy_enter_btn = btn
				elif row_index == 2:
					real_enter_btn = btn as PromptKeyButton
					btn.z_index = 1 
			
			# current_x rechnet trotzdem mit der vollen Breite weiter, 
			# damit die Max-Ausdehnung des Panels fehlerfrei bleibt!
			current_x += pixel_w + gap.x
			
		if current_x > max_x: max_x = current_x
		current_y += base_key_size + gap.y
		
	if is_instance_valid(real_enter_btn) and is_instance_valid(dummy_enter_btn):
		# ======================================================================
		# 1. ZUERST Ecken abflachen (damit die Overrides erstellt werden)
		# ======================================================================
		_flatten_corners(dummy_enter_btn, false, true, true, false)
		_flatten_corners(real_enter_btn, true, false, false, false)

		# ======================================================================
		# 2. Speichere die abgeflachten "normal" Styles in Variablen
		# ======================================================================
		var real_flat_normal = real_enter_btn.get_theme_stylebox("normal")
		var dummy_flat_normal = dummy_enter_btn.get_theme_stylebox("normal")

		# ======================================================================
		# 3. SIGNALE VERBINDEN (Nutzt jetzt die gespeicherten flachen Styles!)
		# ======================================================================
		# Hover Sync
		dummy_enter_btn.mouse_entered.connect(func(): if is_instance_valid(real_enter_btn): real_enter_btn.add_theme_stylebox_override("normal", real_enter_btn.get_theme_stylebox("hover")))
		dummy_enter_btn.mouse_exited.connect(func(): if is_instance_valid(real_enter_btn): real_enter_btn.add_theme_stylebox_override("normal", real_flat_normal)) # <--- GEÄNDERT
		
		real_enter_btn.mouse_entered.connect(func(): if is_instance_valid(dummy_enter_btn): dummy_enter_btn.add_theme_stylebox_override("normal", dummy_enter_btn.get_theme_stylebox("hover")))
		real_enter_btn.mouse_exited.connect(func(): if is_instance_valid(dummy_enter_btn): dummy_enter_btn.add_theme_stylebox_override("normal", dummy_flat_normal)) # <--- GEÄNDERT
		
		
	_resize_container(max_x - gap.x + margin_right, current_y - gap.y + margin_bottom)
	_finalize_build()

# ==============================================================================
# --- STYLEBOX HELFER ---
# ==============================================================================
func _flatten_corners(btn: Control, flat_tl: bool, flat_tr: bool, flat_br: bool, flat_bl: bool) -> void:
	# Wir bearbeiten alle 4 wichtigen visuellen Zustände des Buttons
	var states = ["normal", "hover", "pressed", "focus"]
	
	for state in states:
		# Holt die StyleBox (aus dem Theme oder von existierenden Overrides)
		var sb = btn.get_theme_stylebox(state)
		
		if sb and sb is StyleBoxFlat:
			# duplicate() ist extrem wichtig, damit diese Änderung nur diese eine Taste betrifft!
			var new_sb = sb.duplicate() as StyleBoxFlat
			
			if flat_tl: new_sb.corner_radius_top_left = 0
			if flat_tr: new_sb.corner_radius_top_right = 0
			if flat_br: new_sb.corner_radius_bottom_right = 0
			if flat_bl: new_sb.corner_radius_bottom_left = 0
			
			# Überschreibt den Style des Buttons mit unserer neuen, eckigen Version
			btn.add_theme_stylebox_override(state, new_sb)
