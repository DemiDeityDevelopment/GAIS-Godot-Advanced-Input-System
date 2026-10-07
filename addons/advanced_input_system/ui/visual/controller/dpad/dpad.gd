extends Control
class_name VisualDPad

# ==============================================================================
# --- CONSTANTS ---
# ==============================================================================
const BTN_UP = JOY_BUTTON_DPAD_UP
const BTN_DOWN = JOY_BUTTON_DPAD_DOWN
const BTN_LEFT = JOY_BUTTON_DPAD_LEFT
const BTN_RIGHT = JOY_BUTTON_DPAD_RIGHT

enum DPadQuad { UP, DOWN, LEFT, RIGHT }

@export_category("D-Pad Settings")
@export var dpad_texture_rect: TextureRect
@export var device_id: int = 0

@export_category("Visuals")
@export var device_type: DeviceThemeMapping.DeviceType = DeviceThemeMapping.DeviceType.NONE
@export var style_index: int = 0
@export var change_on_signal: bool = true

@export_group("Press Feedback")
@export var action_when_pressed: bool = true
@export var style_when_pressed: int = 1

var _is_pressed_up: bool = false
var _is_pressed_down: bool = false
var _is_pressed_left: bool = false
var _is_pressed_right: bool = false

# --- CACHE ---
var _cached_normal: Dictionary = {}
var _cached_pressed: Dictionary = {}
var _cache_width: int = 0
var _cache_height: int = 0
var _cache_format: int = 0


func _ready() -> void:
	if change_on_signal and DeviceManager:
		DeviceManager.device_changed.connect(_on_device_changed)
		
	_rebuild_texture_cache()
	_update_texture_display()


func _process(_delta: float) -> void:
	if not is_instance_valid(dpad_texture_rect):
		return
		
	var up = Input.is_joy_button_pressed(device_id, BTN_UP)
	var down = Input.is_joy_button_pressed(device_id, BTN_DOWN)
	var left = Input.is_joy_button_pressed(device_id, BTN_LEFT)
	var right = Input.is_joy_button_pressed(device_id, BTN_RIGHT)
	
	if up != _is_pressed_up or down != _is_pressed_down or left != _is_pressed_left or right != _is_pressed_right:
		_is_pressed_up = up
		_is_pressed_down = down
		_is_pressed_left = left
		_is_pressed_right = right
		
		if action_when_pressed:
			_update_texture_display()


func _on_device_changed(_new_device: int) -> void:
	if device_type == DeviceThemeMapping.DeviceType.NONE or device_type == DeviceThemeMapping.DeviceType.KEYBOARD_MOUSE:
		_rebuild_texture_cache()
		_update_texture_display()


# ==============================================================================
# --- CACHE LOGIK (Wird nur 1x pro Gerätewechsel ausgeführt) ---
# ==============================================================================
func _rebuild_texture_cache() -> void:
	if not DeviceManager: 
		return
		
	var target_dev = device_type
	if target_dev == DeviceThemeMapping.DeviceType.NONE or target_dev == DeviceThemeMapping.DeviceType.KEYBOARD_MOUSE:
		target_dev = DeviceManager.current_active_device
	if target_dev == DeviceThemeMapping.DeviceType.KEYBOARD_MOUSE or target_dev == DeviceThemeMapping.DeviceType.NONE:
		target_dev = DeviceThemeMapping.DeviceType.XBOX
		
	var tex_n = _load_textures_for_style(target_dev, style_index)
	var tex_p = _load_textures_for_style(target_dev, style_when_pressed) if action_when_pressed else tex_n
	
	if tex_n.is_empty():
		return
		
	_cache_width = tex_n[DPadQuad.UP].get_width()
	_cache_height = tex_n[DPadQuad.UP].get_height()
	_cache_format = tex_n[DPadQuad.UP].get_format()
	
	_cached_normal = _generate_isolated_pieces(tex_n)
	if action_when_pressed:
		_cached_pressed = _generate_isolated_pieces(tex_p)


