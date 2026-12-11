@tool
extends Control
class_name GaisVisualGamepad

## Virtual controller, fully drawn (no sub-scenes needed).
## Reads the controller directly (Input.is_joy_button_pressed / get_joy_axis) and shows live:
## - pressed buttons light up (face buttons, D-pad, shoulder buttons, Start/Back/Guide, touchpad)
## - sticks move along, L3/R3 light up
## - triggers fill up with pressure
## Icons come from the device's icon theme (GaisDeviceManager); without an icon a label is drawn.
## Also works in the editor (@tool), there without input and without icons.

enum LayoutStyle {
	AUTO,               ## By controller type: PlayStation, Steam Controller 2 / Steam Deck, otherwise Xbox
	XBOX,               ## Offset sticks (also Switch Pro, generic), Share button
	PLAYSTATION,        ## Sticks side by side at the bottom, touchpad with light bar, Mute button
	STEAM_CONTROLLER_2, ## Wide body, inner sticks, two trackpads below, 4 back buttons
}
enum LabelStyle { AUTO, XBOX, PLAYSTATION, NINTENDO }

const DeviceType = GaisDeviceThemeMapping.DeviceType
## Drawing area without scaling
const BASE_SIZE := Vector2(520, 370)
## Face buttons by position (Godot: A = bottom, B = right, X = left, Y = top)
const FACE_BUTTONS: Array[JoyButton] = [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y]
const FACE_OFFSETS: Array[Vector2] = [Vector2(0, 1), Vector2(1, 0), Vector2(-1, 0), Vector2(0, -1)]

@export_category("Gamepad Visual Settings")
## Which controller is drawn. NONE = follows the active controller (GaisDeviceManager).
@export var controller_type: GaisDeviceThemeMapping.DeviceType = GaisDeviceThemeMapping.DeviceType.NONE
## Joypad device that is shown. -1 = the last used controller.
@export var joypad_device: int = -1
@export var layout_style: LayoutStyle = LayoutStyle.AUTO
## Face button labels when there is no icon
@export var label_style: LabelStyle = LabelStyle.AUTO
## Fill the size of the control (otherwise fixed size with controller_scale)
@export var fit_to_size: bool = true
@export var controller_scale: float = 1.0

@export_group("Display")
## Draw icons from the icon theme on the buttons (otherwise labels only)
@export var show_icons: bool = true
@export var icon_style: int = 0
## Color pressed parts
@export var light_up_pressed: bool = true
## Sticks move with the input
@export var show_stick_movement: bool = true
## How far a stick head moves at most (pixels without scaling)
@export var stick_travel: float = 14.0
## Triggers fill up with pressure
@export var show_trigger_fill: bool = true
## Controller name below the body
@export var show_device_name: bool = true
## Show fingers on touchpads / trackpads as dots (bigger = pressed harder).
## in older versions the pads simply stay empty (detected automatically).
@export var show_touchpad_fingers: bool = true
## Show back buttons (paddles 1-4) on the grips if the shape has them (Steam Controller 2)
@export var show_paddles: bool = true
## Motion sensors (gyro / accelerometer, e.g. PlayStation, Switch, Steam Controller): the drawing
## tilts with the controller and a dot shows the rotation speed. Switches the controller's motion
## sensors on while shown (costs battery) and off again afterwards.
@export var show_motion: bool = false:
	set(value):
		show_motion = value
		if not value:
			_stop_motion()
## How far the drawing may tilt with the controller (degrees)
@export_range(0.0, 90.0, 1.0, "suffix:°") var motion_max_tilt: float = 30.0
## Rotation speed (rad/s) that moves the gyro dot to the edge of its circle
@export var motion_gyro_range: float = 6.0
## Label face buttons in the brand's typical colors (Xbox green/red/blue/yellow, ...)
@export var brand_colored_labels: bool = true
## Smaller stick movements are shown as 0
@export var deadzone: float = 0.1

