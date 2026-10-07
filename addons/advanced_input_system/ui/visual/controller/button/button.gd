extends Node
class_name SinglInputPrompt

enum InputMode {
	ACTION_MAP,
	JOY_BUTTON,
	JOY_AXIS,
	KEYBOARD_KEY,
	MOUSE_BUTTON
}

@export_category("Node Reference")
@export var target_control: Node
@export var target_label: Label

@export_category("Input Settings")
@export var input_mode: InputMode = InputMode.ACTION_MAP

@export_group("Action Settings (falls ACTION_MAP)")
@export var input_action: StringName = &""
@export var input_index: int = 0
@export var auto_cycle: bool = false
@export var cycle_timer: Timer

@export_group("Direct Settings (falls Direct Mode)")
@export var device_id: int = 0
@export var joy_button: JoyButton = JOY_BUTTON_A
@export var joy_axis: JoyAxis = JOY_AXIS_LEFT_X
@export_enum("Positive:1", "Negative:-1") var axis_direction: int = 1
@export var keyboard_key: Key = KEY_SPACE
@export var mouse_button: MouseButton = MOUSE_BUTTON_LEFT

@export_category("Visuals")
@export var device_type: DeviceThemeMapping.DeviceType = DeviceThemeMapping.DeviceType.NONE
@export var style: int = 0
@export var change_on_signal: bool = true

@export_group("Press Feedback")
@export var action_when_pressed: bool = false
@export var style_when_pressed: int = 1
@export var react_to_any_input: bool = false

@export_group("Press Colors")
@export var pressed_text_color: Color = Color(0.0, 1.0, 0.0, 0.0) 

@export_group("Fallback Settings")
@export var fallback_texture: Texture2D
@export var fallback_pressed_texture: Texture2D 
@export var fallback_bg_color: Color = Color(0.2, 0.2, 0.2, 1.0) 
@export var fallback_pressed_bg_color: Color = Color(0.0, 1.0, 0.0, 1.0) 
@export var use_fallback: bool = true

var _valid_events: Array[InputEvent] = []
var _current_displayed_event: InputEvent = null
var _is_currently_pressed: bool = false

var _current_cycle_index: int = 0
var _internal_timer: Timer

var _default_font_color: Color = Color(1.0, 1.0, 1.0)
var _had_font_color_override: bool = false

var _flash_timer: float = 0.0

var _fallback_gradient: Gradient
var _generated_fallback_texture: GradientTexture2D


func _ready() -> void:
	add_to_group(&"single_input_prompts") 
		
	if target_label:
		_had_font_color_override = target_label.has_theme_color_override("font_color")
		if _had_font_color_override:
			_default_font_color = target_label.get_theme_color("font_color")
	
	_fallback_gradient = Gradient.new()
	_fallback_gradient.set_color(0, fallback_bg_color)
	_fallback_gradient.set_color(1, fallback_bg_color)
	
	_generated_fallback_texture = GradientTexture2D.new()
	_generated_fallback_texture.width = 32
	_generated_fallback_texture.height = 32
	_generated_fallback_texture.gradient = _fallback_gradient
	
	if change_on_signal and DeviceManager:
		DeviceManager.device_changed.connect(_on_device_changed)
		
	if input_mode == InputMode.ACTION_MAP and auto_cycle:
		if cycle_timer:
			cycle_timer.timeout.connect(_on_cycle_timeout)
		else:
			_internal_timer = Timer.new()
			_internal_timer.wait_time = 1.0
			_internal_timer.autostart = true
			_internal_timer.timeout.connect(_on_cycle_timeout)
			add_child(_internal_timer)
			
	call_deferred("update_visual")


func _get_configuration_warnings() -> PackedStringArray:
	var warnings: PackedStringArray = []
	if not target_control:
		warnings.append("Es wurde kein Target Control zugewiesen!")
	if input_mode == InputMode.ACTION_MAP and input_action == &"":
		warnings.append("Es wurde keine Input Action zugewiesen!")
	return warnings


func _process(delta: float) -> void:
	var wants_feedback: bool = action_when_pressed or pressed_text_color.a > 0.0 or fallback_pressed_bg_color.a > 0.0
	
	if not wants_feedback:
		return
		
	var is_pressed: bool = false
	
	if input_mode == InputMode.ACTION_MAP:
		if input_action == &"":
			return
		if react_to_any_input or _current_displayed_event == null:
			is_pressed = Input.is_action_pressed(input_action)
		else:
			is_pressed = _check_if_pressed(_current_displayed_event)
			
		if Input.is_action_just_pressed(input_action):
			_flash_timer = 0.2
	else:
		is_pressed = _check_if_pressed(null)
		
	if _flash_timer > 0.0:
		_flash_timer -= delta
		is_pressed = true
		
	if is_pressed != _is_currently_pressed:
		_is_currently_pressed = is_pressed
		_update_texture_display()


func _on_device_changed(_new_device: int) -> void:
	update_visual()


