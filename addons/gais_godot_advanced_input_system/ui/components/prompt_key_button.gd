extends Button
class_name GaisPromptKeyButton

signal request_add
signal request_remove(button_node: GaisPromptKeyButton)
signal request_remap(new_event: InputEvent)
signal request_reset_single

const ACTION_PLUS: StringName = &"ui_plus"
const ACTION_MINUS: StringName = &"ui_minus"
const ACTION_DELETE: StringName = &"ui_delete"
const ACTION_RESET: StringName = &"ui_reset"
const ACTION_CANCEL: StringName = &"ui_cancel"
const PROP_PRESSED: StringName = &"pressed"    

# --- Forces the button to be a specific device (-1 = dynamic) ---
@export var force_device_type: int = -1

## Local multiplayer: the GaisLocalPlayers player this slot belongs to (-1 = none).
## Duplicate markers only compare slots of the same player.
var local_player: int = -1
## Only this device may enter a new input while listening: a joypad id, -2 = keyboard
## and mouse, ANY_DEVICE = everyone (single player).
var listen_device: int = ANY_DEVICE
const ANY_DEVICE: int = -100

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
# Cancel/delete input that is currently held while listening (see cancel_hold_time)
var _pending_event: InputEvent = null
var _pending_is_cancel: bool = true
var _pending_elapsed: float = 0.0

var visual_event_override: InputEvent = null



func _ready() -> void:
	pressed.connect(_on_pressed)
	if GaisDeviceManager:
		GaisDeviceManager.device_changed.connect(_on_device_changed)


func setup(p_event: InputEvent, p_allow_edit: bool, p_allow_rebind: bool, p_display_mode: int, p_style: int, p_style_pressed: int, p_action_pressed: bool, p_visual_override: InputEvent = null) -> void:
	input_event = p_event
	visual_event_override = p_visual_override # Store the display event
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
	_update_duplicate_marker()


## Number of slots in the rebinding menus that use the same input as this one (1 = unique)
func get_overlap_count() -> int:
	return _overlap_count


## Red frame when the same input is bound more than once (Gais -> Input Loader -> Highlight Duplicate Bindings).
## Only for slots in rebinding menus, not for the visual keyboard.
func _update_duplicate_marker() -> void:
	var marked: bool = _overlap_count > 1 and (allow_rebind or allow_editing) \
		and GaisSettings.get_bool(GaisSettings.INPUT_HIGHLIGHT_DUPLICATES)
	GaisDuplicateMarker.set_marked(self, marked, GaisSettings.get_value(GaisSettings.INPUT_DUPLICATE_COLOR))

func _is_mouse_wheel(ev: InputEvent) -> bool:
	if ev is InputEventMouseButton:
		return ev.button_index in [
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, 
			MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT
		]
	return false

func _process(_delta: float) -> void:
	if _is_listening and _pending_event != null:
		_update_pending_hold(_delta)
		return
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
	_pending_event = null
	icon = null
	text = "???"
	tooltip_text = GaisTranslation.translate("Press a key...\nCancel: hold ui_cancel.\nDelete: hold ui_delete.\n(Instant from the other device type.)")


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
	
	# Local multiplayer: other players' devices are ignored (also their cancel)
	if listen_device != ANY_DEVICE and _event_device(event) != listen_device:
		return
	
	# A cancel/delete input of the slot's own device type is waiting:
	# released early -> bind it like any other input.
	if _pending_event != null:
		get_viewport().set_input_as_handled()
		if _is_release_of(event, _pending_event):
			var to_bind: InputEvent = _pending_event
			_pending_event = null
			_finish_listening_with(to_bind)
		return
	
	if event is InputEventKey and event.is_echo():
		get_viewport().set_input_as_handled()
		return
		
	if not event.is_pressed() and not (event is InputEventJoypadMotion):
		return
		
	if event is InputEventJoypadMotion and abs(event.axis_value) < 0.5:
		return
		
	get_viewport().set_input_as_handled()
	
	# Cancel and delete work from any device
	# (e.g. Escape while a controller slot is listening).
	var is_cancel: bool = event.is_action_pressed(ACTION_CANCEL)
	var is_delete: bool = event.is_action_pressed(ACTION_DELETE)
	var matches_slot: bool = _event_matches_slot(event)
	
	# Ignore input from the wrong device type and keep listening:
	# a keyboard slot only accepts keyboard/mouse, a controller slot only controllers.
	if not is_cancel and not is_delete and not matches_slot:
		return
	
	# Cancel/delete input of the slot's own device type (e.g. controller B in a
	# controller slot): must be held to cancel/delete, a short press binds it.
	if (is_cancel or is_delete) and matches_slot and _can_hold(event):
		_pending_event = event.duplicate()
		_pending_is_cancel = is_cancel
		_pending_elapsed = 0.0
		text = GaisTranslation.translate("Hold: cancel") if is_cancel else GaisTranslation.translate("Hold: delete")
		return
	
	if is_cancel:
		_cancel_listening()
		return
		
	if is_delete:
		_is_listening = false
		_emit_unbound_remap()
		return
	
	_finish_listening_with(event)


## Hold time for cancel/delete while listening (0 = instant, old behaviour)
func _get_cancel_hold_time() -> float:
	return GaisSettings.get_float(GaisSettings.INPUT_CANCEL_HOLD_TIME)


## Only button-like inputs have a release that can be tracked.
func _can_hold(event: InputEvent) -> bool:
	if _get_cancel_hold_time() <= 0.0:
		return false
	return event is InputEventJoypadButton or event is InputEventKey or event is InputEventMouseButton


