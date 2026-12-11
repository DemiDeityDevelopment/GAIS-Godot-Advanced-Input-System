extends Control
class_name GaisMultiInputComboPrompt

enum DisplayMode { STANDARD, ICON_ONLY, TEXT_ONLY, ICON_AND_TEXT } 

# --- CONSTANTS FOR PERFORMANCE ---
const GRP_SINGLE_PROMPTS: StringName = &"single_input_prompts"
const GRP_KEY_BUTTONS: StringName = &"prompt_key_buttons"
const METHOD_UPDATE_VISUAL: StringName = &"update_visual"

const PROMPT_KEY_BUTTON = preload("res://addons/gais_godot_advanced_input_system/ui/components/prompt_key_button.tscn")

@export_category("Node References")
@export var main_button: GaisPromptMainButton
@export var keys_hbox: BoxContainer 

@export_category("Input Prompt Settings")
@export var action_name: StringName = &""
## Local multiplayer: rebind the keys of this player; only the player's device can
## enter new keys, the icons show the player's device.
## Player number: 1 = player 1, 2 = player 2, ... 0 = single player (InputMap).
@export_range(0, 8) var player_number: int = 0
## GaisLocalPlayers index of player_number for code (0 = player 1, -1 = single player)
var local_player: int:
	get:
		return player_number - 1
	set(value):
		player_number = maxi(value, -1) + 1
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
## true: the key buttons form a closed ring (the last one leads back to the first).
## false: at the first / last one the focus leaves the row to neighbor_left / neighbor_right
## (HBox) or neighbor_top / neighbor_bottom (VBox); without a neighbor it stays there.
@export var loop_keys: bool = true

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

var _active_buttons: Array[GaisPromptKeyButton] = []


func _ready() -> void:
	if listen_to_device_changes and GaisDeviceManager:
		GaisDeviceManager.device_changed.connect(_on_device_changed)
	# Another save profile was selected -> show its bindings
	var input_loader: Node = get_node_or_null(^"/root/GaisInputLoader")
	if input_loader != null and input_loader.has_signal(&"profile_changed"):
		input_loader.profile_changed.connect(func(_profile: String) -> void: _rebuild_ui())
		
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
		
	var local_players: Node = _local_players()
	if local_players:
		# The player's bindings are loaded by GaisLocalPlayers (player profile)
		local_players.player_bindings_changed.connect(func(player: int) -> void:
			if player == local_player: _rebuild_ui())
	elif action_name != &"" and InputMap.has_action(action_name):
		if load_saved_inputs_on_start:
			var res: GaisPlayerInputSaveData = GaisPlayerInputSaveData.get_instance()
			# Depending on your resource script you can also pass String(action_name) here
			var saved_events: Array = res.get_saved_action(action_name)
			if not saved_events.is_empty():
				_apply_events_to_inputmap(saved_events)
		
	_rebuild_ui()


func reset_inputs_to_default() -> void:
	if not allow_reset_to_default or action_name == &"":
		return
	GaisActionBindings.reset(action_name, local_player, save_inputs_on_change)
	_rebuild_ui()


func _on_device_changed(_new_device: int) -> void:
	# A local player's row always shows the player's own device: another player's
	# input must not rebuild it (that would also reset the player's menu focus)
	if _local_players():
		return
	_rebuild_ui()