func _load_textures_for_style(dev: DeviceThemeMapping.DeviceType, s_index: int) -> Dictionary:
	var paths = {
		DPadQuad.UP: DeviceManager.get_icon_path(_dummy_event(BTN_UP), s_index, true, dev),
		DPadQuad.DOWN: DeviceManager.get_icon_path(_dummy_event(BTN_DOWN), s_index, true, dev),
		DPadQuad.LEFT: DeviceManager.get_icon_path(_dummy_event(BTN_LEFT), s_index, true, dev),
		DPadQuad.RIGHT: DeviceManager.get_icon_path(_dummy_event(BTN_RIGHT), s_index, true, dev)
	}
	for key in paths:
		if paths[key] == "" or not ResourceLoader.exists(paths[key]):
			if DeviceManager.debug_icon_paths: print("VisualDPad: Missing path for style ", s_index)
			return {}
			
	return {
		DPadQuad.UP: (load(paths[DPadQuad.UP]) as Texture2D).get_image(),
		DPadQuad.DOWN: (load(paths[DPadQuad.DOWN]) as Texture2D).get_image(),
		DPadQuad.LEFT: (load(paths[DPadQuad.LEFT]) as Texture2D).get_image(),
		DPadQuad.RIGHT: (load(paths[DPadQuad.RIGHT]) as Texture2D).get_image()
	}


func _dummy_event(btn: int) -> InputEventJoypadButton:
	var e = InputEventJoypadButton.new()
	e.button_index = btn
	return e


func _generate_isolated_pieces(images: Dictionary) -> Dictionary:
	var pieces = {
		DPadQuad.UP: Image.create(_cache_width, _cache_height, false, _cache_format),
		DPadQuad.DOWN: Image.create(_cache_width, _cache_height, false, _cache_format),
		DPadQuad.LEFT: Image.create(_cache_width, _cache_height, false, _cache_format),
		DPadQuad.RIGHT: Image.create(_cache_width, _cache_height, false, _cache_format)
	}
	
	for p in pieces.values():
		p.fill(Color.TRANSPARENT)
		
	var cx: float = (float(_cache_width) - 1.0) / 2.0
	var cy: float = (float(_cache_height) - 1.0) / 2.0
	
	for y in range(_cache_height):
		for x in range(_cache_width):
			var dx: float = float(x) - cx
			var dy: float = float(y) - cy
			var target_quad = DPadQuad.UP
			
			if abs(dy) > abs(dx):
				target_quad = DPadQuad.UP if dy < 0 else DPadQuad.DOWN
			elif abs(dx) > abs(dy):
				target_quad = DPadQuad.LEFT if dx < 0 else DPadQuad.RIGHT
			else:
				if dy < 0 and dx < 0: target_quad = DPadQuad.UP
				elif dy > 0 and dx > 0: target_quad = DPadQuad.DOWN
				elif dy < 0 and dx > 0: target_quad = DPadQuad.RIGHT
				elif dy > 0 and dx < 0: target_quad = DPadQuad.LEFT
					
			pieces[target_quad].set_pixel(x, y, images[target_quad].get_pixel(x, y))
			
	return pieces


# ==============================================================================
# --- RENDER LOGIK ---
# ==============================================================================
func _update_texture_display() -> void:
	if not is_instance_valid(dpad_texture_rect) or _cached_normal.is_empty():
		return
		
	var combined_image = Image.create(_cache_width, _cache_height, false, _cache_format)
	combined_image.fill(Color.TRANSPARENT)
	
	var full_rect = Rect2(0, 0, _cache_width, _cache_height)
	var zero_pos = Vector2.ZERO
	
	var p_up = _cached_pressed[DPadQuad.UP] if (_is_pressed_up and action_when_pressed) else _cached_normal[DPadQuad.UP]
	var p_down = _cached_pressed[DPadQuad.DOWN] if (_is_pressed_down and action_when_pressed) else _cached_normal[DPadQuad.DOWN]
	var p_left = _cached_pressed[DPadQuad.LEFT] if (_is_pressed_left and action_when_pressed) else _cached_normal[DPadQuad.LEFT]
	var p_right = _cached_pressed[DPadQuad.RIGHT] if (_is_pressed_right and action_when_pressed) else _cached_normal[DPadQuad.RIGHT]
	
	# --- GEÄNDERT: Wir nutzen jetzt blend_rect, damit die Schichten sich nicht überschreiben ---
	combined_image.blend_rect(p_up, full_rect, zero_pos)
	combined_image.blend_rect(p_down, full_rect, zero_pos)
	combined_image.blend_rect(p_left, full_rect, zero_pos)
	combined_image.blend_rect(p_right, full_rect, zero_pos)
	
	dpad_texture_rect.texture = ImageTexture.create_from_image(combined_image)
