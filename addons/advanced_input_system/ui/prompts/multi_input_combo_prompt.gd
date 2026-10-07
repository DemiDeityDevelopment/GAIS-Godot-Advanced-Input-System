extends Control
class_name MultiInputComboPrompt

enum DisplayMode { STANDARD, ICON_ONLY, TEXT_ONLY, ICON_AND_TEXT } 

# --- KONSTANTEN FÜR MAXIMALE PERFORMANCE ---
const GRP_SINGLE_PROMPTS: StringName = &"single_input_prompts"
const GRP_KEY_BUTTONS: StringName = &"prompt_key_buttons"
const METHOD_UPDATE_VISUAL: StringName = &"update_visual"
const DICT_EVENTS: StringName = &"events"
const SETTING_INPUT_PREFIX: String = "input/"

const PROMPT_KEY_BUTTON = preload("res://addons/advanced_input_system/ui/components/prompt_key_button.tscn")

@export_category("Node References")
@export var main_button: PromptMainButton
@export var keys_hbox: BoxContainer 

@export_category("Input Prompt Settings")
@export var action_name: StringName = &"" # <--- Optimiert!
@export var main_button_text: String = ""
@export var show_main_button_text: bool = true
@export var display_mode: DisplayMode = DisplayMode.STANDARD

@export var custom_separator: PackedScene 

@export_group("Save & Load")
@export var load_saved_inputs_on_start: bool = true
@export var save_inputs_on_change: bool = true
@export var allow_reset_to_default: bool = true

@export_group("Focus Neighbors")
@export var neighbor_top: Control
@export var neighbor_bottom: Control
@export var neighbor_left: Control
@export var neighbor_right: Control
@export var neighbor_prev: Control
@export var neighbor_next: Control 

@export_group("Press Feedback")
@export var action_when_pressed: bool = true
@export var style_when_pressed: int = 1

@export_group("Editing")
@export var allow_editing: bool = true
@export var allow_rebind: bool = true

@export_group("Slot Limits")
@export var min_inputs_to_show: int = 1 
@export var max_inputs_to_show: int = 3

@export_group("Advanced")
@export var listen_to_device_changes: bool = true 
@export var style_index: int = 0 

var _active_buttons: Array[PromptKeyButton] = []


func _ready() -> void:
	if listen_to_device_changes and DeviceManager:
		DeviceManager.device_changed.connect(_on_device_changed)
		
	if main_button:
		if not main_button.request_add.is_connected(_on_main_button_add_requested):
			main_button.request_add.connect(_on_main_button_add_requested)
		if not main_button.request_remove_last.is_connected(_on_main_button_remove_requested):
			main_button.request_remove_last.connect(_on_main_button_remove_requested)
		if not main_button.request_focus_first_key.is_connected(_on_focus_first_key_requested):
			main_button.request_focus_first_key.connect(_on_focus_first_key_requested)
		if not main_button.request_reset_all.is_connected(_on_reset_all_requested):
			main_button.request_reset_all.connect(_on_reset_all_requested)
		if not main_button.request_delete_all.is_connected(_on_delete_all_requested):
			main_button.request_delete_all.connect(_on_delete_all_requested)
		
	if action_name != &"" and InputMap.has_action(action_name):
		if load_saved_inputs_on_start:
			var res: PlayerInputSaveData = PlayerInputSaveData.get_instance()
			# Je nach Implementation deines Resource-Skripts kannst du hier auch String(action_name) übergeben
			var saved_events: Array = res.get_saved_action(action_name)
			if not saved_events.is_empty():
				_apply_events_to_inputmap(saved_events)
		
	_rebuild_ui()


