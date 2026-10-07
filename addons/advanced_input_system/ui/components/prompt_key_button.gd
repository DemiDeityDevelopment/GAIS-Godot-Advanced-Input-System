extends Button
class_name PromptKeyButton

signal request_add
signal request_remove(button_node: PromptKeyButton)
signal request_remap(new_event: InputEvent)
signal request_reset_single

const ACTION_PLUS: StringName = &"ui_plus"
const ACTION_MINUS: StringName = &"ui_minus"
const ACTION_DELETE: StringName = &"ui_delete"
const ACTION_RESET: StringName = &"ui_reset"
const ACTION_CANCEL: StringName = &"ui_cancel"
const PROP_PRESSED: StringName = &"pressed"    

# --- NEU: Zwingt den Button, ein bestimmtes Gerät zu sein (-1 = Dynamisch) ---
@export var force_device_type: int = -1

var input_event: InputEvent
var display_mode: int = 0 
var style_index: int = 0
var style_when_pressed: int = 1
var action_when_pressed: bool = true
var allow_editing: bool = false
var allow_rebind: bool = false 

var _is_currently_pressed: bool = false
var _overlap_count: int = 1
var _is_listening: bool = false
var _wheel_highlight_timer: float = 0.0

var visual_event_override: InputEvent = null



func _ready() -> void:
	pressed.connect(_on_pressed)
	if DeviceManager:
		DeviceManager.device_changed.connect(_on_device_changed)


func setup(p_event: InputEvent, p_allow_edit: bool, p_allow_rebind: bool, p_display_mode: int, p_style: int, p_style_pressed: int, p_action_pressed: bool, p_visual_override: InputEvent = null) -> void:
	input_event = p_event
	visual_event_override = p_visual_override # Speichern des Anzeige-Events
	allow_editing = p_allow_edit
	allow_rebind = p_allow_rebind 
	display_mode = p_display_mode
	style_index = p_style
	style_when_pressed = p_style_pressed
	action_when_pressed = p_action_pressed
	
	var needs_interaction: bool = allow_editing or allow_rebind
	focus_mode = Control.FOCUS_ALL if needs_interaction else Control.FOCUS_NONE
	
	button_mask = MOUSE_BUTTON_MASK_LEFT if allow_rebind else 0 
	mouse_filter = Control.MOUSE_FILTER_PASS if not needs_interaction else Control.MOUSE_FILTER_STOP
	
	add_to_group(&"prompt_key_buttons")
	_update_visual(false)


func set_overlap_count(count: int) -> void:
	_overlap_count = count
	_update_visual(_is_currently_pressed)

func _is_mouse_wheel(ev: InputEvent) -> bool:
	if ev is InputEventMouseButton:
		return ev.button_index in [
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, 
			MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT
		]
	return false

func _process(_delta: float) -> void:
	if not action_when_pressed or input_event == null or _is_listening:
		return
	
	if _is_mouse_wheel(input_event):
		if _wheel_highlight_timer > 0:
			_wheel_highlight_timer -= _delta
			if _wheel_highlight_timer <= 0:
				_is_currently_pressed = false
				_update_visual(false)
		return
		
	var is_pressed: bool = _check_if_pressed(input_event)
	if is_pressed != _is_currently_pressed:
		_is_currently_pressed = is_pressed
		_update_visual(is_pressed)


func _gui_input(event: InputEvent) -> void:
	if not allow_editing or _is_listening:
		return
		
	if event.is_action_pressed(ACTION_PLUS):
		request_add.emit()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(ACTION_MINUS):
		request_remove.emit(self)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(ACTION_DELETE): 
		_emit_unbound_remap()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(ACTION_RESET):
		request_reset_single.emit()
		get_viewport().set_input_as_handled()


func _on_pressed() -> void:
	if not allow_rebind:
		return
	call_deferred("_start_listening")


func _start_listening() -> void:
	_is_listening = true
	icon = null
	text = "???"
	tooltip_text = "Drücke eine Taste...\nAbbruch mit ui_cancel.\nLöschen mit ui_delete."


func _input(event: InputEvent) -> void:
	if action_when_pressed and not _is_listening and input_event != null:
		if _is_mouse_wheel(input_event) and event is InputEventMouseButton:
			if event.button_index == (input_event as InputEventMouseButton).button_index and event.is_pressed():
				_is_currently_pressed = true
				_update_visual(true)
				_wheel_highlight_timer = 0.2
				
	if not _is_listening:
		return
		
		
	if event is InputEventMouseMotion:
		return
		
	if not event.is_pressed() and not (event is InputEventJoypadMotion):
		return
		
	if event is InputEventJoypadMotion and abs(event.axis_value) < 0.5:
		return
		
	get_viewport().set_input_as_handled()
	
	if event.is_action_pressed(ACTION_CANCEL):
		_is_listening = false
		_update_visual(false) 
		return
		
	if event.is_action_pressed(ACTION_DELETE):
		_is_listening = false
		_emit_unbound_remap()
		return
		
	_is_listening = false
	
	var clean_event: InputEvent = event.duplicate()
	
	if PROP_PRESSED in clean_event:
		clean_event.pressed = false
		
	request_remap.emit(clean_event)


