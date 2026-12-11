extends OptionButton
class_name GaisComboStepOptionButton

signal step_action_changed(new_action: StringName)
signal request_remove(btn_node: GaisComboStepOptionButton)

const ACTION_DELETE: StringName = &"ui_delete"
const ACTION_PLUS: StringName = &"ui_plus"
const ACTION_MINUS: StringName = &"ui_minus"
const ACTION_RESET: StringName = &"ui_reset"

var display_mode: int = 0
var action_when_pressed: bool = true
var allow_editing: bool = true

# --- Style variables ---
var style_index: int = 0
var style_when_pressed: int = 1
var custom_item_styles: Dictionary = {}

# --- Cycle variables ---
var auto_cycle: bool = true
var cycle_time: float = 1.0
var _cycle_timer: float = 0.0
var _cycle_index: int = 0

## Local multiplayer: show the icons of this GaisLocalPlayers player's bindings and device
## (-1 = single player: InputMap and active device). Set before adding to the tree.
var local_player: int = -1

var _available_actions: Array[StringName] = []
var _current_action: StringName = &""
var _original_action: StringName = &""
var _ignore_prefixes: Array[String] = []

# --- Dynamic state trackers ---
var _is_currently_pressed: bool = false
var _pressed_states: Dictionary = {} 
var _flash_timers: Dictionary = {} 
var _current_display_events: Dictionary = {}


func _ready() -> void:
	item_selected.connect(_on_item_selected)
	
	# ======================================================================
	# Force the popup window to send us ALL of its input
	# ======================================================================
	get_popup().about_to_popup.connect(_update_icons) 
	get_popup().window_input.connect(_catch_hardware_event)
	
	if GaisDeviceManager:
		GaisDeviceManager.device_changed.connect(_on_device_changed)


func setup(p_action: StringName, p_original_action: StringName, p_ignore: Array[String], p_display: int, p_style: int, p_style_pressed: int, p_pressed_feedback: bool, p_allow_edit: bool, p_auto_cycle: bool, p_cycle_time: float) -> void:
	_current_action = p_action
	_original_action = p_original_action 
	_ignore_prefixes = p_ignore
	display_mode = p_display
	style_index = p_style
	style_when_pressed = p_style_pressed
	action_when_pressed = p_pressed_feedback
	allow_editing = p_allow_edit
	auto_cycle = p_auto_cycle
	cycle_time = p_cycle_time
	
	disabled = not allow_editing
	focus_mode = Control.FOCUS_ALL if allow_editing else Control.FOCUS_NONE
	
	_rebuild_list()


func set_specific_option_style(action_name: StringName, specific_style: int) -> void:
	custom_item_styles[action_name] = specific_style
	if display_mode != 2: 
		_update_icons()


func _process(delta: float) -> void:
	var needs_icon_update: bool = false
	
	# 1. CYCLE LOGIC
	if auto_cycle and not disabled and display_mode != 2:
		_cycle_timer += delta
		if _cycle_timer >= cycle_time:
			_cycle_timer = 0.0
			_cycle_index += 1
			
			# ==========================================================
			# Anti-ghosting fix:
			# clears all mouse wheel timers exactly when the
			# icons cycle, so the state does not "overflow".
			# ==========================================================
			_flash_timers.clear() 
			
			needs_icon_update = true

	# 2. PRESS FEEDBACK FOR ALL ITEMS
	if action_when_pressed and not disabled:
		for i: int in range(1, _available_actions.size()):
			var action: StringName = _available_actions[i]
			var is_pressed: bool = false
			
			if _current_display_events.has(action):
				is_pressed = _check_if_pressed(_current_display_events[action])
			
			if _flash_timers.has(action) and _flash_timers[action] > 0.0:
				_flash_timers[action] -= delta
				is_pressed = true
				
			var was_pressed: bool = _pressed_states.get(action, false)
			if is_pressed != was_pressed:
				_pressed_states[action] = is_pressed
				needs_icon_update = true 
				
	# 3. VISUAL FEEDBACK FOR THE MAIN BUTTON
	var main_is_pressed: bool = _pressed_states.get(_current_action, false)
	if main_is_pressed != _is_currently_pressed:
		_is_currently_pressed = main_is_pressed
		modulate = Color(0.8, 0.8, 0.8) if _is_currently_pressed else Color(1.0, 1.0, 1.0)
		
	if needs_icon_update:
		_update_icons()

# ==============================================================================
# --- HARDWARE INPUT HANDLING (whether the list is open or closed) ---
# ==============================================================================
func _input(event: InputEvent) -> void:
	_catch_hardware_event(event)

func _catch_hardware_event(event: InputEvent) -> void:
	if disabled or not action_when_pressed: 
		return
		
	# Fallback in case Godot does not report the mouse wheel as "is_pressed()"
	var is_wheel: bool = false
	if event is InputEventMouseButton:
		is_wheel = event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]
		
	if event.is_pressed() or is_wheel or (event is InputEventJoypadMotion and abs(event.axis_value) > 0.5):
		for action in _current_display_events.keys():
			var display_ev: InputEvent = _current_display_events[action]
			if _is_exact_hardware_match(event, display_ev):
				_flash_timers[action] = 0.2


func _gui_input(event: InputEvent) -> void:
	if not allow_editing: return
	
	if event.is_action_pressed(ACTION_PLUS):
		get_parent().get_parent()._on_add_step_requested() 
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(ACTION_MINUS):
		request_remove.emit(self)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(ACTION_DELETE):
		_select_action(&"") 
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(ACTION_RESET):
		_select_action(_original_action)
		get_viewport().set_input_as_handled()