func reset_inputs_to_default() -> void:
	if not allow_reset_to_default or action_name == &"":
		return
		
	var all_defaults: Array[InputEvent] = _get_project_settings_defaults(true)
	all_defaults.append_array(_get_project_settings_defaults(false))
	
	_apply_events_to_inputmap(all_defaults)
	
	if save_inputs_on_change:
		var res: PlayerInputSaveData = PlayerInputSaveData.get_instance()
		res.erase_action(action_name)
		
	_rebuild_ui()


func _on_device_changed(_new_device: int) -> void:
	_rebuild_ui()


func _rebuild_ui() -> void:
	if action_name == &"" or not InputMap.has_action(action_name):
		return
		
	if keys_hbox:
		for child: Node in keys_hbox.get_children():
			child.queue_free()
			
	_active_buttons.clear()
	
	if main_button:
		main_button.setup(action_name, allow_editing or allow_rebind)
		if show_main_button_text:
			main_button.text = main_button_text if main_button_text != "" else String(action_name).capitalize()
		else:
			main_button.text = ""
	
	var is_joypad: bool = false
	if DeviceManager:
		is_joypad = (DeviceManager.current_active_device != DeviceManager.DeviceType.KEYBOARD_MOUSE)
		
	var events: Array[InputEvent] = _get_device_events(is_joypad)
	var array_changed: bool = false
	
	var actual_min: int = max(1, min_inputs_to_show)
	while events.size() < actual_min:
		events.append(_create_dummy(is_joypad))
		array_changed = true
		
	if array_changed:
		_save_to_inputmap(is_joypad, events)
		
	var display_events: Array[InputEvent] = events.duplicate()
	if max_inputs_to_show > 0 and display_events.size() > max_inputs_to_show:
		display_events = display_events.slice(0, max_inputs_to_show)
		
	if keys_hbox:
		for i in range(display_events.size()):
			if i > 0 and custom_separator != null:
				var sep: Node = custom_separator.instantiate()
				keys_hbox.add_child(sep)
				
			var btn: PromptKeyButton = PROMPT_KEY_BUTTON.instantiate() as PromptKeyButton
			btn.setup(display_events[i], allow_editing, allow_rebind, display_mode, style_index, style_when_pressed, action_when_pressed)
			
			if allow_editing:
				btn.request_add.connect(_on_slot_add_requested.bind(is_joypad))
				btn.request_remove.connect(_on_slot_remove_requested.bind(is_joypad, i))
				
			if allow_editing or allow_rebind:
				btn.request_remap.connect(_on_slot_remap_requested.bind(is_joypad, i))
				btn.request_reset_single.connect(_on_slot_reset_requested.bind(is_joypad, i)) 
				
			keys_hbox.add_child(btn)
			_active_buttons.append(btn)

	call_deferred("_update_external_focus")
	call_deferred("_calculate_global_key_counts")