func _emit_unbound_remap() -> void:
	var wants_joypad: bool = false
	if DeviceManager:
		wants_joypad = (DeviceManager.current_active_device != DeviceManager.DeviceType.KEYBOARD_MOUSE)
		
	var clean_event: InputEvent
	if wants_joypad:
		clean_event = InputEventJoypadButton.new()
		clean_event.button_index = JOY_BUTTON_INVALID
	else:
		clean_event = InputEventKey.new()
		clean_event.physical_keycode = KEY_NONE
		
	request_remap.emit(clean_event)


func _on_device_changed(_new_device: int) -> void:
	# --- GEÄNDERT: Ignoriere Device-Wechsel, wenn ein Gerät erzwungen wird ---
	if force_device_type != -1: 
		return 
	_update_visual(_is_currently_pressed)


func _update_visual(is_pressed: bool) -> void:
	if _is_listening: return
	
	var event_to_display: InputEvent = visual_event_override if visual_event_override != null else input_event
	
	if event_to_display == null:
		icon = null
		text = "???"
		tooltip_text = "Kein Event zugewiesen"
		return
	
	# ==========================================================
	# --- DER SMARTE STEALTH-MODE ---
	# ==========================================================
	if _is_event_unbound(event_to_display):
		# Wenn der Button im Einstellungsmenü ist (Rebind erlaubt): Zeige ihn an!
		if allow_rebind or allow_editing:
			pass # Läuft unten normal weiter und setzt base_txt = "Ungebunden"
		# Wenn er in der Visuellen Tastatur ist (Kein Rebind): Werde unsichtbar!
		else:
			icon = null
			text = ""
			tooltip_text = ""
			return 
	
	var active_style: int = style_index
	if action_when_pressed and is_pressed:
		active_style = style_when_pressed
		
	var display_event: InputEvent = event_to_display.duplicate()
	if display_event is InputEventWithModifiers:
		display_event.shift_pressed = false
		display_event.ctrl_pressed = false
		display_event.alt_pressed = false
		display_event.meta_pressed = false
		
	var full_path: String = ""
	var base_txt: String = "Unbekannt"
	var tex: Texture2D = null
	
	if DeviceManager:
		full_path = DeviceManager.get_icon_path(display_event, active_style, true, force_device_type)
		base_txt = DeviceManager.get_readable_name(display_event, force_device_type)
	else:
		base_txt = display_event.as_text().get_slice(" (", 0) 
		
	if full_path != "" and ResourceLoader.exists(full_path):
		tex = load(full_path) as Texture2D
	
	tooltip_text = base_txt + (" wird %d mal im Spiel verwendet." % _overlap_count if _overlap_count > 1 else "")
		
	icon = null
	text = ""
	
	match display_mode:
		0: 
			if tex != null: icon = tex
			else: text = base_txt
		1: 
			icon = tex
		2: 
			text = base_txt
		3: 
			icon = tex
			text = base_txt


func _is_event_unbound(ev: InputEvent) -> bool:
	if ev is InputEventKey:
		return ev.physical_keycode == KEY_NONE and ev.keycode == KEY_NONE
	elif ev is InputEventJoypadButton:
		return ev.button_index == JOY_BUTTON_INVALID
	return false


func _check_if_pressed(ev: InputEvent) -> bool:
	if ev is InputEventKey:
		if ev.physical_keycode != 0:
			return Input.is_physical_key_pressed(ev.physical_keycode)
		elif ev.keycode != 0:
			return Input.is_key_pressed(ev.keycode)
			
	elif ev is InputEventMouseButton:
		return Input.is_mouse_button_pressed(ev.button_index)
	elif ev is InputEventJoypadButton:
		var dev_id: int = max(0, DeviceManager.current_device_id) if DeviceManager else 0
		return Input.is_joy_button_pressed(dev_id, ev.button_index)
	elif ev is InputEventJoypadMotion:
		var dev_id: int = max(0, DeviceManager.current_device_id) if DeviceManager else 0
		var axis_val: float = Input.get_joy_axis(dev_id, ev.axis)
		return axis_val > 0.5 if ev.axis_value > 0 else axis_val < -0.5
	return false