@export_group("Colors")
@export var body_color: Color = Color(0.14, 0.14, 0.15, 1.0)
## Dark edge at the bottom of the body
@export var body_edge_color: Color = Color(0.0, 0.0, 0.0, 0.35)
## Shadow below the body (alpha 0 = no shadow)
@export var shadow_color: Color = Color(0.0, 0.0, 0.0, 0.4)
@export var grip_color: Color = Color(0.11, 0.11, 0.12, 1.0)
@export var bumper_color: Color = Color(0.09, 0.09, 0.1, 1.0)
@export var trigger_color: Color = Color(0.07, 0.07, 0.08, 1.0)
## Trigger fill depending on pressure
@export var trigger_fill_color: Color = Color(0.0, 0.8, 0.2, 0.85)
@export var stick_well_color: Color = Color(0.06, 0.06, 0.07, 1.0)
@export var stick_cap_color: Color = Color(0.2, 0.2, 0.22, 1.0)
## Ring around the stick head
@export var stick_ring_color: Color = Color(0.0, 0.8, 0.2, 1.0)
@export var dpad_color: Color = Color(0.2, 0.2, 0.22, 1.0)
@export var face_button_color: Color = Color(0.2, 0.2, 0.22, 1.0)
## Back / Start / Share
@export var small_button_color: Color = Color(0.22, 0.22, 0.24, 1.0)
@export var guide_color: Color = Color(0.0, 0.8, 0.2, 1.0)
@export var touchpad_color: Color = Color(0.18, 0.18, 0.2, 1.0)
## Light bar on the PlayStation touchpad
@export var lightbar_color: Color = Color(0.25, 0.5, 1.0, 1.0)
## Back buttons on the grips
@export var paddle_color: Color = Color(0.2, 0.2, 0.22, 1.0)
## Dot for a finger on a touchpad / trackpad
@export var touch_point_color: Color = Color(0.0, 0.8, 0.2, 1.0)
## Gyro dot and its circle
@export var motion_color: Color = Color(0.0, 0.8, 0.2, 1.0)
## Labels (when brand_colored_labels is off, or for shoulder buttons)
@export var label_color: Color = Color(0.85, 0.85, 0.85, 1.0)
## Color of a pressed part
@export var pressed_color: Color = Color(0.0, 0.8, 0.2, 1.0)
@export var device_name_color: Color = Color(0.6, 0.6, 0.6, 1.0)

## Last used controller (kept while the keyboard is used in between)
var _last_device: int = -1
var _last_type: DeviceType = DeviceType.NONE
## Icon cache: "b:0" / "a:4:1" -> Texture2D (or null)
var _icons: Dictionary = {}
var _icons_type: DeviceType = DeviceType.NONE
## Set again for every rounded rectangle (StyleBox.draw draws immediately)
var _sb := StyleBoxFlat.new()
## Joypad whose motion sensors this node switched on (-1 = none)
var _motion_device: int = -1


func _ready() -> void:
	_sb.anti_aliasing = true
	if not fit_to_size:
		custom_minimum_size = BASE_SIZE * controller_scale


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		_update_motion_sensors()
		queue_redraw()
	else:
		_stop_motion()


func _exit_tree() -> void:
	_stop_motion()


# ==============================================================================
# --- DEVICE & TYPE ---
# ==============================================================================

func _device_manager() -> Node:
	if Engine.is_editor_hint() or not is_inside_tree():
		return null
	return get_node_or_null("/root/GaisDeviceManager")


## Joypad that is shown (-1 = none connected)
func get_shown_device() -> int:
	if joypad_device >= 0:
		return joypad_device
	var dm := _device_manager()
	if dm != null and dm.current_device_id >= 0:
		_last_device = dm.current_device_id
	var pads: Array[int] = Input.get_connected_joypads()
	if _last_device >= 0 and pads.has(_last_device):
		return _last_device
	return pads[0] if not pads.is_empty() else -1


## Controller family whose shape, labels and icons are drawn
func get_shown_type() -> DeviceType:
	if controller_type != DeviceType.NONE and controller_type != DeviceType.KEYBOARD_MOUSE \
			and not GaisDeviceThemeMapping.is_vr_device(controller_type):
		return controller_type
	var dm := _device_manager()
	if dm != null:
		if dm.is_joypad_active():
			_last_type = dm.current_active_device
		elif _last_type == DeviceType.NONE:
			var device: int = get_shown_device()
			if device >= 0:
				_last_type = dm.get_controller_family(device)
	return _last_type if _last_type != DeviceType.NONE else DeviceType.XBOX