func _is_release_of(event: InputEvent, pressed_event: InputEvent) -> bool:
	if event.is_pressed():
		return false
	if event is InputEventJoypadButton and pressed_event is InputEventJoypadButton:
		return event.button_index == pressed_event.button_index and event.device == pressed_event.device
	if event is InputEventMouseButton and pressed_event is InputEventMouseButton:
		return event.button_index == pressed_event.button_index
	if event is InputEventKey and pressed_event is InputEventKey:
		if event.physical_keycode != KEY_NONE and event.physical_keycode == pressed_event.physical_keycode:
			return true
		return event.keycode != KEY_NONE and event.keycode == pressed_event.keycode
	return false


## Called every frame while a cancel/delete input is held.
func _update_pending_hold(delta: float) -> void:
	_pending_elapsed += delta
	var hold_time: float = _get_cancel_hold_time()
	if _pending_elapsed < hold_time:
		var left: float = hold_time - _pending_elapsed
		text = GaisTranslation.translate("Hold: cancel %.1fs" if _pending_is_cancel else "Hold: delete %.1fs") % left
		return
	var was_cancel: bool = _pending_is_cancel
	_pending_event = null
	if was_cancel:
		_cancel_listening()
	else:
		_is_listening = false
		_emit_unbound_remap()


func _cancel_listening() -> void:
	_is_listening = false
	_pending_event = null
	_update_visual(false)


func _finish_listening_with(event: InputEvent) -> void:
	_is_listening = false
	_pending_event = null
	
	var clean_event: InputEvent = event.duplicate()
	
	if PROP_PRESSED in clean_event:
		clean_event.pressed = false
		
	# Pause and Num Lock share the same scancode on Windows -> physical_keycode is
	# not unique. So these keys are stored via the (layout-independent) keycode.
	if clean_event is InputEventKey and clean_event.keycode in GaisDeviceManager.SCANCODE_AMBIGUOUS_KEYS:
		clean_event.physical_keycode = KEY_NONE
		
	request_remap.emit(clean_event)


func _emit_unbound_remap() -> void:
	var wants_joypad: bool = false
	if GaisDeviceManager:
		wants_joypad = GaisDeviceManager.is_joypad_active()
		
	var clean_event: InputEvent
	if wants_joypad:
		clean_event = InputEventJoypadButton.new()
		clean_event.button_index = JOY_BUTTON_INVALID
	else:
		clean_event = InputEventKey.new()
		clean_event.physical_keycode = KEY_NONE
		
	request_remap.emit(clean_event)


func _on_device_changed(_new_device: int) -> void:
	# --- Ignore device changes when a device is forced ---
	if force_device_type != -1: 
		return 
	_update_visual(_is_currently_pressed)


func _update_visual(is_pressed: bool) -> void:
	if _is_listening: return
	
	var event_to_display: InputEvent = visual_event_override if visual_event_override != null else input_event
	
	if event_to_display == null:
		icon = null
		text = "???"
		tooltip_text = GaisTranslation.translate("No event assigned")
		return
	
	# ==========================================================
	# --- SMART STEALTH MODE ---
	# ==========================================================
	if _is_event_unbound(event_to_display):
		# If the button is in the settings menu (rebind allowed): show it
		if allow_rebind or allow_editing:
			pass # Continues below and sets base_txt = "Unbound"
		# If it is in the visual keyboard (no rebind): become invisible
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
	var base_txt: String = GaisTranslation.translate("Unknown")
	var tex: Texture2D = null
	
	if GaisDeviceManager:
		full_path = GaisDeviceManager.get_icon_path(display_event, active_style, true, force_device_type)
		base_txt = GaisDeviceManager.get_readable_name(display_event, force_device_type)
	else:
		base_txt = display_event.as_text().get_slice(" (", 0) 
		
	if full_path != "" and ResourceLoader.exists(full_path):
		tex = load(full_path) as Texture2D
	
	base_txt = GaisTranslation.translate(base_txt)
	tooltip_text = GaisTranslation.translate("%s is used %d times in the game.") % [base_txt, _overlap_count] if _overlap_count > 1 else base_txt
		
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


## true if the input matches the device type of this slot.
func _event_matches_slot(event: InputEvent) -> bool:
	var is_joy_event: bool = event is InputEventJoypadButton or event is InputEventJoypadMotion
	var is_kbm_event: bool = event is InputEventKey or event is InputEventMouseButton
	if not is_joy_event and not is_kbm_event:
		return false
	return is_joy_event == _slot_wants_joypad()


## Which device type belongs in this slot? Forced device > type of the current event > active device.
func _slot_wants_joypad() -> bool:
	if force_device_type != -1:
		return force_device_type != GaisDeviceThemeMapping.DeviceType.KEYBOARD_MOUSE
	if input_event is InputEventJoypadButton or input_event is InputEventJoypadMotion:
		return true
	if input_event is InputEventKey or input_event is InputEventMouseButton:
		return false
	return GaisDeviceManager.is_joypad_active() if GaisDeviceManager else false


func _check_if_pressed(ev: InputEvent) -> bool:
	# A slot of a joypad player ignores the keyboard (someone else types there)
	var keyboard: bool = listen_device == ANY_DEVICE or listen_device == GaisLocalPlayer.KEYBOARD
	return GaisInputState.is_event_held(ev, _joy_device(), keyboard)


## Joypad for the press feedback: the slot's player device, otherwise the active joypad
func _joy_device() -> int:
	if listen_device >= 0:
		return listen_device
	return max(0, GaisDeviceManager.current_device_id) if GaisDeviceManager else 0


## Joypad id, -2 for keyboard/mouse, ANY_DEVICE for everything else
static func _event_device(event: InputEvent) -> int:
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		return event.device
	if event is InputEventKey or event is InputEventMouse:
		return -2
	return ANY_DEVICE
