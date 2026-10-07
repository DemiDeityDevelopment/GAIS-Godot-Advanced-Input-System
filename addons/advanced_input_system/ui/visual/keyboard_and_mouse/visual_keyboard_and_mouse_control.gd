extends Node
class_name VisualKeyboardAndMouseControl

# ==============================================================================
# --- KEYBOARD ---
# ==============================================================================
enum KeyboardSize {
	FULL_108,   # 100% mit Media-Tasten (Main, Nav, Numpad+Media)
	FULL_104,   # 100% Standard (Main, Nav, Numpad)
	TKL_87,     # Tenkeyless (Main, Nav - OHNE Numpad)
	COMPACT_60, # 60% (Nur Main - OHNE F-Tasten, Nav oder Numpad)
	MACRO_104,  # 100% + Makro-Leiste ganz links
	MACRO_108   # 100% + Makro-Leiste + Media-Tasten über Numpad
}

# --- GEÄNDERT: Mouse Enum ---
enum MouseType {
	NONE,          # Maus wird komplett ignoriert / versteckt
	STANDARD,      # 3 Tasten + Rad (Ohne Seitentasten)
	GAMER,         # 5 Tasten + Rad (Mit Seitentasten)
	GAMER_SWAPPED  # 5 Tasten + Rad (Versteckte Seitentasten vertauscht: X1 <-> X2)
}

@export_category("Hardware Setup")
@export var form_factor: KeyboardSize = KeyboardSize.FULL_104
@export var mouse_type: MouseType = MouseType.GAMER

@export_category("Action Highlight Groups")
## KEY: Gruppen-ID (int) -> VALUE: Array von Actions (als StringName!)
@export var actions_to_highlight: Dictionary[int, Array] = {
	0: [&"up", &"down", &"left", &"right"],
	1: [&"", &"", &"", &""],
	2: [&"", &"", &"", &""],
	3: [&"", &"", &"", &""],
	4: [&"", &"", &"", &""],
	5: [&"", &"", &"", &""],
	6: [&"", &"", &"", &""],
	7: [&"", &"", &"", &""],
	8: [&"", &"", &"", &""],
	9: [&"", &"", &"", &""]
}

## KEY: Gruppen-ID (int) -> VALUE: Die Rahmenfarbe für diese Gruppe
@export var highlight_colors: Dictionary[int, Color] = {
	0: Color(1.0, 0.8, 0.0, 1.0), # Goldgelb (Standard)
	1: Color(0.0, 0.8, 1.0, 1.0), # Cyan / Hellblau
	2: Color(0.2, 0.8, 0.2, 1.0), # Smaragdgrün
	3: Color(1.0, 0.3, 0.3, 1.0), # Signalrot
	4: Color(0.6, 0.2, 0.8, 1.0), # Lila
	5: Color(1.0, 0.5, 0.0, 1.0), # Orange
	6: Color(1.0, 0.2, 0.6, 1.0), # Pink
	7: Color(0.0, 1.0, 0.5, 1.0), # Frühlingsgrün
	8: Color(0.8, 0.8, 0.8, 1.0), # Silber / Hellgrau
	9: Color(0.3, 0.3, 1.0, 1.0)  # Tiefblau
}

## KEY: Gruppen-ID (int) -> VALUE: Transparenz der Linien (0.0 = Unsichtbar, 1.0 = Solide)
@export var highlight_alphas: Dictionary[int, float] = {
	0: 0.6, 1: 0.6, 2: 0.6, 3: 0.6, 4: 0.6,
	5: 0.6, 6: 0.6, 7: 0.6, 8: 0.6, 9: 0.6
}

## KEY: Gruppen-ID (int) -> VALUE: Der Text für das Label am Rand
@export var highlight_labels: Dictionary[int, String] = {
	0: "Movement",
	1: "", 2: "", 3: "", 4: "",
	5: "", 6: "", 7: "", 8: "", 9: ""
}

## KEY: Gruppen-ID (int) -> VALUE: 0 = Aus, >0 = Max gleichzeitig, -1 = Abwechselnd
@export var highlight_limits: Dictionary[int, int] = {
	0: -1, 1: -1, 2: -1, 3: -1, 4: -1,
	5: -1, 6: -1, 7: -1, 8: -1, 9: -1
}

