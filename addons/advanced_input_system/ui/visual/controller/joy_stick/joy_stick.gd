extends Control
class_name VisualAnalogStick

enum StickSide {
	LEFT,
	RIGHT
}

# ==============================================================================
# --- CONSTANTS ---
# ==============================================================================
const L_BTN = JOY_BUTTON_LEFT_STICK
const L_AXIS_X = JOY_AXIS_LEFT_X
const L_AXIS_Y = JOY_AXIS_LEFT_Y

const R_BTN = JOY_BUTTON_RIGHT_STICK
const R_AXIS_X = JOY_AXIS_RIGHT_X
const R_AXIS_Y = JOY_AXIS_RIGHT_Y

@export_category("Analog Stick Settings")
@export var side: StickSide = StickSide.LEFT
@export var stick_texture_rect: TextureRect
@export var device_id: int = 0 

@export_category("Movement Settings")
@export var constrain_to_circle: bool = true
@export var smooth_speed: float = 25.0

# --- GEÄNDERT: Absolute Anchor-Grenzen und definierte Mitte ---
@export_group("Anchor Bounds & Center")
@export_range(0.0, 1.0) var center_x: float = 0.5
@export_range(0.0, 1.0) var center_y: float = 0.5
@export_range(0.0, 1.0) var bound_left: float = 0.0
@export_range(0.0, 1.0) var bound_right: float = 1.0
@export_range(0.0, 1.0) var bound_top: float = 0.0
@export_range(0.0, 1.0) var bound_bottom: float = 1.0

@export_category("Visuals")
@export var device_type: DeviceThemeMapping.DeviceType = DeviceThemeMapping.DeviceType.NONE
@export var style_index: int = 0
@export var change_on_signal: bool = true

@export_group("Press Feedback")
@export var action_when_pressed: bool = true
@export var style_when_pressed: int = 1

var _btn_id: int
var _axis_x_id: int
var _axis_y_id: int

var _is_currently_pressed: bool = false
var _current_input: Vector2 = Vector2.ZERO


func _ready() -> void:
	if side == StickSide.LEFT:
		_btn_id = L_BTN
		_axis_x_id = L_AXIS_X
		_axis_y_id = L_AXIS_Y
	else:
		_btn_id = R_BTN
		_axis_x_id = R_AXIS_X
		_axis_y_id = R_AXIS_Y
		
	if change_on_signal and DeviceManager:
		DeviceManager.device_changed.connect(_on_device_changed)
		
	_update_texture_display()


func _process(delta: float) -> void:
	if not is_instance_valid(stick_texture_rect):
		return

	# ==========================================
	# 1. POSITION BERECHNEN (Raw Input -> Lerp)
	# ==========================================
	var x_val: float = Input.get_joy_axis(device_id, _axis_x_id)
	var y_val: float = Input.get_joy_axis(device_id, _axis_y_id)
	
	var target_input := Vector2(x_val, y_val)
	
	if target_input.length() < 0.05:
		target_input = Vector2.ZERO
		
	if constrain_to_circle and target_input.length() > 1.0:
		target_input = target_input.normalized()
		
	_current_input = _current_input.lerp(target_input, smooth_speed * delta)
	
	# ==========================================
	# 2. ANCHOR MAPPING (Mitte -> Grenzen)
	# ==========================================
	var final_anchor_x: float = center_x
	if _current_input.x < 0.0:
		# Achse negativ = Interpoliere zwischen Mitte und Links
		final_anchor_x = lerpf(center_x, bound_left, abs(_current_input.x))
	elif _current_input.x > 0.0:
		# Achse positiv = Interpoliere zwischen Mitte und Rechts
		final_anchor_x = lerpf(center_x, bound_right, _current_input.x)
		
	var final_anchor_y: float = center_y
	if _current_input.y < 0.0:
		# Achse negativ = Interpoliere zwischen Mitte und Oben
		final_anchor_y = lerpf(center_y, bound_top, abs(_current_input.y))
	elif _current_input.y > 0.0:
		# Achse positiv = Interpoliere zwischen Mitte und Unten
		final_anchor_y = lerpf(center_y, bound_bottom, _current_input.y)
	
	# Werte anwenden
	stick_texture_rect.anchor_left = final_anchor_x
	stick_texture_rect.anchor_right = final_anchor_x
	stick_texture_rect.anchor_top = final_anchor_y
	stick_texture_rect.anchor_bottom = final_anchor_y
	
	# ==========================================
	# 3. KLICK (L3/R3) ÜBERPRÜFEN
	# ==========================================
	var is_pressed: bool = Input.is_joy_button_pressed(device_id, _btn_id)
	
	if is_pressed != _is_currently_pressed:
		_is_currently_pressed = is_pressed
		
		if action_when_pressed:
			_update_texture_display()


func _on_device_changed(_new_device: int) -> void:
	if device_type == DeviceThemeMapping.DeviceType.NONE or device_type == DeviceThemeMapping.DeviceType.KEYBOARD_MOUSE:
		_update_texture_display()


func _update_texture_display() -> void:
	if not is_instance_valid(stick_texture_rect):
		return
		
	if not DeviceManager: 
		return
		
	var target_visual_device: DeviceThemeMapping.DeviceType = device_type
	
	if target_visual_device == DeviceThemeMapping.DeviceType.NONE or target_visual_device == DeviceThemeMapping.DeviceType.KEYBOARD_MOUSE:
		target_visual_device = DeviceManager.current_active_device
		
	if target_visual_device == DeviceThemeMapping.DeviceType.KEYBOARD_MOUSE or target_visual_device == DeviceThemeMapping.DeviceType.NONE:
		target_visual_device = DeviceThemeMapping.DeviceType.XBOX
		
	var dummy_event = InputEventJoypadButton.new()
	dummy_event.button_index = _btn_id
	
	var active_style: int = style_index
	if action_when_pressed and _is_currently_pressed:
		active_style = style_when_pressed
	
	var icon_path: String = DeviceManager.get_icon_path(dummy_event, active_style, true, target_visual_device)
	
	if icon_path != "" and ResourceLoader.exists(icon_path):
		stick_texture_rect.texture = load(icon_path)
	else:
		if DeviceManager.debug_icon_paths:
			print("VisualAnalogStick: Konnte Textur nicht laden für Pfad: ", icon_path)