func _effective_layout(type: DeviceType) -> LayoutStyle:
	if layout_style != LayoutStyle.AUTO:
		return layout_style
	match type:
		DeviceType.PLAYSTATION:
			return LayoutStyle.PLAYSTATION
		DeviceType.STEAM_CONTROLLER_2, DeviceType.STEAM_DECK:
			return LayoutStyle.STEAM_CONTROLLER_2
	return LayoutStyle.XBOX


func _effective_labels(type: DeviceType) -> LabelStyle:
	if label_style != LabelStyle.AUTO:
		return label_style
	match type:
		DeviceType.PLAYSTATION:
			return LabelStyle.PLAYSTATION
		DeviceType.NINTENDO_SWITCH, DeviceType.NINTENDO_SWITCH_2, DeviceType.NINTENDO_WII_U, DeviceType.NINTENDO_GAMECUBE:
			return LabelStyle.NINTENDO
	return LabelStyle.XBOX


# ==============================================================================
# --- INPUT ---
# ==============================================================================

func _pressed(device: int, button: JoyButton) -> bool:
	return device >= 0 and not Engine.is_editor_hint() and Input.is_joy_button_pressed(device, button)


func _axis(device: int, axis: JoyAxis) -> float:
	if device < 0 or Engine.is_editor_hint():
		return 0.0
	var value: float = Input.get_joy_axis(device, axis)
	return 0.0 if absf(value) < deadzone else value


func _stick(device: int, axis_x: JoyAxis, axis_y: JoyAxis) -> Vector2:
	var v := Vector2(_axis(device, axis_x), _axis(device, axis_y))
	return v.limit_length(1.0)


# ==============================================================================
# --- LAYOUT (coordinates without scaling) ---
# ==============================================================================

## Coordinates of the parts for a layout (data in GaisVisualGamepadData)
func _layout(style: LayoutStyle) -> Dictionary:
	return GaisVisualGamepadData.layout(style)


# ==============================================================================
# --- DRAWING ---
# ==============================================================================