func _rebuild_ui() -> void:
	if action_name == &"" or not InputMap.has_action(action_name):
		return
		
	if keys_hbox:
		for child: Node in keys_hbox.get_children():
			child.queue_free()
			
	_active_buttons.clear()
	
	if main_button:
		main_button.local_player = local_player
		main_button.setup(action_name, allow_editing or allow_rebind)
		if show_main_button_text:
			main_button.text = GaisTranslation.translate(main_button_text if main_button_text != "" else String(action_name).capitalize())
		else:
			main_button.text = ""
	
	var is_joypad: bool = _wants_joypad()
		
	# Empty slots are only shown, never saved: opening a menu must not write the save file
	var events: Array[InputEvent] = _get_slot_events(is_joypad)
		
	var display_events: Array[InputEvent] = events.duplicate()
	if max_inputs_to_show > 0 and display_events.size() > max_inputs_to_show:
		display_events = display_events.slice(0, max_inputs_to_show)
		
	if keys_hbox:
		for i in range(display_events.size()):
			if i > 0 and custom_separator != null:
				var sep: Node = custom_separator.instantiate()
				keys_hbox.add_child(sep)
				
			var btn: GaisPromptKeyButton = PROMPT_KEY_BUTTON.instantiate() as GaisPromptKeyButton
			if _local_players():
				btn.local_player = local_player
				btn.force_device_type = _local_players().get_device_type(local_player)
				btn.listen_device = _local_players().get_player_device(local_player)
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
# --- FOCUS LOGIC (only key buttons loop) ---
# ==============================================================================
func _update_external_focus() -> void:
	var btn_count: int = _active_buttons.size()
	var is_vbox: bool = keys_hbox is VBoxContainer

	# 1. Handle the main button separately (connects to the outside)
	if main_button:
		main_button.focus_neighbor_left = main_button.get_path_to(neighbor_left) if neighbor_left else main_button.get_path_to(main_button)
		main_button.focus_neighbor_right = main_button.get_path_to(neighbor_right) if neighbor_right else main_button.get_path_to(main_button)
		main_button.focus_neighbor_top = main_button.get_path_to(neighbor_top) if neighbor_top else main_button.get_path_to(main_button)
		main_button.focus_neighbor_bottom = main_button.get_path_to(neighbor_bottom) if neighbor_bottom else main_button.get_path_to(main_button)
		main_button.focus_previous = main_button.get_path_to(neighbor_prev) if neighbor_prev else main_button.get_path_to(main_button)
		
		# Next goes to the first key button (so Tab gets you in)
		if btn_count > 0:
			main_button.focus_next = main_button.get_path_to(_active_buttons[0])
		else:
			main_button.focus_next = main_button.get_path_to(neighbor_next) if neighbor_next else main_button.get_path_to(main_button)

	# Without key buttons we are done here
	if btn_count == 0:
		return

	# 2. ONLY the key buttons form the endless ring
	for i: int in range(btn_count):
		var current: GaisPromptKeyButton = _active_buttons[i]
		var prev_btn: GaisPromptKeyButton = _active_buttons[(i - 1 + btn_count) % btn_count]
		var next_btn: GaisPromptKeyButton = _active_buttons[(i + 1) % btn_count]
		
		if is_vbox:
			# VBox: up/down loops inside the key buttons
			current.focus_neighbor_top = current.get_path_to(prev_btn)
			current.focus_neighbor_bottom = current.get_path_to(next_btn)
			
			# Left/right jumps out to the main button or external neighbors
			current.focus_neighbor_left = current.get_path_to(main_button) if main_button else current.get_path_to(current)
			current.focus_neighbor_right = current.get_path_to(neighbor_right) if neighbor_right else current.get_path_to(current)
		else:
			# HBox: left/right loops endlessly through the key buttons
			current.focus_neighbor_left = current.get_path_to(prev_btn)
			current.focus_neighbor_right = current.get_path_to(next_btn)
			
			# Up/down jumps out to the main button or external neighbors
			current.focus_neighbor_top = current.get_path_to(main_button) if main_button else current.get_path_to(current)
			current.focus_neighbor_bottom = current.get_path_to(neighbor_bottom) if neighbor_bottom else current.get_path_to(current)

		# The Tab key loops through the keys too
		if not loop_keys:
			_leave_row_at_edges(current, i == 0, i == btn_count - 1, is_vbox)

		current.focus_previous = current.get_path_to(prev_btn)
		current.focus_next = current.get_path_to(next_btn)

# ==============================================================================
# --- LOGIC ---
# ==============================================================================

