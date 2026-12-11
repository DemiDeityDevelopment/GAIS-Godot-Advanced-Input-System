extends Control
class_name GaisVisualMouse

## Virtual mouse (right-handed shape) with all mouse buttons as PromptKeyButtons.
## - Pressed buttons light up directly on the body (light_up_pressed).
## - Wheel up/down flashes briefly, optional wheel tilt left/right (show_wheel_tilt).
## - Movement display: a dot shows the direction of mouse movement (show_movement).
## - Side buttons like on real mice: front/top = forward (XBUTTON2), back/bottom = back (XBUTTON1).
## Built via _build_block() (done by GaisVisualKeyboardAndMouse) or build_on_ready.

signal layout_built

const MOUSE_BUTTON_SCENE = preload("uid://bolv46kfkqs6")

## Size of the mouse without scaling (with side buttons)
const BASE_SIZE := Vector2(260, 304)
## Without side buttons the left margin is dropped
const BASE_SIZE_NO_SIDE := Vector2(188, 304)
const NO_SIDE_X_OFFSET: float = -36.0
## How long wheel events (which have no "release") light up
const WHEEL_FLASH_TIME: float = 0.15

@export_category("Mouse Visual Settings")
@export var button_display_mode: int = 1
@export var button_style_index: int = 0
@export var build_on_ready: bool = false
@export var mouse_scale: float = 1.0

## If true, the body is drawn but no key buttons are instantiated
@export var skip_buttons: bool = false

@export_group("Margin Settings")
@export var margin_top: int = 0
@export var margin_bottom: int = 0
@export var margin_left: int = 0
@export var margin_right: int = 0

@export_group("Features")
## Hide side buttons (XBUTTON1/2), e.g. for a simple 3-button mouse
@export var hide_side_buttons: bool = false
## Swap forward/back (for mice whose driver reports the side buttons the other way round)
@export var swap_thumb_buttons: bool = false
## Show wheel tilt left/right (WHEEL_LEFT/RIGHT) next to the wheel
@export var show_wheel_tilt: bool = true
## Color pressed buttons on the body (in addition to the icon style of the buttons)
@export var light_up_pressed: bool = true
## Dot on the body that shows mouse movement (instead of the logo)
@export var show_movement: bool = true
## How strongly a movement moves the dot
@export var movement_sensitivity: float = 0.04
## How fast the dot returns to the center (per second)
@export var movement_return_speed: float = 3.0

@export_group("Colors")
## Body
@export var body_color: Color = Color(0.12, 0.12, 0.13, 1.0)
## Dark edge at the bottom of the body
@export var body_edge_color: Color = Color(0.0, 0.0, 0.0, 0.35)
## Shadow below the body (alpha 0 = no shadow)
@export var shadow_color: Color = Color(0.0, 0.0, 0.0, 0.4)
## Left and right button
@export var button_plate_color: Color = Color(0.16, 0.16, 0.17, 1.0)
## Side buttons (forward / back)
@export var side_button_color: Color = Color(0.2, 0.2, 0.22, 1.0)
## Rail around the mouse wheel
@export var wheel_track_color: Color = Color(0.05, 0.05, 0.05, 1.0)
## Areas for wheel up / down
@export var wheel_scroll_color: Color = Color(0.05, 0.05, 0.05, 1.0)
## The mouse wheel itself (middle button)
@export var wheel_color: Color = Color(0.12, 0.12, 0.13, 1.0)
## Border of the mouse wheel
@export var wheel_border_color: Color = Color(0.0, 0.8, 1.0, 1.0)
## Wheel tilt left / right
@export var wheel_tilt_color: Color = Color(0.05, 0.05, 0.05, 1.0)
## Small strip below the wheel
@export var accent_color: Color = Color(0.0, 0.8, 1.0, 1.0)
## Logo (when show_movement is off)
@export var logo_color: Color = Color(0.3, 0.3, 0.3, 0.8)
## Area of the movement display
@export var movement_pad_color: Color = Color(0.05, 0.05, 0.05, 1.0)
## Border of the movement display
@export var movement_pad_border_color: Color = Color(0.3, 0.3, 0.3, 0.8)
## Dot of the movement display
@export var movement_dot_color: Color = Color(0.0, 0.8, 1.0, 1.0)
## Color of a pressed button on the body
@export var pressed_color: Color = Color(0.0, 0.55, 0.7, 1.0)

var registered_buttons: Dictionary[MouseButton, Array] = {}