# ==============================================================================
# --- FOKUS LOGIK (Nur Key-Buttons loopen) ---
# ==============================================================================
func _update_external_focus() -> void:
	var btn_count: int = _active_buttons.size()
	var is_vbox: bool = keys_hbox is VBoxContainer

	# 1. Main Button komplett getrennt behandeln (Verbindet sich nach außen)
	if main_button:
		main_button.focus_neighbor_left = main_button.get_path_to(neighbor_left) if neighbor_left else main_button.get_path_to(main_button)
		main_button.focus_neighbor_right = main_button.get_path_to(neighbor_right) if neighbor_right else main_button.get_path_to(main_button)
		main_button.focus_neighbor_top = main_button.get_path_to(neighbor_top) if neighbor_top else main_button.get_path_to(main_button)
		main_button.focus_neighbor_bottom = main_button.get_path_to(neighbor_bottom) if neighbor_bottom else main_button.get_path_to(main_button)
		main_button.focus_previous = main_button.get_path_to(neighbor_prev) if neighbor_prev else main_button.get_path_to(main_button)
		
		# Next geht zum ersten Key-Button (damit man per Tab reinkommt)
		if btn_count > 0:
			main_button.focus_next = main_button.get_path_to(_active_buttons[0])
		else:
			main_button.focus_next = main_button.get_path_to(neighbor_next) if neighbor_next else main_button.get_path_to(main_button)

	# Wenn keine Key-Buttons da sind, sind wir hier fertig
	if btn_count == 0:
		return

	# 2. NUR die Key-Buttons bilden den unendlichen Ring!
	for i: int in range(btn_count):
		var current: PromptKeyButton = _active_buttons[i] # Klasse evtl. anpassen
		var prev_btn: PromptKeyButton = _active_buttons[(i - 1 + btn_count) % btn_count]
		var next_btn: PromptKeyButton = _active_buttons[(i + 1) % btn_count]
		
		if is_vbox:
			# VBox: Oben/Unten loopt innerhalb der Key-Buttons!
			current.focus_neighbor_top = current.get_path_to(prev_btn)
			current.focus_neighbor_bottom = current.get_path_to(next_btn)
			
			# Links/Rechts springt raus zum Main-Button oder zu externen Nachbarn
			current.focus_neighbor_left = current.get_path_to(main_button) if main_button else current.get_path_to(current)
			current.focus_neighbor_right = current.get_path_to(neighbor_right) if neighbor_right else current.get_path_to(current)
		else:
			# HBox: Links/Rechts loopt unendlich durch die Key-Buttons!
			current.focus_neighbor_left = current.get_path_to(prev_btn)
			current.focus_neighbor_right = current.get_path_to(next_btn)
			
			# Oben/Unten springt raus zum Main-Button oder zu externen Nachbarn
			current.focus_neighbor_top = current.get_path_to(main_button) if main_button else current.get_path_to(current)
			current.focus_neighbor_bottom = current.get_path_to(neighbor_bottom) if neighbor_bottom else current.get_path_to(current)

		# Tab-Taste loopt ebenfalls durch die Keys
		current.focus_previous = current.get_path_to(prev_btn)
		current.focus_next = current.get_path_to(next_btn)

# ==============================================================================
# --- LOGIC ---
# ==============================================================================

func _on_main_button_add_requested() -> void:
	var is_joypad: bool = (DeviceManager.current_active_device != DeviceManager.DeviceType.KEYBOARD_MOUSE) if DeviceManager else false
	_on_slot_add_requested(is_joypad, null)


func _on_main_button_remove_requested() -> void:
	var is_joypad: bool = (DeviceManager.current_active_device != DeviceManager.DeviceType.KEYBOARD_MOUSE) if DeviceManager else false
	var events: Array[InputEvent] = _get_device_events(is_joypad)
	if events.size() > 0:
		_on_slot_remove_requested(null, is_joypad, events.size() - 1)


func _on_focus_first_key_requested() -> void:
	if _active_buttons.size() > 0:
		_active_buttons[0].grab_focus()


func _on_reset_all_requested() -> void:
	var is_joypad: bool = (DeviceManager.current_active_device != DeviceManager.DeviceType.KEYBOARD_MOUSE) if DeviceManager else false
	
	var new_events: Array[InputEvent] = _get_project_settings_defaults(is_joypad)
	
	var actual_min: int = max(1, min_inputs_to_show)
	while new_events.size() < actual_min:
		new_events.append(_create_dummy(is_joypad))
		
	_save_to_inputmap(is_joypad, new_events)
	_rebuild_ui()
	
	if main_button:
		main_button.grab_focus()


func _on_delete_all_requested() -> void:
	var is_joypad: bool = (DeviceManager.current_active_device != DeviceManager.DeviceType.KEYBOARD_MOUSE) if DeviceManager else false
	
	var current_events: Array[InputEvent] = _get_device_events(is_joypad)
	var new_events: Array[InputEvent] = []
	
	var target_count: int = max(current_events.size(), min_inputs_to_show)
	for i in range(target_count):
		new_events.append(_create_dummy(is_joypad))
		
	_save_to_inputmap(is_joypad, new_events)
	_rebuild_ui()
	
	if main_button:
		main_button.grab_focus()