func _on_main_button_add_requested() -> void:
	var is_joypad: bool = _wants_joypad()
	_on_slot_add_requested(is_joypad, null)


func _on_main_button_remove_requested() -> void:
	var is_joypad: bool = _wants_joypad()
	var events: Array[InputEvent] = _get_device_events(is_joypad)
	if events.size() > 0:
		_on_slot_remove_requested(null, is_joypad, events.size() - 1)


func _on_focus_first_key_requested() -> void:
	if _active_buttons.size() > 0:
		_active_buttons[0].grab_focus()


func _on_reset_all_requested() -> void:
	var is_joypad: bool = _wants_joypad()
	
	var new_events: Array[InputEvent] = _get_project_settings_defaults(is_joypad)
	
	var actual_min: int = max(1, min_inputs_to_show)
	while new_events.size() < actual_min:
		new_events.append(_create_dummy(is_joypad))
		
	_save_to_inputmap(is_joypad, new_events)
	_rebuild_ui()
	
	if main_button:
		main_button.grab_focus()


func _on_delete_all_requested() -> void:
	var is_joypad: bool = _wants_joypad()
	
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
	var events: Array[InputEvent] = _get_slot_events(is_joypad)
	
	if max_inputs_to_show > 0 and events.size() >= max_inputs_to_show:
		return 
		
	events.append(_create_dummy(is_joypad))
	_save_to_inputmap(is_joypad, events)
	_rebuild_ui()
	
	if caller_event != null:
		call_deferred("_rescue_focus_by_event", caller_event)
	else:
		call_deferred("_rescue_focus", events.size() - 1)


func _on_slot_remove_requested(btn: GaisPromptKeyButton, is_joypad: bool, slot_idx: int) -> void:
	var events: Array[InputEvent] = _get_slot_events(is_joypad)
	
	var actual_min: int = max(1, min_inputs_to_show)
	if events.size() <= actual_min:
		return 
		
	events.remove_at(slot_idx)
	_save_to_inputmap(is_joypad, events)
	_rebuild_ui()
	
	call_deferred("_rescue_focus", max(0, slot_idx - 1))


func _on_slot_remap_requested(new_event: InputEvent, is_joypad: bool, slot_idx: int) -> void:
	var events: Array[InputEvent] = _get_slot_events(is_joypad)
	
	if slot_idx >= 0 and slot_idx < events.size():
		events[slot_idx] = new_event
		_save_to_inputmap(is_joypad, events)
		_rebuild_ui()
		call_deferred("_rescue_focus", slot_idx)


func _on_slot_reset_requested(is_joypad: bool, slot_idx: int) -> void:
	var events: Array[InputEvent] = _get_slot_events(is_joypad)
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
	for b: GaisPromptKeyButton in _active_buttons:
		if _get_event_hash(b.input_event) == target_hash:
			b.grab_focus()
			return


## Stores the slots of one device type together with the other device type's events
## (binding/save logic: GaisActionBindings)
func _save_to_inputmap(wants_joypad: bool, modified_events: Array[InputEvent]) -> void:
	var all_events: Array[InputEvent] = _get_device_events(not wants_joypad)
	all_events.append_array(modified_events)
	GaisActionBindings.store(action_name, all_events, local_player, save_inputs_on_change)


func _apply_events_to_inputmap(events: Array[InputEvent]) -> void:
	GaisActionBindings.apply_to_inputmap(action_name, events)


func _get_device_events(wants_joypad: bool) -> Array[InputEvent]:
	return GaisActionBindings.filter_device(GaisActionBindings.get_events(action_name, local_player), wants_joypad)


## The slots of one device type: the real events, filled up with empty slots to min_inputs_to_show
func _get_slot_events(is_joypad: bool) -> Array[InputEvent]:
	var events: Array[InputEvent] = _get_device_events(is_joypad)
	while events.size() < max(1, min_inputs_to_show):
		events.append(_create_dummy(is_joypad))
	return events