func update_visual() -> void:
	if target_label:
		if input_mode == InputMode.ACTION_MAP and input_action != &"":
			target_label.text = String(input_action).capitalize()
		else:
			match input_mode:
				InputMode.JOY_BUTTON: target_label.text = "Btn " + str(joy_button)
				InputMode.JOY_AXIS: target_label.text = "Axis " + str(joy_axis)
				InputMode.KEYBOARD_KEY: target_label.text = OS.get_keycode_string(keyboard_key)
				InputMode.MOUSE_BUTTON: target_label.text = "Mouse " + str(mouse_button)
		
	if not target_control:
		return
		
	if input_mode == InputMode.ACTION_MAP:
		if input_action == &"" or not InputMap.has_action(input_action):
			return
			
		var is_joypad: bool = false
		if DeviceManager:
			is_joypad = (DeviceManager.current_active_device != DeviceManager.DeviceType.KEYBOARD_MOUSE)
			
		var events: Array[InputEvent] = _get_device_events(is_joypad)
		
		_valid_events.clear()
		for ev: InputEvent in events:
			if _get_texture_for_event(ev, style) != null:
				_valid_events.append(ev)
				
		_current_cycle_index = 0
		
		if auto_cycle and _valid_events.size() > 1:
			_set_displayed_event(_valid_events[0])
			if cycle_timer: cycle_timer.start()
			elif _internal_timer: _internal_timer.start()
		else:
			if cycle_timer: cycle_timer.stop()
			elif _internal_timer: _internal_timer.stop()
			
			var single_ev: InputEvent = null
			if not auto_cycle:
				if input_index >= 0 and input_index < events.size():
					single_ev = events[input_index]
			else:
				if _valid_events.size() > 0:
					single_ev = _valid_events[0]
					
			_set_displayed_event(single_ev)
	else:
		_is_currently_pressed = false
		_update_texture_display()


func _on_cycle_timeout() -> void:
	if _valid_events.size() <= 1:
		return
		
	_current_cycle_index = (_current_cycle_index + 1) % _valid_events.size()
	_set_displayed_event(_valid_events[_current_cycle_index])


func _set_displayed_event(ev: InputEvent) -> void:
	_current_displayed_event = ev
	_is_currently_pressed = false
	
	if ev != null:
		if react_to_any_input and input_action != &"":
			_is_currently_pressed = Input.is_action_pressed(input_action)
		else:
			_is_currently_pressed = _check_if_pressed(ev)
		
	_update_texture_display()


func _get_current_event() -> InputEvent:
	match input_mode:
		InputMode.JOY_BUTTON:
			var ev = InputEventJoypadButton.new()
			ev.button_index = joy_button
			return ev
		InputMode.JOY_AXIS:
			var ev = InputEventJoypadMotion.new()
			ev.axis = joy_axis
			ev.axis_value = float(axis_direction)
			return ev
		InputMode.KEYBOARD_KEY:
			var ev = InputEventKey.new()
			ev.physical_keycode = keyboard_key
			return ev
		InputMode.MOUSE_BUTTON:
			var ev = InputEventMouseButton.new()
			ev.button_index = mouse_button
			return ev
	return null


func _update_texture_display() -> void:
	var tex: Texture2D = null
	
	if input_mode == InputMode.ACTION_MAP:
		if _current_displayed_event != null:
			var active_style: int = style
			if action_when_pressed and _is_currently_pressed:
				active_style = style_when_pressed
			tex = _get_texture_for_event(_current_displayed_event, active_style)
			if tex == null and action_when_pressed and _is_currently_pressed:
				tex = _get_texture_for_event(_current_displayed_event, style)
	else:
		var direct_ev = _get_current_event()
		if direct_ev != null:
			var target_dev = device_type
			
			# Harte logische Trennung: Direkte Modi bestimmen das Gerät absolut fehlerfrei
			match input_mode:
				InputMode.KEYBOARD_KEY, InputMode.MOUSE_BUTTON:
					target_dev = DeviceThemeMapping.DeviceType.KEYBOARD_MOUSE
				InputMode.JOY_BUTTON, InputMode.JOY_AXIS:
					if target_dev == DeviceThemeMapping.DeviceType.NONE or target_dev == DeviceThemeMapping.DeviceType.KEYBOARD_MOUSE:
						if DeviceManager and DeviceManager.current_active_device != DeviceThemeMapping.DeviceType.KEYBOARD_MOUSE:
							target_dev = DeviceManager.current_active_device
						else:
							target_dev = DeviceThemeMapping.DeviceType.XBOX
				
			var active_style: int = style
			if action_when_pressed and _is_currently_pressed:
				active_style = style_when_pressed
				
			tex = _get_texture_for_event_with_device(direct_ev, active_style, target_dev)
			if tex == null and action_when_pressed and _is_currently_pressed:
				tex = _get_texture_for_event_with_device(direct_ev, style, target_dev)

	if tex != null:
		if target_control is Control and target_control.custom_minimum_size == Vector2(32, 32):
			target_control.custom_minimum_size = Vector2.ZERO
		_apply_texture(tex)
	elif use_fallback:
		if target_control is Control and target_control.custom_minimum_size == Vector2.ZERO:
			target_control.custom_minimum_size = Vector2(32, 32)
			
		var fallback_tex = fallback_pressed_texture if (_is_currently_pressed and fallback_pressed_texture != null) else fallback_texture
		if fallback_tex != null:
			_apply_texture(fallback_tex)
		elif (_is_currently_pressed and fallback_pressed_bg_color.a > 0.0) or fallback_bg_color.a > 0.0:
			var target_color: Color = fallback_pressed_bg_color if (_is_currently_pressed and fallback_pressed_bg_color.a > 0.0) else fallback_bg_color
			_fallback_gradient.set_color(0, target_color)
			if _fallback_gradient.get_point_count() > 1:
				_fallback_gradient.set_color(1, target_color)
			_apply_texture(_generated_fallback_texture)
		else:
			_apply_texture(null)
	else:
		pass
			
	if target_label and pressed_text_color.a > 0.0:
		if _is_currently_pressed:
			target_label.add_theme_color_override("font_color", pressed_text_color)
		else:
			if _had_font_color_override:
				target_label.add_theme_color_override("font_color", _default_font_color)
			else:
				target_label.remove_theme_color_override("font_color")