@export_group("Cycle Settings")
@export var cycle_speed: float = 1.0 

@export_category("External Connectors")
## KEY: Gruppen-ID (int) -> VALUE: BoxContainer (Wo der Control-Button gespawnt wird)
@export var highlight_containers: Dictionary[int, BoxContainer] = {
	0: null, 1: null, 2: null, 3: null, 4: null,
	5: null, 6: null, 7: null, 8: null, 9: null
}

const ACTION_GROUP_PIN = preload("uid://bn36a2uaek78m")

@export_category("Block References")
@export var block_makro: VisualKeyboardBase
@export var block_main: VisualKeyboardBase
@export var block_nav: VisualKeyboardBase
@export var block_numpad: VisualKeyboardBase
@export var block_mouse: VisualMouseBase

@export_category("Debug Tools")
@export var debug_hardware_keys: bool = false

var _blocks_to_build: int = 0
var _blocks_finished: int = 0

var _grouped_highlight_panels: Dictionary = {} 
var _group_control_buttons: Dictionary = {} 
var _spawned_panels: Array[Panel] = [] 
var _cycle_timer: Timer
var _current_cycle_index: int = 0
var _line_overlay: Control 


func _ready() -> void:
	_line_overlay = Control.new()
	_line_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_line_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line_overlay.z_index = 10 
	_line_overlay.draw.connect(_draw_connection_lines)
	add_child(_line_overlay)
	
	_setup_and_build_keyboards()


func _process(_delta: float) -> void:
	if is_instance_valid(_line_overlay) and not _grouped_highlight_panels.is_empty():
		_line_overlay.queue_redraw()


func _setup_and_build_keyboards() -> void:
	if block_makro: block_makro.hide()
	if block_main: block_main.hide()
	if block_nav: block_nav.hide()
	if block_numpad: block_numpad.hide()
	if block_mouse: block_mouse.hide()

	var active_blocks: Array[Node] = []

	match form_factor:
		KeyboardSize.FULL_108:
			if block_main: active_blocks.append(block_main)
			if block_nav: active_blocks.append(block_nav)
			if block_numpad:
				block_numpad.show_top_row_keys = true
				active_blocks.append(block_numpad)
		KeyboardSize.FULL_104:
			if block_main: active_blocks.append(block_main)
			if block_nav: active_blocks.append(block_nav)
			if block_numpad:
				block_numpad.show_top_row_keys = false
				active_blocks.append(block_numpad)
		KeyboardSize.TKL_87:
			if block_main: active_blocks.append(block_main)
			if block_nav: active_blocks.append(block_nav)
		KeyboardSize.COMPACT_60:
			if block_main:
				block_main.show_function_row = false
				block_main.show_top_row_keys = false
				active_blocks.append(block_main)
		KeyboardSize.MACRO_104:
			if block_makro: active_blocks.append(block_makro)
			if block_main: active_blocks.append(block_main)
			if block_nav: active_blocks.append(block_nav)
			if block_numpad:
				block_numpad.show_top_row_keys = false
				active_blocks.append(block_numpad)
		KeyboardSize.MACRO_108:
			if block_makro: active_blocks.append(block_makro)
			if block_main: active_blocks.append(block_main)
			if block_nav: active_blocks.append(block_nav)
			if block_numpad:
				block_numpad.show_top_row_keys = true
				active_blocks.append(block_numpad)

	# --- GEÄNDERT: Maus Setup mit Swap-Logik ---
	if block_mouse and mouse_type != MouseType.NONE:
		block_mouse.hide_side_buttons = (mouse_type == MouseType.STANDARD)
		block_mouse.swap_thumb_buttons = (mouse_type == MouseType.GAMER_SWAPPED)
		active_blocks.append(block_mouse)

	_blocks_to_build = active_blocks.size()
	_blocks_finished = 0

	for block in active_blocks:
		block.show()
		block.layout_built.connect(_on_block_finished)
		block._build_block()


func _on_block_finished() -> void:
	_blocks_finished += 1
	if _blocks_finished >= _blocks_to_build:
		call_deferred("_apply_highlights")