func _create_dummy(is_joypad: bool) -> InputEvent:
	return GaisActionBindings.create_empty(is_joypad)


func _get_project_settings_defaults(wants_joypad: bool) -> Array[InputEvent]:
	return GaisActionBindings.get_project_defaults(action_name, wants_joypad)


func _get_default_event_for_slot(wants_joypad: bool, slot_idx: int) -> InputEvent:
	var defaults: Array[InputEvent] = _get_project_settings_defaults(wants_joypad)
				
	if slot_idx >= 0 and slot_idx < defaults.size():
		return defaults[slot_idx].duplicate()
	return null


func _calculate_global_key_counts() -> void:
	var all_key_btns: Array[Node] = get_tree().get_nodes_in_group(GRP_KEY_BUTTONS)
	var count_map: Dictionary = {}
	
	for btn: Node in all_key_btns:
		# Only slots of rebinding menus count (the visual keyboard also uses PromptKeyButtons)
		# Buttons of a rebuilt row (or a closed menu) are only queued for deletion and still in the group
		if _is_being_deleted(btn):
			continue
		if btn is GaisPromptKeyButton and (btn.allow_rebind or btn.allow_editing):
			var ev: InputEvent = btn.input_event
			# Duplicates only count within the same player's menu
			var hash_id: String = "%d:%s" % [btn.local_player, _get_event_hash(ev)]
			if not _is_event_unbound(ev):
				count_map[hash_id] = count_map.get(hash_id, 0) + 1
				
	for btn: Node in all_key_btns:
		if btn is GaisPromptKeyButton and not _is_being_deleted(btn):
			var ev: InputEvent = btn.input_event
			var hash_id: String = "%d:%s" % [btn.local_player, _get_event_hash(ev)]
			var counted: bool = btn.allow_rebind or btn.allow_editing
			var count: int = count_map.get(hash_id, 1) if counted and not _is_event_unbound(ev) else 1
			btn.set_overlap_count(count)


## true if the node or one of its parents is queued for deletion (e.g. a closed menu:
## only the menu itself is queued, its buttons are still in the group until it is freed)
static func _is_being_deleted(node: Node) -> bool:
	while node != null:
		if node.is_queued_for_deletion():
			return true
		node = node.get_parent()
	return false


func _is_event_unbound(event: InputEvent) -> bool:
	return GaisActionBindings.is_unbound(event)


func _get_event_hash(event: InputEvent) -> String:
	return GaisActionBindings.event_hash(event)


## Slots for controller or keyboard: the local player's device, otherwise the active device
func _wants_joypad() -> bool:
	var local_players: Node = _local_players()
	if local_players:
		return local_players.get_device_type(local_player) != GaisDeviceThemeMapping.DeviceType.KEYBOARD_MOUSE
	return GaisDeviceManager.is_joypad_active() if GaisDeviceManager else false


## GaisLocalPlayers autoload, only if this row belongs to a joined local player
func _local_players() -> Node:
	if local_player < 0 or not is_inside_tree():
		return null
	var node: Node = get_node_or_null(^"/root/GaisLocalPlayers")
	return node if node and node.has_player(local_player) else null


## loop_keys off: the first / last key button leads out of the row instead of around
func _leave_row_at_edges(button: Control, is_first: bool, is_last: bool, is_vbox: bool) -> void:
	var self_path: NodePath = button.get_path_to(button)
	var before: Control = neighbor_top if is_vbox else neighbor_left
	var after: Control = neighbor_bottom if is_vbox else neighbor_right
	var side_before: Side = SIDE_TOP if is_vbox else SIDE_LEFT
	var side_after: Side = SIDE_BOTTOM if is_vbox else SIDE_RIGHT
	if is_first:
		button.set_focus_neighbor(side_before, button.get_path_to(before) if before else self_path)
	if is_last:
		button.set_focus_neighbor(side_after, button.get_path_to(after) if after else self_path)