# ==============================================================================
# --- BLUEPRINTS (coordinates without scaling, mouse with side buttons) ---
# ==============================================================================
## "side": only with side buttons, "tilt": only with wheel tilt
const MOUSE_LAYOUT: Array[Dictionary] = [
	{ "id": MOUSE_BUTTON_LEFT,        "pos": Vector2(56, 52),   "size": Vector2(60, 60) },
	{ "id": MOUSE_BUTTON_RIGHT,       "pos": Vector2(144, 52),  "size": Vector2(60, 60) },
	{ "id": MOUSE_BUTTON_WHEEL_UP,    "pos": Vector2(115, 20),  "size": Vector2(30, 28) },
	{ "id": MOUSE_BUTTON_MIDDLE,      "pos": Vector2(115, 58),  "size": Vector2(30, 34) },
	{ "id": MOUSE_BUTTON_WHEEL_DOWN,  "pos": Vector2(115, 102), "size": Vector2(30, 28) },
	{ "id": MOUSE_BUTTON_WHEEL_LEFT,  "pos": Vector2(92, 62),   "size": Vector2(22, 26), "tilt": true },
	{ "id": MOUSE_BUTTON_WHEEL_RIGHT, "pos": Vector2(146, 62),  "size": Vector2(22, 26), "tilt": true },
	{ "id": MOUSE_BUTTON_XBUTTON2,    "pos": Vector2(20, 122),  "size": Vector2(30, 44), "side": true },
	{ "id": MOUSE_BUTTON_XBUTTON1,    "pos": Vector2(20, 172),  "size": Vector2(30, 44), "side": true },
]

## Order = drawing order. "lights": which button colors this part when pressed
const CHASSIS_BLUEPRINT: Array[Dictionary] = [
	{ "name": "body",         "pos": Vector2(40, 0),    "size": Vector2(180, 300), "bg": "body_color",        "r": [90, 90, 80, 80],   "shadow": 8 },
	{ "name": "side_forward", "pos": Vector2(22, 122),  "size": Vector2(28, 44),  "bg": "side_button_color",    "r": [12, 4, 12, 4],     "side": true, "lights": MOUSE_BUTTON_XBUTTON2 },
	{ "name": "side_back",    "pos": Vector2(22, 172),  "size": Vector2(28, 44),  "bg": "side_button_color",    "r": [12, 4, 12, 4],     "side": true, "lights": MOUSE_BUTTON_XBUTTON1 },
	{ "name": "l_click",      "pos": Vector2(44, 4),    "size": Vector2(84, 132), "bg": "button_plate_color", "r": [86, 6, 10, 6],     "lights": MOUSE_BUTTON_LEFT },
	{ "name": "r_click",      "pos": Vector2(132, 4),   "size": Vector2(84, 132), "bg": "button_plate_color", "r": [6, 86, 6, 10],     "lights": MOUSE_BUTTON_RIGHT },
	{ "name": "track",        "pos": Vector2(112, 16),  "size": Vector2(36, 118), "bg": "wheel_track_color",  "r": [18, 18, 18, 18] },
	{ "name": "wheel_up",     "pos": Vector2(116, 20),  "size": Vector2(28, 28),  "bg": "wheel_scroll_color",  "r": [14, 14, 6, 6],     "lights": MOUSE_BUTTON_WHEEL_UP },
	{ "name": "wheel",        "pos": Vector2(118, 54),  "size": Vector2(24, 42),  "bg": "wheel_color",        "r": [12, 12, 12, 12],   "border": 2, "border_col": "wheel_border_color", "lights": MOUSE_BUTTON_MIDDLE },
	{ "name": "wheel_down",   "pos": Vector2(116, 102), "size": Vector2(28, 28),  "bg": "wheel_scroll_color",  "r": [6, 6, 14, 14],     "lights": MOUSE_BUTTON_WHEEL_DOWN },
	{ "name": "tilt_left",    "pos": Vector2(94, 62),   "size": Vector2(18, 26),  "bg": "wheel_tilt_color",  "r": [9, 3, 9, 3],       "tilt": true, "lights": MOUSE_BUTTON_WHEEL_LEFT },
	{ "name": "tilt_right",   "pos": Vector2(148, 62),  "size": Vector2(18, 26),  "bg": "wheel_tilt_color",  "r": [3, 9, 3, 9],       "tilt": true, "lights": MOUSE_BUTTON_WHEEL_RIGHT },
	{ "name": "accent",       "pos": Vector2(120, 146), "size": Vector2(20, 3),   "bg": "accent_color",       "r": [2, 2, 2, 2] },
]

## Movement display (or logo when show_movement is off)
const MOVEMENT_PAD_RECT := Rect2(98, 186, 64, 64)
const MOVEMENT_DOT_SIZE: float = 12.0

## Part styles that are colored when pressed: MouseButton -> {"style": StyleBoxFlat, "color": Color}
var _lit_parts: Dictionary = {}
## Remaining time a wheel event still lights up: MouseButton -> float
var _flash_timers: Dictionary = {}
## Body part per button (for highlight frames in the button's shape): MouseButton -> Panel
var _part_panels: Dictionary = {}
var _movement: Vector2 = Vector2.ZERO
var _movement_dot: Panel
var _built: bool = false