# ==============================================================================
# --- MULTI-GRUPPEN HIGHLIGHT LOGIK ---
# ==============================================================================
func _apply_highlights() -> void:
	_grouped_highlight_panels.clear()
	
	# Alte Control-Buttons aus den Containern entfernen (Shared Ownership)
	for btn in _group_control_buttons.values():
		if is_instance_valid(btn) and btn.has_method("unregister_controller"):
			btn.unregister_controller(self)
	_group_control_buttons.clear()
	
	# Alte Rahmen sauber löschen
	for p in _spawned_panels:
		if is_instance_valid(p):
			p.queue_free()
	_spawned_panels.clear()
	
	for group_id in actions_to_highlight.keys():
		var limit = highlight_limits.get(group_id, 0)
		if limit == 0: continue 
		
		_grouped_highlight_panels[group_id] = {}
		var actions = actions_to_highlight[group_id]
		
		for action: StringName in actions:
			if action != &"":
				_grouped_highlight_panels[group_id][action] = []

		if highlight_containers.has(group_id):
			var container: BoxContainer = highlight_containers[group_id]
			if is_instance_valid(container):
				var expected_pin_name = "SharedPin_Group_%d" % group_id
				var pin = container.get_node_or_null(NodePath(expected_pin_name))
				
				if not is_instance_valid(pin):
					var color = highlight_colors.get(group_id, Color.WHITE)
					var label_text = highlight_labels.get(group_id, "Gruppe " + str(group_id))
					
					pin = ACTION_GROUP_PIN.instantiate()
					pin.name = expected_pin_name
					pin.setup(label_text, color)
					container.add_child(pin)
				
				if pin.has_method("register_controller"):
					pin.register_controller(self)
					
				_group_control_buttons[group_id] = pin

	var all_blocks = [block_makro, block_main, block_nav, block_numpad]
	if block_mouse and mouse_type != MouseType.NONE:
		all_blocks.append(block_mouse)

	for group_id in _grouped_highlight_panels.keys():
		var color = highlight_colors.get(group_id, Color.WHITE)
		
		for action: StringName in _grouped_highlight_panels[group_id].keys():
			if not InputMap.has_action(action): continue
			
			var physical_btn_groups: Dictionary = {}
			
			for block in all_blocks:
				if not is_instance_valid(block) or not block.visible: continue
				
				for key_enum in block.registered_buttons.keys():
					for btn in block.registered_buttons[key_enum]:
						if btn is PromptKeyButton:
							var is_match: bool = false
							var dict_key: String = ""
							
							if btn.input_event is InputEventKey:
								var btn_key: int = btn.input_event.physical_keycode
								dict_key = "key_" + str(btn_key)
								
								for bound_event in InputMap.action_get_events(action):
									if bound_event is InputEventKey:
										if bound_event.physical_keycode == btn_key or bound_event.keycode == btn_key:
											is_match = true
											break
											
							elif btn.input_event is InputEventMouseButton:
								var btn_idx: int = btn.input_event.button_index
								dict_key = "mouse_" + str(btn_idx)
								
								for bound_event in InputMap.action_get_events(action):
									if bound_event is InputEventMouseButton:
										if bound_event.button_index == btn_idx:
											is_match = true
											break
											
							if is_match and dict_key != "":
								var new_panels = _create_highlight_panels(btn, color)
								if not physical_btn_groups.has(dict_key):
									physical_btn_groups[dict_key] = [] as Array[Panel]
								physical_btn_groups[dict_key].append_array(new_panels)
			
			for panels_array in physical_btn_groups.values():
				_grouped_highlight_panels[group_id][action].append(panels_array)

	# 3. Limit-Logik
	var needs_timer: bool = false
	for group_id in _grouped_highlight_panels.keys():
		var limit = highlight_limits.get(group_id, 0)
		
		if limit > 0:
			for action in _grouped_highlight_panels[group_id].keys():
				var family_arrays: Array = _grouped_highlight_panels[group_id][action]
				var active_limit = min(limit, family_arrays.size())
				for i in range(active_limit):
					for p in family_arrays[i]:
						p.show()
					
		elif limit == -1:
			needs_timer = true

	if needs_timer:
		_setup_cycle_timer()
		_update_cycle_display()
	if debug_hardware_keys:
		_print_debug_hierarchy()


func _setup_cycle_timer() -> void:
	if _cycle_timer == null:
		_cycle_timer = Timer.new()
		add_child(_cycle_timer)
		_cycle_timer.timeout.connect(_update_cycle_display)
		
	_cycle_timer.wait_time = cycle_speed
	_cycle_timer.start()