func _draw() -> void:
	var draw_scale: float = controller_scale
	if fit_to_size and size.x > 0.0 and size.y > 0.0:
		draw_scale = minf(size.x / BASE_SIZE.x, size.y / BASE_SIZE.y)
	var offset: Vector2 = (size - BASE_SIZE * draw_scale) / 2.0
	var device: int = get_shown_device()
	# Scale into the node, tilt around the controller's center (motion sensors)
	var center: Vector2 = BASE_SIZE / 2.0
	var tilt := Transform2D(_motion_tilt(device), center) * Transform2D(0.0, -center)
	draw_set_transform_matrix(Transform2D(0.0, Vector2(draw_scale, draw_scale), 0.0, offset) * tilt)

	var type: DeviceType = get_shown_type()
	if type != _icons_type:
		_icons.clear()
		_icons_type = type
	var style: LayoutStyle = _effective_layout(type)
	var labels: LabelStyle = _effective_labels(type)
	var l: Dictionary = _layout(style)

	# --- Triggers (behind the body) ---
	_draw_trigger(l["lt"], _axis(device, JOY_AXIS_TRIGGER_LEFT), JOY_AXIS_TRIGGER_LEFT, "LT" if labels != LabelStyle.PLAYSTATION else "L2")
	_draw_trigger(l["rt"], _axis(device, JOY_AXIS_TRIGGER_RIGHT), JOY_AXIS_TRIGGER_RIGHT, "RT" if labels != LabelStyle.PLAYSTATION else "R2")

	# --- Shoulder buttons ---
	_draw_shoulder(l["lb"], _pressed(device, JOY_BUTTON_LEFT_SHOULDER), JOY_BUTTON_LEFT_SHOULDER, "LB" if labels == LabelStyle.XBOX else ("L1" if labels == LabelStyle.PLAYSTATION else "L"))
	_draw_shoulder(l["rb"], _pressed(device, JOY_BUTTON_RIGHT_SHOULDER), JOY_BUTTON_RIGHT_SHOULDER, "RB" if labels == LabelStyle.XBOX else ("R1" if labels == LabelStyle.PLAYSTATION else "R"))

	# --- Body ---
	var grip_radius: float = l["grip_radius"]
	if shadow_color.a > 0.0:
		var shadow_offset := Vector2(0, 6)
		_draw_capsule(l["grip_l"][0] + shadow_offset, l["grip_l"][1] + shadow_offset, grip_radius, shadow_color)
		_draw_capsule(l["grip_r"][0] + shadow_offset, l["grip_r"][1] + shadow_offset, grip_radius, shadow_color)
	_draw_capsule(l["grip_l"][0], l["grip_l"][1], grip_radius, grip_color)
	_draw_capsule(l["grip_r"][0], l["grip_r"][1], grip_radius, grip_color)
	_draw_body(l["body"], l["body_radius"])
	if show_paddles and l.has("paddles"):
		for paddle: JoyButton in l["paddles"].keys():
			var paddle_pressed: bool = _pressed(device, paddle)
			_rounded_rect(l["paddles"][paddle], _lit(paddle_color, paddle_pressed), 7.0)
			_draw_text((l["paddles"][paddle] as Rect2).get_center(), "P%d" % (paddle - JOY_BUTTON_PADDLE1 + 1), 10, label_color.darkened(0.3))
	var touches: Array[Dictionary] = _touch_points(device)
	var pad_index: int = 0
	for pad_key: String in ["trackpad_l", "trackpad_r"]:
		if l.has(pad_key):
			_rounded_rect(l[pad_key], touchpad_color, 12.0)
			var pad_rect: Rect2 = l[pad_key]
			draw_arc(pad_rect.get_center(), 6.0, 0.0, TAU, 16, label_color.darkened(0.5), 1.5, true)
			_draw_touches(pad_rect, touches, pad_index)
			pad_index += 1

	# --- Sticks, D-Pad, Face-Buttons ---
	_draw_stick(l["stick_l"], l, _stick(device, JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y), _pressed(device, JOY_BUTTON_LEFT_STICK), "L")
	_draw_stick(l["stick_r"], l, _stick(device, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y), _pressed(device, JOY_BUTTON_RIGHT_STICK), "R")
	_draw_dpad(l["dpad"], l, device)
	_draw_face_buttons(l["face"], l, device, labels)

	# --- Small buttons ---
	if l.has("touchpad"):
		var pressed: bool = _pressed(device, JOY_BUTTON_TOUCHPAD)
		_rounded_rect(l["touchpad"], _lit(touchpad_color, pressed), 10.0)
		_draw_touches(l["touchpad"], _touch_points(device), 0)
	if l.has("lightbar"):
		var bar: Array = l["lightbar"]
		draw_line(bar[0], bar[1], lightbar_color, 3.0, true)
		draw_line(bar[2], bar[3], lightbar_color, 3.0, true)
	if l.has("misc1"):
		_rounded_rect(l["misc1"], _lit(small_button_color, _pressed(device, JOY_BUTTON_MISC1)), 6.0)
	_draw_small_button(l["back"], _pressed(device, JOY_BUTTON_BACK), JOY_BUTTON_BACK)
	_draw_small_button(l["start"], _pressed(device, JOY_BUTTON_START), JOY_BUTTON_START)
	_draw_guide(l["guide"], l["guide_radius"], _pressed(device, JOY_BUTTON_GUIDE))

	# --- Name ---
	if show_device_name:
		var text: String = Input.get_joy_name(device) if device >= 0 else ("(no controller)" if not Engine.is_editor_hint() else "")
		if text != "":
			_draw_text(Vector2(BASE_SIZE.x / 2.0, 356), text, 14, device_name_color)

	_draw_gyro(device)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _lit(color: Color, pressed: bool) -> Color:
	return pressed_color if pressed and light_up_pressed else color


func _draw_body(rect: Rect2, radius: float) -> void:
	_sb.bg_color = body_color
	_sb.set_corner_radius_all(int(radius))
	_sb.border_width_bottom = 8
	_sb.border_color = body_edge_color
	_sb.shadow_color = shadow_color
	_sb.shadow_size = 8
	_sb.shadow_offset = Vector2(0, 4)
	_sb.draw(get_canvas_item(), rect)
	_sb.border_width_bottom = 0
	_sb.shadow_size = 0