func _on_slot_add_requested(is_joypad: bool, caller_event: InputEvent = null) -> void:
	var events: Array[InputEvent] = _get_device_events(is_joypad)
	
	if max_inputs_to_show > 0 and events.size() >= max_inputs_to_show:
		return 
		
	events.append(_create_dummy(is_joypad))
	_save_to_inputmap(is_joypad, events)
	_rebuild_ui()
	
	if caller_event != null:
		call_deferred("_rescue_focus_by_event", caller_event)
	else:
		call_deferred("_rescue_focus", events.size() - 1)


func _on_slot_remove_requested(btn: PromptKeyButton, is_joypad: bool, slot_idx: int) -> void:
	var events: Array[InputEvent] = _get_device_events(is_joypad)
	
	var actual_min: int = max(1, min_inputs_to_show)
	if events.size() <= actual_min:
		return 
		
	events.remove_at(slot_idx)
	_save_to_inputmap(is_joypad, events)
	_rebuild_ui()
	
	call_deferred("_rescue_focus", max(0, slot_idx - 1))


func _on_slot_remap_requested(new_event: InputEvent, is_joypad: bool, slot_idx: int) -> void:
	var events: Array[InputEvent] = _get_device_events(is_joypad)
	
	if slot_idx >= 0 and slot_idx < events.size():
		events[slot_idx] = new_event
		_save_to_inputmap(is_joypad, events)
		_rebuild_ui()
		call_deferred("_rescue_focus", slot_idx)


func _on_slot_reset_requested(is_joypad: bool, slot_idx: int) -> void:
	var events: Array[InputEvent] = _get_device_events(is_joypad)
	var default_ev: InputEvent = _get_default_event_for_slot(is_joypad, slot_idx)
	
	if default_ev == null:
		default_ev = _create_dummy(is_joypad)
		
	if slot_idx >= 0 and slot_idx < events.size():
		events[slot_idx] = default_ev
		_save_to_inputmap(is_joypad, events)
		_rebuild_ui()
		call_deferred("_rescue_focus", slot_idx)


func _rescue_focus(slot_idx: int) -> void:
	if _active_buttons.is_empty(): 
		if main_button: main_button.grab_focus()
		return
	var safe_idx: int = clampi(slot_idx, 0, _active_buttons.size() - 1)
	_active_buttons[safe_idx].grab_focus()


func _rescue_focus_by_event(target_event: InputEvent) -> void:
	var target_hash: String = _get_event_hash(target_event)
	for b: PromptKeyButton in _active_buttons:
		if _get_event_hash(b.input_event) == target_hash:
			b.grab_focus()
			return


func _save_to_inputmap(wants_joypad: bool, modified_events: Array[InputEvent]) -> void:
	var other_events: Array[InputEvent] = _get_device_events(not wants_joypad)
	
	InputMap.action_erase_events(action_name)
	
	for e: InputEvent in other_events:
		InputMap.action_add_event(action_name, e)
		
	for e: InputEvent in modified_events:
		InputMap.action_add_event(action_name, e)
		
	if save_inputs_on_change and action_name != &"":
		var res: PlayerInputSaveData = PlayerInputSaveData.get_instance()
		res.save_action(String(action_name), InputMap.action_get_events(action_name))
		
	# Aufruf optimiert!
	get_tree().call_group(GRP_SINGLE_PROMPTS, METHOD_UPDATE_VISUAL)


func _apply_events_to_inputmap(events: Array[InputEvent]) -> void:
	InputMap.action_erase_events(action_name)
	for e: InputEvent in events:
		InputMap.action_add_event(action_name, e)
	get_tree().call_group(GRP_SINGLE_PROMPTS, METHOD_UPDATE_VISUAL)