func _update_cycle_display() -> void:
	for group_id in _grouped_highlight_panels.keys():
		var limit = highlight_limits.get(group_id, 0)
		if limit != -1: continue 
		
		for action in _grouped_highlight_panels[group_id].keys():
			var family_arrays: Array = _grouped_highlight_panels[group_id][action]
			if family_arrays.is_empty(): continue
				
			for family in family_arrays:
				for p in family:
					p.hide()
				
			var index_to_show = _current_cycle_index % family_arrays.size()
			for p in family_arrays[index_to_show]:
				p.show()
			
	_current_cycle_index += 1


# ==============================================================================
# --- DIE 3-BOX MAGIE (ENTER-TASTE) & MAUS-PANELS ---
# ==============================================================================
func _create_highlight_panels(btn: Control, color: Color) -> Array[Panel]:
	var panels: Array[Panel] = []
	var is_enter: bool = false
	var is_dummy: bool = false
	var is_mouse: bool = false

	if btn is PromptKeyButton:
		if btn.input_event is InputEventKey:
			if btn.input_event.physical_keycode == KEY_ENTER:
				is_enter = true
				var base_h = block_main.base_key_size if block_main else 48.0
				is_dummy = btn.size.y < (base_h * 1.5)
		elif btn.input_event is InputEventMouseButton:
			is_mouse = true

	if is_enter and is_dummy:
		var rect = _create_single_rect(color, 3, 0, 3, 3, 4, 0, 0, 4)
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		rect.hide()
		btn.add_child(rect)
		panels.append(rect)
		_spawned_panels.append(rect)

	elif is_enter and not is_dummy:
		var base_h = block_main.base_key_size if block_main else 48.0
		var rect_top = _create_single_rect(color, 0, 3, 3, 0, 0, 4, 0, 0)
		rect_top.set_anchors_preset(Control.PRESET_FULL_RECT)
		rect_top.offset_bottom = -(btn.size.y - base_h)
		rect_top.hide()
		btn.add_child(rect_top)
		panels.append(rect_top)
		_spawned_panels.append(rect_top)

		var rect_bottom = _create_single_rect(color, 3, 3, 0, 3, 0, 0, 4, 4)
		rect_bottom.set_anchors_preset(Control.PRESET_FULL_RECT)
		rect_bottom.offset_top = base_h - 3
		rect_bottom.hide()
		btn.add_child(rect_bottom)
		panels.append(rect_bottom)
		_spawned_panels.append(rect_bottom)

	elif is_mouse:
		var rect = _create_single_rect(color, 3, 3, 3, 3, 8, 8, 8, 8)
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		rect.hide()
		btn.add_child(rect)
		panels.append(rect)
		_spawned_panels.append(rect)

	else:
		var rect = _create_single_rect(color, 3, 3, 3, 3, 4, 4, 4, 4)
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		rect.hide()
		btn.add_child(rect)
		panels.append(rect)
		_spawned_panels.append(rect)

	return panels


func _create_single_rect(color: Color, b_left: int, b_right: int, b_top: int, b_bottom: int, c_tl: int, c_tr: int, c_br: int, c_bl: int) -> Panel:
	var rect := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color.TRANSPARENT
	sb.border_color = color
	sb.border_width_left = b_left
	sb.border_width_right = b_right
	sb.border_width_top = b_top
	sb.border_width_bottom = b_bottom
	sb.corner_radius_top_left = c_tl
	sb.corner_radius_top_right = c_tr
	sb.corner_radius_bottom_right = c_br
	sb.corner_radius_bottom_left = c_bl
	rect.add_theme_stylebox_override("panel", sb)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE 
	return rect