func _rounded_rect(rect: Rect2, color: Color, radius: float) -> void:
	_sb.bg_color = color
	_sb.set_corner_radius_all(int(minf(radius, minf(rect.size.x, rect.size.y) / 2.0)))
	_sb.set_border_width_all(0)
	_sb.shadow_size = 0
	_sb.draw(get_canvas_item(), rect)


func _draw_capsule(a: Vector2, b: Vector2, radius: float, color: Color) -> void:
	var normal: Vector2 = (b - a).orthogonal().normalized() * radius
	draw_colored_polygon(PackedVector2Array([a + normal, b + normal, b - normal, a - normal]), color)
	draw_circle(a, radius, color, true, -1.0, true)
	draw_circle(b, radius, color, true, -1.0, true)


func _draw_trigger(rect: Rect2, value: float, axis: JoyAxis, label: String) -> void:
	_rounded_rect(rect, trigger_color, 12.0)
	if show_trigger_fill and value > 0.0:
		var fill_height: float = rect.size.y * clampf(value, 0.0, 1.0)
		var fill := Rect2(rect.position.x, rect.end.y - fill_height, rect.size.x, fill_height)
		_rounded_rect(fill, trigger_fill_color if light_up_pressed else trigger_color.lightened(0.3), 12.0)
	var icon_rect := Rect2(rect.get_center() - Vector2(16, 18), Vector2(32, 32))
	if not _draw_icon(_axis_icon(axis), icon_rect):
		_draw_text(rect.get_center() + Vector2(0, -4), label, 14, label_color)


func _draw_shoulder(rect: Rect2, pressed: bool, button: JoyButton, label: String) -> void:
	_rounded_rect(rect, _lit(bumper_color, pressed), 12.0)
	var icon_rect := Rect2(rect.get_center() - Vector2(14, 14), Vector2(28, 28))
	if not _draw_icon(_button_icon(button), icon_rect):
		_draw_text(rect.get_center(), label, 13, label_color)


func _draw_stick(center: Vector2, l: Dictionary, value: Vector2, pressed: bool, label: String) -> void:
	var well_radius: float = l["stick_radius"]
	var cap_radius: float = l["cap_radius"]
	draw_circle(center, well_radius, stick_well_color, true, -1.0, true)
	var cap: Vector2 = center + (value * stick_travel if show_stick_movement else Vector2.ZERO)
	draw_circle(cap + Vector2(0, 3), cap_radius, Color(0, 0, 0, 0.35), true, -1.0, true)
	draw_circle(cap, cap_radius, _lit(stick_cap_color, pressed), true, -1.0, true)
	var ring: Color = stick_ring_color if value.length() > 0.0 else stick_ring_color.darkened(0.6)
	draw_arc(cap, cap_radius - 2.0, 0.0, TAU, 32, ring, 2.0, true)
	draw_circle(cap, cap_radius * 0.55, _lit(stick_cap_color, pressed).darkened(0.25), true, -1.0, true)
	_draw_text(cap, label, 12, label_color)


func _draw_dpad(center: Vector2, l: Dictionary, device: int) -> void:
	var arm: float = l["dpad_arm"]
	var width: float = l["dpad_width"]
	var half: float = width / 2.0
	draw_circle(center, arm + half + 4.0, stick_well_color, true, -1.0, true)
	var arms: Dictionary = {
		JOY_BUTTON_DPAD_UP: Rect2(center.x - half, center.y - arm - half, width, arm),
		JOY_BUTTON_DPAD_DOWN: Rect2(center.x - half, center.y + half, width, arm),
		JOY_BUTTON_DPAD_LEFT: Rect2(center.x - arm - half, center.y - half, arm, width),
		JOY_BUTTON_DPAD_RIGHT: Rect2(center.x + half, center.y - half, arm, width),
	}
	_rounded_rect(Rect2(center - Vector2(half, half), Vector2(width, width)), dpad_color, 0.0)
	for button: JoyButton in arms.keys():
		_rounded_rect(arms[button], _lit(dpad_color, _pressed(device, button)), 5.0)
	# Small arrows on the arms
	var arrow_color: Color = label_color.darkened(0.3)
	for button: JoyButton in arms.keys():
		var rect: Rect2 = arms[button]
		var dir: Vector2 = (rect.get_center() - center).normalized()
		var tip: Vector2 = rect.get_center() + dir * 5.0
		var side: Vector2 = dir.orthogonal() * 5.0
		draw_colored_polygon(PackedVector2Array([tip, tip - dir * 7.0 + side, tip - dir * 7.0 - side]), arrow_color)