func _ready() -> void:
	if build_on_ready:
		_build_block()


func _build_block() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	registered_buttons.clear()
	_lit_parts.clear()
	_part_panels.clear()
	_flash_timers.clear()
	_movement_dot = null

	var x_offset: float = NO_SIDE_X_OFFSET if hide_side_buttons else 0.0
	var base_size: Vector2 = (BASE_SIZE_NO_SIDE if hide_side_buttons else BASE_SIZE) * mouse_scale
	custom_minimum_size = base_size + Vector2(margin_left + margin_right, margin_top + margin_bottom)

	var margin_container := MarginContainer.new()
	margin_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin_container.add_theme_constant_override("margin_top", margin_top)
	margin_container.add_theme_constant_override("margin_bottom", margin_bottom)
	margin_container.add_theme_constant_override("margin_left", margin_left)
	margin_container.add_theme_constant_override("margin_right", margin_right)
	add_child(margin_container)

	var center_node := CenterContainer.new()
	center_node.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin_container.add_child(center_node)

	var mouse_canvas := Control.new()
	mouse_canvas.custom_minimum_size = base_size
	mouse_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_node.add_child(mouse_canvas)

	_build_chassis(mouse_canvas, x_offset)
	_build_movement_pad(mouse_canvas, x_offset)

	if not skip_buttons:
		for btn_data: Dictionary in MOUSE_LAYOUT:
			if not _part_is_active(btn_data):
				continue
			var btn_id: MouseButton = _swap_side(btn_data["id"])

			# Square area in the middle of the region so icons are not distorted
			var area_size: Vector2 = btn_data["size"] * mouse_scale
			var area_pos: Vector2 = (btn_data["pos"] + Vector2(x_offset, 0)) * mouse_scale
			var edge: float = minf(area_size.x, area_size.y)
			var square := Vector2(edge, edge)
			_create_mouse_button(btn_id, area_pos + (area_size - square) / 2.0, square, mouse_canvas)

	_built = true
	layout_built.emit()


## Body part of a button (e.g. the left button area), or null.
## GaisVisualKeyboardAndMouse puts the highlight frames on it so they have the button's shape.
func get_part_for_button(button: MouseButton) -> Panel:
	var panel: Panel = _part_panels.get(button)
	return panel if is_instance_valid(panel) else null


## Side button part / tilt part only if the feature is active
func _part_is_active(part: Dictionary) -> bool:
	if part.get("side", false) and hide_side_buttons:
		return false
	if part.get("tilt", false) and not show_wheel_tilt:
		return false
	return true


func _swap_side(button: MouseButton) -> MouseButton:
	if not swap_thumb_buttons:
		return button
	if button == MOUSE_BUTTON_XBUTTON1:
		return MOUSE_BUTTON_XBUTTON2
	if button == MOUSE_BUTTON_XBUTTON2:
		return MOUSE_BUTTON_XBUTTON1
	return button


func _build_chassis(parent_canvas: Control, x_offset: float) -> void:
	var color_map: Dictionary = {
		"body_color": body_color,
		"button_plate_color": button_plate_color,
		"side_button_color": side_button_color,
		"wheel_track_color": wheel_track_color,
		"wheel_scroll_color": wheel_scroll_color,
		"wheel_color": wheel_color,
		"wheel_border_color": wheel_border_color,
		"wheel_tilt_color": wheel_tilt_color,
		"accent_color": accent_color,
	}

	for part: Dictionary in CHASSIS_BLUEPRINT:
		if not _part_is_active(part):
			continue
		var sb := _make_style(color_map[part["bg"]], part["r"])

		if part.has("border"):
			sb.set_border_width_all(int(part["border"] * mouse_scale))
			sb.border_color = color_map[part["border_col"]]
		if part.has("shadow"):
			# Dark edge at the bottom + soft shadow so the body looks three-dimensional
			sb.border_width_bottom = int(part["shadow"] * mouse_scale)
			sb.border_color = body_edge_color
			sb.shadow_color = shadow_color
			sb.shadow_size = int(6 * mouse_scale)
			sb.shadow_offset = Vector2(0, 3) * mouse_scale

		var panel := _make_panel(sb, (part["pos"] + Vector2(x_offset, 0)) * mouse_scale, part["size"] * mouse_scale)
		panel.name = part["name"]
		parent_canvas.add_child(panel)

		if part.has("lights"):
			var lit_button: MouseButton = _swap_side(part["lights"])
			_lit_parts[lit_button] = {"style": sb, "color": sb.bg_color}
			_part_panels[lit_button] = panel