# ==============================================================================
# --- BLUEPRINT LINIEN ZEICHNEN ---
# ==============================================================================
func _draw_connection_lines() -> void:
	for group_id in _grouped_highlight_panels.keys():
		if not _group_control_buttons.has(group_id): continue
		
		var pin: Control = _group_control_buttons[group_id]
		if not is_instance_valid(pin) or not pin.is_inside_tree(): continue
		
		var color: Color = highlight_colors.get(group_id, Color.WHITE)
		color.a = highlight_alphas.get(group_id, 0.6)
		
		var pin_rect = Rect2(pin.global_position, pin.size)
		var pin_center = pin_rect.get_center()
		
		for action in _grouped_highlight_panels[group_id].keys():
			var family_arrays: Array = _grouped_highlight_panels[group_id][action]
			
			for family in family_arrays:
				var combined_rect = Rect2()
				var has_visible_panel = false
				
				for p: Panel in family:
					if is_instance_valid(p) and p.visible:
						var r = Rect2(p.global_position, p.size)
						if not has_visible_panel:
							combined_rect = r
							has_visible_panel = true
						else:
							combined_rect = combined_rect.merge(r)
				
				if has_visible_panel:
					var target_center = combined_rect.get_center()
					
					var start_global = _get_closest_edge_midpoint(pin_rect, target_center)
					var end_global = _get_closest_edge_midpoint(combined_rect, pin_center)
					
					var start_pos = start_global - _line_overlay.global_position
					var end_pos = end_global - _line_overlay.global_position
					
					_line_overlay.draw_line(start_pos, end_pos, color, 3.0, true)


func _get_closest_edge_midpoint(rect: Rect2, target: Vector2) -> Vector2:
	var center = rect.get_center()
	var half_size = rect.size / 2.0
	
	if half_size.x == 0 or half_size.y == 0:
		return center
		
	var rel = target - center
	var rel_norm = Vector2(rel.x / half_size.x, rel.y / half_size.y)
	
	if abs(rel_norm.x) > abs(rel_norm.y):
		if rel.x > 0:
			return Vector2(rect.end.x, center.y)
		else:
			return Vector2(rect.position.x, center.y)
	else:
		if rel.y > 0:
			return Vector2(center.x, rect.end.y)
		else:
			return Vector2(center.x, rect.position.y)


func _get_closest_point_on_rect(rect: Rect2, target: Vector2) -> Vector2:
	return Vector2(
		clampf(target.x, rect.position.x, rect.end.x),
		clampf(target.y, rect.position.y, rect.end.y)
	)

# ==============================================================================
# --- HARDWARE DEBUGGER (VEREINT: TASTEN + MAUS) ---
# ==============================================================================
func _input(event: InputEvent) -> void:
	if not debug_hardware_keys:
		return
		
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		var phys_code: int = event.physical_keycode
		var phys_str: String = OS.get_keycode_string(phys_code) if phys_code != 0 else "NONE"
		var log_code: int = event.keycode
		var log_str: String = OS.get_keycode_string(log_code) if log_code != 0 else "NONE"
		
		print("=====================================================")
		print("🔍 KEYBOARD DEBUGGER")
		print("🖲️ Physisch (Plastik) : ", phys_str, " (Code: ", phys_code, ")")
		print("🧠 Logisch (OS/Layout): ", log_str, " (Code: ", log_code, ")")
		_print_debug_hierarchy()
		
	elif event is InputEventMouseButton and event.is_pressed():
		var btn_code: int = event.button_index
		
		print("=====================================================")
		print("🔍 MOUSE DEBUGGER")
		print("🖲️ Physischer Button-Code : ", btn_code)


func _print_debug_hierarchy() -> void:
	print("-----------------------------------------------------")
	if _grouped_highlight_panels.is_empty():
		print("   Keine Gruppen aktiv markiert.")
	else:
		for group_id in _grouped_highlight_panels.keys():
			print("   📦 Gruppe ID: ", group_id, " (Limit: ", highlight_limits.get(group_id, 0), ")")
			for action in _grouped_highlight_panels[group_id].keys():
				var family_arrays: Array = _grouped_highlight_panels[group_id][action]
				var mapped_inputs: PackedStringArray = []
				for family in family_arrays:
					var first_panel = family[0]
					var btn = first_panel.get_parent() as PromptKeyButton
					if is_instance_valid(btn):
						if btn.input_event is InputEventKey:
							var e_code = btn.input_event.physical_keycode
							if e_code == 0: e_code = btn.input_event.keycode
							mapped_inputs.append(OS.get_keycode_string(e_code))
						elif btn.input_event is InputEventMouseButton:
							mapped_inputs.append("MouseBtn: " + str(btn.input_event.button_index))
							
				print("     └─ ['", action, "'] -> Hardware: ", ", ".join(mapped_inputs))
	print("=====================================================")