func _draw_face_buttons(center: Vector2, l: Dictionary, device: int, labels: LabelStyle) -> void:
	var spacing: float = l["face_spacing"]
	var radius: float = l["face_radius"]
	for i in range(FACE_BUTTONS.size()):
		var button: JoyButton = FACE_BUTTONS[i]
		var pos: Vector2 = center + FACE_OFFSETS[i] * spacing
		var pressed: bool = _pressed(device, button)
		if pressed and light_up_pressed:
			# Glow ring behind the button so it is visible even with an icon
			draw_circle(pos, radius + 4.0, pressed_color, true, -1.0, true)
		draw_circle(pos, radius, _lit(face_button_color, pressed), true, -1.0, true)
		var icon_rect := Rect2(pos - Vector2(radius, radius) * 1.15, Vector2(radius, radius) * 2.3)
		if not _draw_icon(_button_icon(button), icon_rect):
			_draw_face_label(pos, i, labels)


## Label by position: 0 = bottom, 1 = right, 2 = left, 3 = top
func _draw_face_label(pos: Vector2, position_index: int, labels: LabelStyle) -> void:
	match labels:
		LabelStyle.PLAYSTATION:
			var colors: Array[Color] = [Color(0.45, 0.6, 1.0), Color(1.0, 0.4, 0.45), Color(1.0, 0.55, 0.85), Color(0.35, 0.9, 0.7)]
			var color: Color = colors[position_index] if brand_colored_labels else label_color
			var s: float = 7.0
			match position_index:
				0: # Cross
					draw_line(pos + Vector2(-s, -s), pos + Vector2(s, s), color, 2.5, true)
					draw_line(pos + Vector2(-s, s), pos + Vector2(s, -s), color, 2.5, true)
				1: # Circle
					draw_arc(pos, s, 0.0, TAU, 24, color, 2.5, true)
				2: # Square
					draw_rect(Rect2(pos - Vector2(s, s) * 0.85, Vector2(s, s) * 1.7), color, false, 2.5)
				3: # Triangle
					draw_polyline(PackedVector2Array([pos + Vector2(0, -s), pos + Vector2(s, s * 0.75), pos + Vector2(-s, s * 0.75), pos + Vector2(0, -s)]), color, 2.5, true)
		LabelStyle.NINTENDO:
			_draw_text(pos, ["B", "A", "Y", "X"][position_index], 15, label_color)
		_:
			var colors: Array[Color] = [Color(0.4, 0.85, 0.3), Color(1.0, 0.35, 0.35), Color(0.35, 0.6, 1.0), Color(1.0, 0.85, 0.2)]
			_draw_text(pos, ["A", "B", "X", "Y"][position_index], 15, colors[position_index] if brand_colored_labels else label_color)


func _draw_small_button(rect: Rect2, pressed: bool, button: JoyButton) -> void:
	_rounded_rect(rect, _lit(small_button_color, pressed), 8.0)
	var edge: float = maxf(rect.size.x, rect.size.y) + 6.0
	_draw_icon(_button_icon(button), Rect2(rect.get_center() - Vector2(edge, edge) / 2.0, Vector2(edge, edge)))


func _draw_guide(center: Vector2, radius: float, pressed: bool) -> void:
	draw_circle(center, radius + 3.0, stick_well_color, true, -1.0, true)
	draw_circle(center, radius, _lit(guide_color.darkened(0.5), pressed), true, -1.0, true)
	draw_arc(center, radius, 0.0, TAU, 32, guide_color, 2.0, true)


# ==============================================================================
# --- TOUCHPADS ---
# ==============================================================================
# Reading the touchpad API (Godot 4.8) lives in GaisVisualGamepadData.touch_points().

## All fingers: [{"pad": touchpad index, "pos": Vector2 0..1}]
func _touch_points(device: int) -> Array[Dictionary]:
	if not show_touchpad_fingers or device < 0 or Engine.is_editor_hint():
		return [] as Array[Dictionary]
	return GaisVisualGamepadData.touch_points(device)