func _get_device_events(wants_joypad: bool) -> Array[InputEvent]:
	var all_events: Array[InputEvent] = InputMap.action_get_events(action_name)
	var real_events: Array[InputEvent] = []
	for e: InputEvent in all_events:
		var e_is_joy: bool = (e is InputEventJoypadButton or e is InputEventJoypadMotion)
		if e_is_joy == wants_joypad:
			real_events.append(e)
	return real_events


func _create_dummy(is_joypad: bool) -> InputEvent:
	if is_joypad:
		var e := InputEventJoypadButton.new()
		e.button_index = JOY_BUTTON_INVALID
		return e
	else:
		var e := InputEventKey.new()
		e.physical_keycode = KEY_NONE
		return e


func _get_project_settings_defaults(wants_joypad: bool) -> Array[InputEvent]:
	var default_events: Array[InputEvent] = []
	var setting: Variant = ProjectSettings.get_setting(SETTING_INPUT_PREFIX + String(action_name))
	
	# Dictionary Schlüssel optimiert auf DICT_EVENTS (&"events")
	if setting is Dictionary and setting.has(DICT_EVENTS):
		var events_array: Array = setting[DICT_EVENTS]
		for e: Variant in events_array:
			if e is InputEvent:
				var e_is_joy: bool = (e is InputEventJoypadButton or e is InputEventJoypadMotion)
				if e_is_joy == wants_joypad:
					default_events.append(e.duplicate())
					
	return default_events


func _get_default_event_for_slot(wants_joypad: bool, slot_idx: int) -> InputEvent:
	var defaults: Array[InputEvent] = _get_project_settings_defaults(wants_joypad)
				
	if slot_idx >= 0 and slot_idx < defaults.size():
		return defaults[slot_idx].duplicate()
	return null


func _calculate_global_key_counts() -> void:
	var all_key_btns: Array[Node] = get_tree().get_nodes_in_group(GRP_KEY_BUTTONS)
	var count_map: Dictionary = {}
	
	for btn: Node in all_key_btns:
		if btn is PromptKeyButton:
			var ev: InputEvent = btn.input_event
			var hash_id: String = _get_event_hash(ev)
			if not _is_event_unbound(ev):
				count_map[hash_id] = count_map.get(hash_id, 0) + 1
				
	for btn: Node in all_key_btns:
		if btn is PromptKeyButton:
			var ev: InputEvent = btn.input_event
			var hash_id: String = _get_event_hash(ev)
			var count: int = count_map.get(hash_id, 1) if not _is_event_unbound(ev) else 1
			btn.set_overlap_count(count)


func _is_event_unbound(event: InputEvent) -> bool:
	if event is InputEventKey:
		return event.physical_keycode == KEY_NONE and event.keycode == KEY_NONE
	elif event is InputEventJoypadButton:
		return event.button_index == JOY_BUTTON_INVALID
	return false


func _get_event_hash(event: InputEvent) -> String:
	# Hier bleiben wir bei normalen Strings, da Godot StringNames nicht gut mit + verbinden kann
	var hash_str: String = "unknown"
	var mods: String = ""
	
	if event is InputEventWithModifiers:
		if event.shift_pressed: mods += "S"
		if event.ctrl_pressed: mods += "C"
		if event.alt_pressed: mods += "A"
		if event.meta_pressed: mods += "M"
		
	if event is InputEventKey:
		var key: int = event.physical_keycode
		if key == 0: key = event.keycode
		hash_str = "key_" + str(key)
	elif event is InputEventMouseButton: 
		hash_str = "mouse_" + str(event.button_index)
	elif event is InputEventJoypadButton: 
		hash_str = "joy_btn_" + str(event.button_index)
	elif event is InputEventJoypadMotion: 
		hash_str = "joy_axis_" + str(event.axis) + "_" + str(1 if event.axis_value > 0 else -1)
		
	if mods != "":
		hash_str += "_" + mods
		
	return hash_str