func _check_if_pressed(ev: InputEvent) -> bool:
	if input_mode != InputMode.ACTION_MAP:
		match input_mode:
			InputMode.JOY_BUTTON:
				return Input.is_joy_button_pressed(device_id, joy_button)
			InputMode.JOY_AXIS:
				var axis_val = Input.get_joy_axis(device_id, joy_axis)
				var raw_val = axis_val if axis_direction > 0 else -axis_val
				if _is_currently_pressed:
					return raw_val > 0.4
				else:
					return raw_val > 0.6
			InputMode.KEYBOARD_KEY:
				return Input.is_physical_key_pressed(keyboard_key) or Input.is_key_pressed(keyboard_key)
			InputMode.MOUSE_BUTTON:
				return Input.is_mouse_button_pressed(mouse_button)
		return false

	if ev is InputEventKey:
		var key_to_check: int = ev.physical_keycode
		if key_to_check == 0:
			key_to_check = ev.keycode
		if key_to_check != 0:
			return Input.is_physical_key_pressed(key_to_check) or Input.is_key_pressed(key_to_check)
	elif ev is InputEventMouseButton:
		return Input.is_mouse_button_pressed(ev.button_index)
	elif ev is InputEventJoypadButton:
		var dev_id: int = max(0, DeviceManager.current_device_id) if DeviceManager else 0
		return Input.is_joy_button_pressed(dev_id, ev.button_index)
	elif ev is InputEventJoypadMotion:
		var dev_id: int = max(0, DeviceManager.current_device_id) if DeviceManager else 0
		var axis_val = Input.get_joy_axis(dev_id, ev.axis)
		var raw_val = axis_val if ev.axis_value > 0 else -axis_val
		if _is_currently_pressed:
			return raw_val > 0.4
		else:
			return raw_val > 0.6
	return false


func _get_device_events(wants_joypad: bool) -> Array[InputEvent]:
	var all_events: Array[InputEvent] = InputMap.action_get_events(input_action)
	var real_events: Array[InputEvent] = []
	
	for e: InputEvent in all_events:
		var e_is_joy: bool = (e is InputEventJoypadButton or e is InputEventJoypadMotion)
		if e_is_joy == wants_joypad:
			real_events.append(e)
			
	return real_events


func _get_texture_for_event(event: InputEvent, p_style: int) -> Texture2D:
	if not DeviceManager: 
		return null
	
	var display_event: InputEvent = event.duplicate()
	if display_event is InputEventWithModifiers:
		display_event.shift_pressed = false
		display_event.ctrl_pressed = false
		display_event.alt_pressed = false
		display_event.meta_pressed = false
		
	var full_path: String = DeviceManager.get_icon_path(display_event, p_style)
	
	if full_path != "" and ResourceLoader.exists(full_path):
		return load(full_path) as Texture2D
		
	return null


func _get_texture_for_event_with_device(event: InputEvent, p_style: int, target_dev: DeviceThemeMapping.DeviceType) -> Texture2D:
	if not DeviceManager: 
		return null
	
	var display_event: InputEvent = event.duplicate()
	if display_event is InputEventWithModifiers:
		display_event.shift_pressed = false
		display_event.ctrl_pressed = false
		display_event.alt_pressed = false
		display_event.meta_pressed = false
		
	var full_path: String = DeviceManager.get_icon_path(display_event, p_style, true, target_dev)
	
	if full_path != "" and ResourceLoader.exists(full_path):
		return load(full_path) as Texture2D
		
	return null


func _apply_texture(tex: Texture2D) -> void:
	if target_control is TextureRect:
		target_control.texture = tex
	elif target_control is Button:
		target_control.icon = tex
	elif target_control is Sprite2D:
		target_control.texture = tex