func _draw_touches(rect: Rect2, touches: Array[Dictionary], pad: int) -> void:
	for touch: Dictionary in touches:
		if touch["pad"] != pad:
			continue
		var pos: Vector2 = (touch["pos"] as Vector2).clamp(Vector2.ZERO, Vector2.ONE)
		var point: Vector2 = rect.position + pos * rect.size
		var pressure: float = float(touch.get("pressure", 0.0))
		draw_circle(point, 9.0 + 6.0 * pressure, Color(touch_point_color, 0.3), true, -1.0, true)
		draw_circle(point, 5.0, touch_point_color, true, -1.0, true)


# ==============================================================================
# --- MOTION SENSORS (Godot 4.8) ---
# ==============================================================================

func _motion_active(device: int) -> bool:
	return show_motion and device >= 0 and device == _motion_device and not Engine.is_editor_hint()


func _update_motion_sensors() -> void:
	if Engine.is_editor_hint():
		return
	var device: int = get_shown_device() if show_motion else -1
	if device != _motion_device:
		_stop_motion()
		if device >= 0 and Input.has_joy_motion_sensors(device):
			if not Input.is_joy_motion_sensors_enabled(device):
				Input.set_joy_motion_sensors_enabled(device, true)
			_motion_device = device


func _stop_motion() -> void:
	if _motion_device >= 0 and _motion_device in Input.get_connected_joypads():
		Input.set_joy_motion_sensors_enabled(_motion_device, false)
	_motion_device = -1


## Tilt of the whole drawing (radians) while motion is shown
func _motion_tilt(device: int) -> float:
	if not _motion_active(device):
		return 0.0
	var limit: float = deg_to_rad(motion_max_tilt)
	return clampf(GaisVisualGamepadData.roll_from_gravity(Input.get_joy_gravity(device)), -limit, limit)


func _draw_gyro(device: int) -> void:
	if not _motion_active(device):
		return
	var center := Vector2(BASE_SIZE.x / 2.0, 322)
	var radius: float = 14.0
	draw_arc(center, radius, 0.0, TAU, 32, Color(motion_color, 0.5), 1.5, true)
	var gyro: Vector3 = Input.get_joy_gyroscope(device)
	# Yaw moves the dot sideways, pitch up / down (counter-clockwise = positive)
	var offset := Vector2(-gyro.y, -gyro.x) / maxf(motion_gyro_range, 0.01)
	draw_circle(center + offset.limit_length(1.0) * radius, 4.0, motion_color, true, -1.0, true)


func _draw_text(center: Vector2, text: String, font_size: int, color: Color) -> void:
	var font: Font = get_theme_default_font()
	var text_size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var baseline: Vector2 = center + Vector2(-text_size.x / 2.0, font.get_ascent(font_size) - text_size.y / 2.0)
	draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


# ==============================================================================
# --- ICONS (from the icon theme of the shown controller) ---
# ==============================================================================

func _draw_icon(texture: Texture2D, rect: Rect2) -> bool:
	if texture == null:
		return false
	draw_texture_rect(texture, rect, false)
	return true


func _button_icon(button: JoyButton) -> Texture2D:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	return _cached_icon("b:%d" % button, event)


func _axis_icon(axis: JoyAxis) -> Texture2D:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = 1.0
	return _cached_icon("a:%d" % axis, event)


func _cached_icon(key: String, event: InputEvent) -> Texture2D:
	if not show_icons:
		return null
	if _icons.has(key):
		return _icons[key]
	var texture: Texture2D = null
	var dm := _device_manager()
	if dm != null:
		var path: String = dm.get_icon_path(event, icon_style, true, _icons_type)
		# The fallback icon (whole controller) does not fit on a button -> use a label instead
		var theme: GaisInputIconTheme = dm.theme_db.themes.get(_icons_type) if dm.theme_db != null else null
		var unknown: String = theme.get_unknown_path(icon_style) if theme != null else ""
		if path != "" and path != unknown and ResourceLoader.exists(path):
			texture = load(path) as Texture2D
	_icons[key] = texture
	return texture