## Round area at the bottom of the body: with a dot for mouse movement or as a logo
func _build_movement_pad(parent_canvas: Control, x_offset: float) -> void:
	var pad_pos: Vector2 = (MOVEMENT_PAD_RECT.position + Vector2(x_offset, 0)) * mouse_scale
	var pad_size: Vector2 = MOVEMENT_PAD_RECT.size * mouse_scale
	var radius: float = MOVEMENT_PAD_RECT.size.x / 2.0

	if not show_movement:
		var logo := _make_panel(_make_style(logo_color, [8, 8, radius, radius]), pad_pos + pad_size * Vector2(0.25, 0.2), pad_size * Vector2(0.5, 0.6))
		logo.name = "logo"
		parent_canvas.add_child(logo)
		return

	var pad_style := _make_style(movement_pad_color, [radius, radius, radius, radius])
	pad_style.set_border_width_all(maxi(1, int(2 * mouse_scale)))
	pad_style.border_color = movement_pad_border_color
	var pad := _make_panel(pad_style, pad_pos, pad_size)
	pad.name = "movement_pad"
	pad.tooltip_text = "Mouse movement"
	pad.mouse_filter = Control.MOUSE_FILTER_PASS
	parent_canvas.add_child(pad)

	var dot_size: float = MOVEMENT_DOT_SIZE * mouse_scale
	var dot_radius: float = MOVEMENT_DOT_SIZE / 2.0
	_movement_dot = _make_panel(_make_style(movement_dot_color, [dot_radius, dot_radius, dot_radius, dot_radius]), (pad_size - Vector2(dot_size, dot_size)) / 2.0, Vector2(dot_size, dot_size))
	_movement_dot.name = "movement_dot"
	pad.add_child(_movement_dot)


func _make_style(color: Color, radii: Array) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.corner_radius_top_left = int(radii[0] * mouse_scale)
	sb.corner_radius_top_right = int(radii[1] * mouse_scale)
	sb.corner_radius_bottom_left = int(radii[2] * mouse_scale)
	sb.corner_radius_bottom_right = int(radii[3] * mouse_scale)
	sb.anti_aliasing = true
	return sb


func _make_panel(sb: StyleBox, pos: Vector2, panel_size: Vector2) -> Panel:
	var panel := Panel.new()
	panel.position = pos
	panel.size = panel_size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", sb)
	return panel


func _create_mouse_button(button_enum: MouseButton, pos: Vector2, btn_size: Vector2, target_parent: Control) -> Control:
	var btn: GaisPromptKeyButton = MOUSE_BUTTON_SCENE.instantiate() as GaisPromptKeyButton
	btn.set_anchors_preset(Control.PRESET_TOP_LEFT)
	btn.position = pos
	btn.size = btn_size
	btn.custom_minimum_size = btn_size
	btn.expand_icon = true

	var empty_style := StyleBoxEmpty.new()
	for style_name: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		btn.add_theme_stylebox_override(style_name, empty_style)

	var listen_event := InputEventMouseButton.new()
	var visual_event := InputEventMouseButton.new()
	listen_event.button_index = button_enum
	visual_event.button_index = button_enum

	if not registered_buttons.has(button_enum):
		registered_buttons[button_enum] = [] as Array[Control]
	registered_buttons[button_enum].append(btn)

	btn.force_device_type = 0
	btn.setup(listen_event, false, false, button_display_mode, button_style_index, 1, true, visual_event)
	target_parent.add_child(btn)
	return btn


# ==============================================================================
# --- LIVE DISPLAY (pressed buttons, wheel, movement) ---
# ==============================================================================

func _input(event: InputEvent) -> void:
	if not _built or not is_visible_in_tree():
		return
	if event is InputEventMouseMotion and _movement_dot != null:
		_movement = (_movement + event.relative * movement_sensitivity).limit_length(1.0)
	elif event is InputEventMouseButton and event.pressed:
		# Wheel events only arrive as a short click -> light up for a while
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]:
			_flash_timers[event.button_index] = WHEEL_FLASH_TIME


func _process(delta: float) -> void:
	if not _built or not is_visible_in_tree():
		return

	if light_up_pressed:
		for button: MouseButton in _lit_parts.keys():
			var lit: bool
			if _flash_timers.has(button):
				_flash_timers[button] -= delta
				lit = _flash_timers[button] > 0.0
				if not lit:
					_flash_timers.erase(button)
			else:
				lit = Input.is_mouse_button_pressed(button)
			var part: Dictionary = _lit_parts[button]
			(part["style"] as StyleBoxFlat).bg_color = pressed_color if lit else part["color"]

	if _movement_dot != null:
		_movement = _movement.move_toward(Vector2.ZERO, movement_return_speed * delta)
		var pad: Control = _movement_dot.get_parent()
		var free_space: Vector2 = (pad.size - _movement_dot.size) / 2.0
		_movement_dot.position = free_space + _movement * free_space * 0.85