func _on_device_changed(_new_device: int) -> void:
	# A local player's step always shows the player's own device
	if _local_players():
		return
	_rebuild_list()


func _rebuild_list() -> void:
	clear()
	_available_actions.clear()
	_pressed_states.clear()
	_flash_timers.clear()
	_current_display_events.clear()
	
	_available_actions.append(&"")
	add_item(GaisTranslation.translate("--- Empty ---"))
	
	var all_actions: Array[StringName] = InputMap.get_actions()
	var select_idx: int = 0
	var current_idx: int = 1
	
	for action: StringName in all_actions:
		var action_str: String = String(action)
		var is_ignored: bool = false
		for prefix: String in _ignore_prefixes:
			if action_str.begins_with(prefix):
				is_ignored = true
				break
				
		if not is_ignored or action == _current_action:
			_available_actions.append(action)
			_pressed_states[action] = false
			
			var display_name: String = action_str.capitalize()
			
			match display_mode:
				0, 3:
					add_item(" " + display_name)
				1:
					add_item("") 
				2:
					add_item(display_name)
					
			if action == _current_action:
				select_idx = current_idx
				
			current_idx += 1
			
	select(select_idx)
	
	if display_mode != 2:
		_update_icons()


func _update_icons() -> void:
	if not GaisDeviceManager: return
	
	var local_players: Node = _local_players()
	var is_joypad: bool = GaisDeviceManager.is_joypad_active()
	var target_device: int = GaisDeviceThemeMapping.DeviceType.NONE
	if local_players:
		target_device = local_players.get_device_type(local_player)
		is_joypad = target_device != GaisDeviceThemeMapping.DeviceType.KEYBOARD_MOUSE
	var popup = get_popup()
	
	for i: int in range(1, _available_actions.size()):
		var action: StringName = _available_actions[i]
		var events: Array[InputEvent] = []
		
		var action_events: Array[InputEvent] = local_players.get_action_events(local_player, action) if local_players else InputMap.action_get_events(action)
		for e: InputEvent in action_events:
			var e_is_joy: bool = (e is InputEventJoypadButton or e is InputEventJoypadMotion)
			if e_is_joy == is_joypad:
				events.append(e)
				
		var tex: Texture2D = null
		var fallback_text: String = ""
		
		if events.size() > 0:
			var safe_idx: int = _cycle_index % events.size()
			var display_event: InputEvent = events[safe_idx].duplicate()
			
			_current_display_events[action] = display_event
			
			if display_event is InputEventWithModifiers:
				display_event.shift_pressed = false
				display_event.ctrl_pressed = false
				display_event.alt_pressed = false
				display_event.meta_pressed = false
				
			var current_style: int = style_index
			if custom_item_styles.has(action):
				current_style = custom_item_styles[action]
			
			if action_when_pressed and _pressed_states.get(action, false):
				current_style = style_when_pressed
				
			var full_path: String = GaisDeviceManager.get_icon_path(display_event, current_style, true, target_device)
			fallback_text = GaisDeviceManager.get_readable_name(display_event, target_device)
			
			if full_path != "" and ResourceLoader.exists(full_path):
				tex = load(full_path) as Texture2D
		else:
			_current_display_events.erase(action)
				
		# 1. Update the OptionButton
		set_item_icon(i, tex)
		
		# 2. Direct, forced update on the open list (sub-window)
		if popup.item_count > i:
			popup.set_item_icon(i, tex)
		
		if display_mode == 1:
			if tex:
				set_item_text(i, "")
				if popup.item_count > i: popup.set_item_text(i, "")
			else:
				var t = fallback_text if fallback_text != "" else String(action).capitalize()
				set_item_text(i, t)
				if popup.item_count > i: popup.set_item_text(i, t)


func _select_action(action: StringName) -> void:
	var idx: int = _available_actions.find(action)
	if idx >= 0:
		select(idx)
		step_action_changed.emit(action)


func _on_item_selected(index: int) -> void:
	step_action_changed.emit(_available_actions[index])


func _check_if_pressed(ev: InputEvent) -> bool:
	var local_players: Node = _local_players()
	var keyboard: bool = local_players == null or local_players.get_player_device(local_player) == GaisLocalPlayer.KEYBOARD
	return GaisInputState.is_event_held(ev, _joy_device(), keyboard)


func _is_exact_hardware_match(ev: InputEvent, target: InputEvent) -> bool:
	if ev is InputEventKey and target is InputEventKey:
		var ev_key: int = ev.physical_keycode if ev.physical_keycode != 0 else ev.keycode
		var target_key: int = target.physical_keycode if target.physical_keycode != 0 else target.keycode
		return ev_key == target_key and ev_key != 0
		
	elif ev is InputEventMouseButton and target is InputEventMouseButton:
		return ev.button_index == target.button_index
		
	elif ev is InputEventJoypadButton and target is InputEventJoypadButton:
		return ev.button_index == target.button_index
		
	elif ev is InputEventJoypadMotion and target is InputEventJoypadMotion:
		return ev.axis == target.axis and sign(ev.axis_value) == sign(target.axis_value)
		
	return false


## Joypad to watch for the press feedback: the local player's, otherwise the active one
func _joy_device() -> int:
	var local_players: Node = _local_players()
	if local_players:
		return maxi(0, local_players.get_player_device(local_player))
	return max(0, GaisDeviceManager.current_device_id) if GaisDeviceManager else 0


## GaisLocalPlayers autoload, only if this button belongs to a joined local player
func _local_players() -> Node:
	if local_player < 0 or not is_inside_tree():
		return null
	var node: Node = get_node_or_null(^"/root/GaisLocalPlayers")
	return node if node and node.has_player(local_player) else null
