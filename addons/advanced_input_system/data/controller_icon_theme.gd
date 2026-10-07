@tool 
extends InputIconTheme
class_name ControllerIconTheme

@export_category("Tools")
@export_tool_button("1. Analyze Folder", "Zoom") var btn_analyze = _analyze_folder
@export_tool_button("2. Apply & Save Prefixes/Styles", "ActionUpdate") var btn_apply = _apply_to_resource
@export_tool_button("3. Generate Style Maps", "Script") var btn_gen_styles = _generate_style_maps
@export_tool_button("4. Clear Style Maps", "Clear") var btn_clear = _clear_style_maps
@export_tool_button("5. Bake Prefixes to Strings", "MoveUp") var btn_bake = _bake_prefixes
@export_tool_button("6. Extract Prefixes from Strings", "MoveDown") var btn_extract = _extract_prefixes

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
	JOY_BUTTON_DPAD_RIGHT: "dpad_right"
}
@export var button_styles: Dictionary[JoyButton, Array] = {
	JOY_BUTTON_A: [] as Array[int], JOY_BUTTON_B: [] as Array[int], JOY_BUTTON_X: [] as Array[int], JOY_BUTTON_Y: [] as Array[int],
	JOY_BUTTON_BACK: [] as Array[int], JOY_BUTTON_GUIDE: [] as Array[int], JOY_BUTTON_START: [] as Array[int],
	JOY_BUTTON_LEFT_STICK: [] as Array[int], JOY_BUTTON_RIGHT_STICK: [] as Array[int],
	JOY_BUTTON_LEFT_SHOULDER: [] as Array[int], JOY_BUTTON_RIGHT_SHOULDER: [] as Array[int],
	JOY_BUTTON_DPAD_UP: [] as Array[int], JOY_BUTTON_DPAD_DOWN: [] as Array[int], 
	JOY_BUTTON_DPAD_LEFT: [] as Array[int], JOY_BUTTON_DPAD_RIGHT: [] as Array[int]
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
	if button_prefix == "" and dominant_prefix != "": button_prefix = dominant_prefix; changes_made = true
	if axis_prefix == "" and dominant_prefix != "": axis_prefix = dominant_prefix; changes_made = true
	if trigger_prefix == "" and dominant_prefix != "": trigger_prefix = dominant_prefix; changes_made = true
		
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
	
	print("\n   [ BUTTONS ]")
	var new_btn_styles = _generate_basic_map(buttons, button_prefix, svgs)
	button_styles.assign(new_btn_styles)
		
	print("\n   [ AXES ]")
	var new_axis_styles: Dictionary[JoyAxis, Array] = {}
	var count_axis = 0
	for key in axes:
		var mapping: Array[int] = []
		if axes[key].size() >= 2:
			var val_neg: String = axes[key][0]
			var val_pos: String = axes[key][1]
			var found_neg: Array[String] = []
			var found_pos: Array[String] = []
			var any_found_neg: bool = false
			var any_found_pos: bool = false
			
			for i in range(styles.size()):
				var has_neg = false; var has_pos = false
				if val_neg != "":
					var expected_neg = axis_prefix + val_neg + styles[i] + data_type
					if svgs.has(expected_neg): has_neg = true; found_neg.append('"' + expected_neg + '"'); any_found_neg = true
				if val_pos != "":
					var expected_pos = axis_prefix + val_pos + styles[i] + data_type
					if svgs.has(expected_pos): has_pos = true; found_pos.append('"' + expected_pos + '"'); any_found_pos = true
						
				mapping.append(i if has_neg else -1)
				mapping.append(i if has_pos else -1)
				
			if val_neg != "":
				if not any_found_neg: print("   ⚠️ WARNING: No file found for '", val_neg, "'")
				else: print("   - '", val_neg, "' -> ", ", ".join(found_neg))
			if val_pos != "":
				if not any_found_pos: print("   ⚠️ WARNING: No file found for '", val_pos, "'")
				else: print("   - '", val_pos, "' -> ", ", ".join(found_pos))
					
		new_axis_styles[key] = mapping
		count_axis += 1
	axis_styles = new_axis_styles
		
	print("\n   [ TRIGGERS ]")
	var new_trigger_styles = _generate_basic_map(triggers, trigger_prefix, svgs)
	trigger_styles.assign(new_trigger_styles)
		
	ResourceSaver.save(self, self.resource_path)
	notify_property_list_changed()
	print("\n🏆 SUCCESS: Style Maps Generated successfully!")
	print("=======================================================\n")

func _clear_style_maps() -> void:
	print("\n=======================================================")
	print("🧹 4. CLEARING STYLE MAPS...")
	print("=======================================================")
	
	var new_btn: Dictionary[JoyButton, Array] = {}
	for key in buttons.keys(): new_btn[key] = [] as Array[int]
	button_styles = new_btn
	
	var new_axis: Dictionary[JoyAxis, Array] = {}
	for key in axes.keys(): new_axis[key] = [] as Array[int]
	axis_styles = new_axis
	
	var new_trig: Dictionary[JoyAxis, Array] = {}
	for key in triggers.keys(): new_trig[key] = [] as Array[int]
	trigger_styles = new_trig
	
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
	
	var old_btn_pref = button_prefix
	button_prefix = _shared_bake_prefix(buttons, button_prefix, "Buttons")
	if old_btn_pref != "" and button_prefix == "": changes_made = true
		
	var old_axis_pref = axis_prefix
	axis_prefix = _shared_bake_prefix(axes, axis_prefix, "Axes")
	if old_axis_pref != "" and axis_prefix == "": changes_made = true
		
	var old_trig_pref = trigger_prefix
	trigger_prefix = _shared_bake_prefix(triggers, trigger_prefix, "Triggers")
	if old_trig_pref != "" and trigger_prefix == "": changes_made = true
		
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
	
	var b_pref = _shared_extract_prefix(buttons, "Buttons")
	if b_pref != "": button_prefix += b_pref; changes_made = true
		
	var a_pref = _shared_extract_prefix(axes, "Axes")
	if a_pref != "": axis_prefix += a_pref; changes_made = true
		
	var t_pref = _shared_extract_prefix(triggers, "Triggers")
	if t_pref != "": trigger_prefix += t_pref; changes_made = true
		
	if changes_made:
		ResourceSaver.save(self, self.resource_path)
		notify_property_list_changed()
		print("🏆 SUCCESS: Prefixes extracted and appended successfully!")
	else:
		print("   ℹ️ No common prefixes with '_' found to extract.")
	print("=======================================================\n")
	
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
			
	return unknown_icon
