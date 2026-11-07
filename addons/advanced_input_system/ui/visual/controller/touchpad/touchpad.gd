extends Control
class_name VisualTouchpad

@export_category("Touchpad Settings")
@export var indicator_texture_rect: TextureRect
@export var device_id: int = 0 

@export_category("Hardware Input (Raw)")
@export var input_axis_x: JoyAxis = JOY_AXIS_LEFT_X
@export var input_axis_y: JoyAxis = JOY_AXIS_LEFT_Y
@export var input_button_click: JoyButton = JOY_BUTTON_LEFT_STICK

@export_category("Direct Textures")
@export var texture_idle: Texture2D
@export var texture_touched: Texture2D
@export var texture_pressed: Texture2D

@export_category("Movement Settings")
@export var smooth_speed: float = 25.0

@export_group("Anchor Bounds & Center")
@export_range(0.0, 1.0) var center_x: float = 0.5
@export_range(0.0, 1.0) var center_y: float = 0.5
@export_range(0.0, 1.0) var bound_left: float = 0.0
@export_range(0.0, 1.0) var bound_right: float = 1.0
@export_range(0.0, 1.0) var bound_top: float = 0.0
@export_range(0.0, 1.0) var bound_bottom: float = 1.0

# --- NEU: Debugger Schalter ---
@export_category("Debug")
@export var debug_raw_input: bool = true

var _is_currently_pressed: bool = false
var _is_currently_touched: bool = false
var _current_input: Vector2 = Vector2.ZERO


func _ready() -> void:
	_update_texture_display()


# --- NEU: Raw Input Debugger ---
func _input(event: InputEvent) -> void:
	if not debug_raw_input:
		return
		
	# Reagiere nur auf den Controller, der in device_id eingestellt ist
	if event.device != device_id:
		return
		
	if event is InputEventJoypadButton:
		if event.pressed:
			print("--- DEBUG --- Joypad Button GEDRÜCKT: ", event.button_index)
		else:
			print("--- DEBUG --- Joypad Button LOSGELASSEN: ", event.button_index)
			
	elif event is InputEventJoypadMotion:
		# Filtere Micro-Drift heraus, um die Konsole sauber zu halten
		if abs(event.axis_value) > 0.1:
			print("--- DEBUG --- Joypad Achse BEWEGT: ", event.axis, " | Wert: ", snapped(event.axis_value, 0.01))


func _process(delta: float) -> void:
	if not is_instance_valid(indicator_texture_rect):
		return

	var x_val: float = Input.get_joy_axis(device_id, input_axis_x)
	var y_val: float = Input.get_joy_axis(device_id, input_axis_y)
	
	var target_input := Vector2(x_val, y_val)
	
	var is_touched: bool = target_input.length() > 0.05
	
	if not is_touched:
		target_input = Vector2.ZERO
		
	_current_input = _current_input.lerp(target_input, smooth_speed * delta)
	
	var final_anchor_x: float = center_x
	if _current_input.x < 0.0:
		final_anchor_x = lerpf(center_x, bound_left, abs(_current_input.x))
	elif _current_input.x > 0.0:
		final_anchor_x = lerpf(center_x, bound_right, _current_input.x)
		
	var final_anchor_y: float = center_y
	if _current_input.y < 0.0:
		final_anchor_y = lerpf(center_y, bound_top, abs(_current_input.y))
	elif _current_input.y > 0.0:
		final_anchor_y = lerpf(center_y, bound_bottom, _current_input.y)
	
	indicator_texture_rect.anchor_left = final_anchor_x
	indicator_texture_rect.anchor_right = final_anchor_x
	indicator_texture_rect.anchor_top = final_anchor_y
	indicator_texture_rect.anchor_bottom = final_anchor_y
	
	var is_pressed: bool = Input.is_joy_button_pressed(device_id, input_button_click)
	
	if is_pressed != _is_currently_pressed or is_touched != _is_currently_touched:
		_is_currently_pressed = is_pressed
		_is_currently_touched = is_touched
		_update_texture_display()


func _update_texture_display() -> void:
	if not is_instance_valid(indicator_texture_rect):
		return
		
	if _is_currently_pressed:
		indicator_texture_rect.texture = texture_pressed
	elif _is_currently_touched:
		indicator_texture_rect.texture = texture_touched
	else:
		indicator_texture_rect.texture = texture_idle
