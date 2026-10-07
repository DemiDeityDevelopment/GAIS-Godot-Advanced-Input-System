extends Control
class_name VisualControllerBase

signal layout_built

const PROMPT_BUTTON_SCENE = preload("uid://bolv46kfkqs6") # Passe die UID/Pfad an!

@export_category("Controller Visual Settings")
# Wählt direkt den Typen aus deinem globalen Enum
@export var controller_type: DeviceThemeMapping.DeviceType = DeviceThemeMapping.DeviceType.XBOX
@export var button_display_mode: int = 1
@export var button_style_index: int = 0
@export var build_on_ready: bool = false
@export var controller_scale: float = 1.0
@export var skip_buttons: bool = false

@export_group("Margin Settings")
@export var margin_top: int = 0
@export var margin_bottom: int = 0
@export var margin_left: int = 0
@export var margin_right: int = 0

@export_group("Controller Body Styling")
@export var body_color: Color = Color(0.14, 0.14, 0.15, 1.0)
@export var button_plate_color: Color = Color(0.18, 0.18, 0.19, 1.0)
@export var side_grip_color: Color = Color(0.10, 0.10, 0.11, 1.0)
@export var bumper_color: Color = Color(0.08, 0.08, 0.09, 1.0)
@export var accent_color: Color = Color(0.0, 0.8, 0.2, 1.0)

var registered_buttons: Dictionary = {}


# ==============================================================================
# --- DIE ZENTRALE DATEN-STRUKTUR (ALL IN ONE) ---
# ==============================================================================
const CONTROLLER_LAYOUTS: Dictionary = {
	
	DeviceThemeMapping.DeviceType.GENERIC: {
		"canvas_size": Vector2(460, 280),
		"chassis": [
			{ "name": "body", "pos": Vector2(80, 55), "size": Vector2(300, 150), "bg": "body_color", "r": [30, 30, 60, 60], "border": 0 },
			{ "name": "grip_l", "pos": Vector2(30, 80), "size": Vector2(100, 180), "bg": "side_grip_color", "r": [40, 10, 50, 20], "border": 0 },
			{ "name": "grip_r", "pos": Vector2(330, 80), "size": Vector2(100, 180), "bg": "side_grip_color", "r": [10, 40, 20, 50], "border": 0 }
		],
		"items": [
			{ "type": "btn", "id": JOY_BUTTON_BACK, "pos": Vector2(170, 95), "size": Vector2(30, 30) },
			{ "type": "btn", "id": JOY_BUTTON_START, "pos": Vector2(260, 95), "size": Vector2(30, 30) },
			{ "type": "stick_cluster", "id": JOY_BUTTON_LEFT_STICK, "pos": Vector2(90, 90) },
			{ "type": "stick_cluster", "id": JOY_BUTTON_RIGHT_STICK, "pos": Vector2(290, 170) },
			{ "type": "dpad_cluster", "pos": Vector2(140, 170) },
			{ "type": "face_cluster", "pos": Vector2(370, 90) }
		]
	},
	
	DeviceThemeMapping.DeviceType.XBOX: {
		"canvas_size": Vector2(460, 280),
		"chassis": [
			{ "name": "lt_bg", "pos": Vector2(50, 5), "size": Vector2(60, 40), "bg": "bumper_color", "r": [20, 20, 0, 0], "border": 0 },
			{ "name": "rt_bg", "pos": Vector2(350, 5), "size": Vector2(60, 40), "bg": "bumper_color", "r": [20, 20, 0, 0], "border": 0 },
			{ "name": "lb", "pos": Vector2(40, 30), "size": Vector2(100, 40), "bg": "bumper_color", "r": [25, 10, 0, 10], "border": 2, "border_col": "body_color" },
			{ "name": "rb", "pos": Vector2(320, 30), "size": Vector2(100, 40), "bg": "bumper_color", "r": [10, 25, 10, 0], "border": 2, "border_col": "body_color" },
			{ "name": "body", "pos": Vector2(80, 55), "size": Vector2(300, 150), "bg": "body_color", "r": [30, 30, 60, 60], "border": 0 }, # Der reparierte Mittelteil!
			{ "name": "grip_l", "pos": Vector2(30, 80), "size": Vector2(100, 180), "bg": "side_grip_color", "r": [40, 10, 50, 20], "border": 0 },
			{ "name": "grip_r", "pos": Vector2(330, 80), "size": Vector2(100, 180), "bg": "side_grip_color", "r": [10, 40, 20, 50], "border": 0 },
			{ "name": "guide_ring", "pos": Vector2(212, 62), "size": Vector2(36, 36), "bg": "accent_color", "r": [18, 18, 18, 18], "border": 0 }
		],
		"items": [
			{ "type": "axis", "id": JOY_AXIS_TRIGGER_LEFT, "pos": Vector2(55, 0), "size": Vector2(50, 30) },
			{ "type": "axis", "id": JOY_AXIS_TRIGGER_RIGHT, "pos": Vector2(355, 0), "size": Vector2(50, 30) },
			{ "type": "btn", "id": JOY_BUTTON_LEFT_SHOULDER, "pos": Vector2(60, 35), "size": Vector2(60, 30) },
			{ "type": "btn", "id": JOY_BUTTON_RIGHT_SHOULDER, "pos": Vector2(340, 35), "size": Vector2(60, 30) },
			{ "type": "btn", "id": JOY_BUTTON_BACK, "pos": Vector2(170, 95), "size": Vector2(30, 30) },
			{ "type": "btn", "id": JOY_BUTTON_START, "pos": Vector2(260, 95), "size": Vector2(30, 30) },
			{ "type": "btn", "id": JOY_BUTTON_GUIDE, "pos": Vector2(215, 65), "size": Vector2(30, 30) },
			{ "type": "stick_cluster", "id": JOY_BUTTON_LEFT_STICK, "pos": Vector2(90, 90) },
			{ "type": "stick_cluster", "id": JOY_BUTTON_RIGHT_STICK, "pos": Vector2(290, 170) },
			{ "type": "dpad_cluster", "pos": Vector2(140, 170) },
			{ "type": "face_cluster", "pos": Vector2(370, 90) }
		]
	},
	
	DeviceThemeMapping.DeviceType.PLAYSTATION: {
		"canvas_size": Vector2(460, 280),
		"chassis": [
			{ "name": "l2_bg", "pos": Vector2(60, 0), "size": Vector2(80, 35), "bg": "bumper_color", "r": [10, 10, 0, 0], "border": 0 },
			{ "name": "r2_bg", "pos": Vector2(320, 0), "size": Vector2(80, 35), "bg": "bumper_color", "r": [10, 10, 0, 0], "border": 0 },
			{ "name": "l1_bg", "pos": Vector2(50, 30), "size": Vector2(100, 35), "bg": "bumper_color", "r": [20, 10, 0, 10], "border": 2, "border_col": "body_color" },
			{ "name": "r1_bg", "pos": Vector2(310, 30), "size": Vector2(100, 35), "bg": "bumper_color", "r": [10, 20, 10, 0], "border": 2, "border_col": "body_color" },
			{ "name": "grip_l", "pos": Vector2(20, 60), "size": Vector2(120, 200), "bg": "side_grip_color", "r": [40, 10, 50, 90], "border": 0 },
			{ "name": "grip_r", "pos": Vector2(320, 60), "size": Vector2(120, 200), "bg": "side_grip_color", "r": [10, 40, 90, 50], "border": 0 },
			{ "name": "body", "pos": Vector2(90, 50), "size": Vector2(280, 150), "bg": "body_color", "r": [10, 10, 60, 60], "border": 0 },
			{ "name": "lightbar", "pos": Vector2(150, 38), "size": Vector2(160, 4), "bg": "accent_color", "r": [2, 2, 2, 2], "border": 0 },
			{ "name": "touchpad", "pos": Vector2(150, 40), "size": Vector2(160, 90), "bg": "button_plate_color", "r": [10, 10, 15, 15], "border": 2, "border_col": "bumper_color" }
		],
		"items": [
			{ "type": "axis", "id": JOY_AXIS_TRIGGER_LEFT, "pos": Vector2(70, 0), "size": Vector2(60, 30) },
			{ "type": "axis", "id": JOY_AXIS_TRIGGER_RIGHT, "pos": Vector2(330, 0), "size": Vector2(60, 30) },
			{ "type": "btn", "id": JOY_BUTTON_LEFT_SHOULDER, "pos": Vector2(60, 35), "size": Vector2(80, 25) },
			{ "type": "btn", "id": JOY_BUTTON_RIGHT_SHOULDER, "pos": Vector2(320, 35), "size": Vector2(80, 25) },
			{ "type": "btn", "id": JOY_BUTTON_BACK, "pos": Vector2(115, 55), "size": Vector2(20, 35) },
			{ "type": "btn", "id": JOY_BUTTON_START, "pos": Vector2(325, 55), "size": Vector2(20, 35) },
			{ "type": "btn", "id": JOY_BUTTON_TOUCHPAD, "pos": Vector2(155, 45), "size": Vector2(150, 80) },
			{ "type": "btn", "id": JOY_BUTTON_GUIDE, "pos": Vector2(215, 145), "size": Vector2(30, 30) },
			{ "type": "stick_cluster", "id": JOY_BUTTON_LEFT_STICK, "pos": Vector2(150, 170) },
			{ "type": "stick_cluster", "id": JOY_BUTTON_RIGHT_STICK, "pos": Vector2(270, 170) },
			{ "type": "dpad_cluster", "pos": Vector2(80, 100) },
			{ "type": "face_cluster", "pos": Vector2(380, 100) }
		]
	},
	
	DeviceThemeMapping.DeviceType.NINTENDO_SWITCH: {
		"canvas_size": Vector2(560, 280),
		"chassis": [
			{ "name": "joy_l", "pos": Vector2(30, 30), "size": Vector2(100, 220), "bg": "accent_color", "r": [40, 0, 40, 0], "border": 0 },
			{ "name": "joy_r", "pos": Vector2(430, 30), "size": Vector2(100, 220), "bg": "accent_color", "r": [0, 40, 0, 40], "border": 0 },
			{ "name": "screen", "pos": Vector2(130, 30), "size": Vector2(300, 220), "bg": "body_color", "r": [0, 0, 0, 0], "border": 2, "border_col": "bumper_color" }
		],
		"items": [
			{ "type": "btn", "id": JOY_BUTTON_LEFT_SHOULDER, "pos": Vector2(30, 10), "size": Vector2(80, 20) },
			{ "type": "btn", "id": JOY_BUTTON_RIGHT_SHOULDER, "pos": Vector2(450, 10), "size": Vector2(80, 20) },
			{ "type": "btn", "id": JOY_BUTTON_BACK, "pos": Vector2(90, 40), "size": Vector2(20, 20) },
			{ "type": "btn", "id": JOY_BUTTON_START, "pos": Vector2(450, 40), "size": Vector2(20, 20) },
			{ "type": "stick_cluster", "id": JOY_BUTTON_LEFT_STICK, "pos": Vector2(60, 80) },
			{ "type": "stick_cluster", "id": JOY_BUTTON_RIGHT_STICK, "pos": Vector2(460, 170) },
			{ "type": "dpad_cluster", "pos": Vector2(60, 170) },
			{ "type": "face_cluster", "pos": Vector2(460, 80) }
		]
	},
	
	DeviceThemeMapping.DeviceType.NINTENDO_SWITCH_2: {
		"canvas_size": Vector2(460, 280),
		"chassis": [
			{ "name": "body", "pos": Vector2(80, 55), "size": Vector2(300, 150), "bg": "body_color", "r": [30, 30, 60, 60], "border": 0 },
			{ "name": "grip_l", "pos": Vector2(30, 80), "size": Vector2(100, 180), "bg": "side_grip_color", "r": [40, 10, 50, 20], "border": 0 },
			{ "name": "grip_r", "pos": Vector2(330, 80), "size": Vector2(100, 180), "bg": "side_grip_color", "r": [10, 40, 20, 50], "border": 0 }
		],
		"items": [
			{ "type": "stick_cluster", "id": JOY_BUTTON_LEFT_STICK, "pos": Vector2(90, 90) },
			{ "type": "stick_cluster", "id": JOY_BUTTON_RIGHT_STICK, "pos": Vector2(290, 170) },
			{ "type": "dpad_cluster", "pos": Vector2(140, 170) },
			{ "type": "face_cluster", "pos": Vector2(370, 90) }
		]
	},
	
	DeviceThemeMapping.DeviceType.NINTENDO_GAMECUBE: {
		"canvas_size": Vector2(460, 280),
		"chassis": [
			{ "name": "body", "pos": Vector2(80, 55), "size": Vector2(300, 150), "bg": "body_color", "r": [30, 30, 60, 60], "border": 0 },
			{ "name": "grip_l", "pos": Vector2(30, 80), "size": Vector2(100, 180), "bg": "side_grip_color", "r": [40, 10, 50, 20], "border": 0 },
			{ "name": "grip_r", "pos": Vector2(330, 80), "size": Vector2(100, 180), "bg": "side_grip_color", "r": [10, 40, 20, 50], "border": 0 }
		],
		"items": [
			{ "type": "axis", "id": JOY_AXIS_TRIGGER_LEFT, "pos": Vector2(55, 0), "size": Vector2(50, 30) },
			{ "type": "axis", "id": JOY_AXIS_TRIGGER_RIGHT, "pos": Vector2(355, 0), "size": Vector2(50, 30) },
			{ "type": "btn", "id": JOY_BUTTON_RIGHT_SHOULDER, "pos": Vector2(340, 35), "size": Vector2(60, 20) }, # Z-Button
			{ "type": "btn", "id": JOY_BUTTON_START, "pos": Vector2(215, 95), "size": Vector2(30, 30) },
			{ "type": "stick_cluster", "id": JOY_BUTTON_LEFT_STICK, "pos": Vector2(90, 90) },
			{ "type": "stick_cluster", "id": JOY_BUTTON_RIGHT_STICK, "pos": Vector2(290, 170) }, # C-Stick
			{ "type": "dpad_cluster", "pos": Vector2(140, 170) },
			# Eigene Face-Anordnung für Gamecube
			{ "type": "btn", "id": JOY_BUTTON_A, "pos": Vector2(360, 110), "size": Vector2(40, 40) },
			{ "type": "btn", "id": JOY_BUTTON_B, "pos": Vector2(320, 140), "size": Vector2(25, 25) },
			{ "type": "btn", "id": JOY_BUTTON_X, "pos": Vector2(410, 90), "size": Vector2(25, 25) },
			{ "type": "btn", "id": JOY_BUTTON_Y, "pos": Vector2(350, 70), "size": Vector2(25, 25) }
		]
	},
	
	DeviceThemeMapping.DeviceType.NINTENDO_WII_U: {
		"canvas_size": Vector2(560, 280),
		"chassis": [
			{ "name": "body", "pos": Vector2(20, 20), "size": Vector2(520, 240), "bg": "body_color", "r": [20, 20, 20, 20], "border": 0 },
			{ "name": "screen", "pos": Vector2(140, 40), "size": Vector2(280, 160), "bg": "bumper_color", "r": [5, 5, 5, 5], "border": 2, "border_col": "side_grip_color" }
		],
		"items": [
			{ "type": "stick_cluster", "id": JOY_BUTTON_LEFT_STICK, "pos": Vector2(60, 60) },
			{ "type": "stick_cluster", "id": JOY_BUTTON_RIGHT_STICK, "pos": Vector2(460, 60) },
			{ "type": "dpad_cluster", "pos": Vector2(60, 160) },
			{ "type": "face_cluster", "pos": Vector2(460, 160) }
		]
	},
	
	DeviceThemeMapping.DeviceType.STEAM_CONTROLLER: {
		"canvas_size": Vector2(460, 280),
		"chassis": [
			{ "name": "body", "pos": Vector2(50, 50), "size": Vector2(360, 160), "bg": "body_color", "r": [40, 40, 80, 80], "border": 0 },
			{ "name": "pad_l", "pos": Vector2(60, 60), "size": Vector2(120, 120), "bg": "button_plate_color", "r": [60, 60, 60, 60], "border": 2, "border_col": "bumper_color" },
			{ "name": "pad_r", "pos": Vector2(280, 60), "size": Vector2(120, 120), "bg": "button_plate_color", "r": [60, 60, 60, 60], "border": 2, "border_col": "bumper_color" }
		],
		"items": [
			{ "type": "stick_cluster", "id": JOY_BUTTON_LEFT_STICK, "pos": Vector2(140, 200) },
			{ "type": "face_cluster", "pos": Vector2(320, 200) }
		]
	},

	DeviceThemeMapping.DeviceType.STEAM_CONTROLLER_2: {
		"canvas_size": Vector2(460, 280),
		"chassis": [
			{ "name": "body", "pos": Vector2(50, 50), "size": Vector2(360, 160), "bg": "body_color", "r": [40, 40, 80, 80], "border": 0 },
			{ "name": "pad_l", "pos": Vector2(80, 60), "size": Vector2(100, 100), "bg": "button_plate_color", "r": [50, 50, 50, 50], "border": 0 },
			{ "name": "pad_r", "pos": Vector2(280, 60), "size": Vector2(100, 100), "bg": "button_plate_color", "r": [50, 50, 50, 50], "border": 0 }
		],
		"items": [
			{ "type": "stick_cluster", "id": JOY_BUTTON_LEFT_STICK, "pos": Vector2(120, 180) },
			{ "type": "stick_cluster", "id": JOY_BUTTON_RIGHT_STICK, "pos": Vector2(300, 180) },
			{ "type": "dpad_cluster", "pos": Vector2(50, 120) },
			{ "type": "face_cluster", "pos": Vector2(370, 120) }
		]
	},

	DeviceThemeMapping.DeviceType.STEAM_DECK: {
		"canvas_size": Vector2(700, 300),
		"chassis": [
			{ "name": "body", "pos": Vector2(20, 20), "size": Vector2(660, 260), "bg": "body_color", "r": [30, 30, 50, 50], "border": 0 },
			{ "name": "screen", "pos": Vector2(160, 40), "size": Vector2(380, 220), "bg": "bumper_color", "r": [5, 5, 5, 5], "border": 0 },
			{ "name": "pad_l", "pos": Vector2(40, 150), "size": Vector2(80, 80), "bg": "button_plate_color", "r": [10, 10, 10, 10], "border": 0 },
			{ "name": "pad_r", "pos": Vector2(580, 150), "size": Vector2(80, 80), "bg": "button_plate_color", "r": [10, 10, 10, 10], "border": 0 }
		],
		"items": [
			{ "type": "stick_cluster", "id": JOY_BUTTON_LEFT_STICK, "pos": Vector2(60, 70) },
			{ "type": "stick_cluster", "id": JOY_BUTTON_RIGHT_STICK, "pos": Vector2(600, 70) },
			{ "type": "dpad_cluster", "pos": Vector2(110, 120) },
			{ "type": "face_cluster", "pos": Vector2(550, 120) }
		]
	}
}


func _ready() -> void:
	if build_on_ready:
		_build_block()


func _build_block() -> void:
	for child in get_children():
		child.queue_free()
	registered_buttons.clear()
	
	# Fallback für unbekannte oder None Typen
	if not CONTROLLER_LAYOUTS.has(controller_type):
		return
		
	var active_layout: Dictionary = CONTROLLER_LAYOUTS[controller_type]
	var base_size: Vector2 = active_layout["canvas_size"] * controller_scale
	
	custom_minimum_size = base_size + Vector2(margin_left + margin_right, margin_top + margin_bottom)
	
	var margin_container = MarginContainer.new()
	margin_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin_container.add_theme_constant_override("margin_top", margin_top)
	margin_container.add_theme_constant_override("margin_bottom", margin_bottom)
	margin_container.add_theme_constant_override("margin_left", margin_left)
	margin_container.add_theme_constant_override("margin_right", margin_right)
	add_child(margin_container)
	
	var center_node = CenterContainer.new()
	center_node.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin_container.add_child(center_node)
	
	var canvas = Control.new()
	canvas.custom_minimum_size = base_size
	center_node.add_child(canvas)
	
	_build_chassis(canvas, active_layout["chassis"])
	
	if not skip_buttons:
		for item_data in active_layout["items"]:
			if item_data["type"] == "stick_cluster":
				_create_stick_cluster(item_data, canvas)
			elif item_data["type"] == "dpad_cluster":
				_create_dpad_cluster(item_data, canvas)
			elif item_data["type"] == "face_cluster":
				_create_face_cluster(item_data, canvas)
			else:
				var original_size: Vector2 = item_data["size"] * controller_scale
				var original_pos: Vector2 = item_data["pos"] * controller_scale
				var min_edge: float = min(original_size.x, original_size.y)
				var square_size := Vector2(min_edge, min_edge)
				var offset := (original_size - square_size) / 2.0
				_create_controller_button(item_data, original_pos + offset, square_size, canvas)
		
	layout_built.emit()


func _build_chassis(parent_canvas: Control, chassis_list: Array) -> void:
	var color_map: Dictionary = {
		"body_color": body_color,
		"button_plate_color": button_plate_color,
		"side_grip_color": side_grip_color,
		"bumper_color": bumper_color,
		"accent_color": accent_color
	}
	
	for part in chassis_list:
		var panel = Panel.new()
		panel.name = part["name"]
		panel.position = part["pos"] * controller_scale
		panel.size = part["size"] * controller_scale
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		
		var sb = StyleBoxFlat.new()
		sb.bg_color = color_map[part["bg"]]
		sb.anti_aliasing = true 
		
		var radii: Array = part["r"]
		sb.corner_radius_top_left = int(radii[0] * controller_scale)
		sb.corner_radius_top_right = int(radii[1] * controller_scale)
		sb.corner_radius_bottom_left = int(radii[2] * controller_scale)
		sb.corner_radius_bottom_right = int(radii[3] * controller_scale)
		
		if part["border"] > 0:
			var b_width = int(part["border"] * controller_scale)
			sb.border_width_left = b_width
			sb.border_width_right = b_width
			sb.border_width_top = b_width
			sb.border_width_bottom = b_width
			sb.border_color = color_map[part["border_col"]]
				
		panel.add_theme_stylebox_override("panel", sb)
		parent_canvas.add_child(panel)


# ==============================================================================
# --- CLUSTER GENERATOREN ---
# ==============================================================================
func _create_stick_cluster(data: Dictionary, parent: Control) -> void:
	var is_left = (data["id"] == JOY_BUTTON_LEFT_STICK)
	var c_pos = data["pos"] * controller_scale
	
	var c_size = Vector2(40, 40) * controller_scale
	var a_size = Vector2(30, 30) * controller_scale
	
	# Zentrum (L3/R3)
	_create_controller_button({ "type": "btn", "id": data["id"] }, c_pos, c_size, parent)
	
	# Achsen (+ Anordnung drumherum)
	var ax_x = JOY_AXIS_LEFT_X if is_left else JOY_AXIS_RIGHT_X
	var ax_y = JOY_AXIS_LEFT_Y if is_left else JOY_AXIS_RIGHT_Y
	
	var offset_up = Vector2(5, -30) * controller_scale
	var offset_down = Vector2(5, 40) * controller_scale
	var offset_left = Vector2(-30, 5) * controller_scale
	var offset_right = Vector2(40, 5) * controller_scale
	
	_create_controller_button({ "type": "axis", "id": ax_y, "val": -1.0 }, c_pos + offset_up, a_size, parent)
	_create_controller_button({ "type": "axis", "id": ax_y, "val": 1.0 }, c_pos + offset_down, a_size, parent)
	_create_controller_button({ "type": "axis", "id": ax_x, "val": -1.0 }, c_pos + offset_left, a_size, parent)
	_create_controller_button({ "type": "axis", "id": ax_x, "val": 1.0 }, c_pos + offset_right, a_size, parent)


func _create_dpad_cluster(data: Dictionary, parent: Control) -> void:
	var c_pos = data["pos"] * controller_scale
	var size = Vector2(30, 30) * controller_scale
	var span = 30.0 * controller_scale
	
	_create_controller_button({ "type": "btn", "id": JOY_BUTTON_DPAD_UP }, c_pos + Vector2(0, -span), size, parent)
	_create_controller_button({ "type": "btn", "id": JOY_BUTTON_DPAD_DOWN }, c_pos + Vector2(0, span), size, parent)
	_create_controller_button({ "type": "btn", "id": JOY_BUTTON_DPAD_LEFT }, c_pos + Vector2(-span, 0), size, parent)
	_create_controller_button({ "type": "btn", "id": JOY_BUTTON_DPAD_RIGHT }, c_pos + Vector2(span, 0), size, parent)


func _create_face_cluster(data: Dictionary, parent: Control) -> void:
	var c_pos = data["pos"] * controller_scale
	var size = Vector2(30, 30) * controller_scale
	var span = 30.0 * controller_scale
	
	_create_controller_button({ "type": "btn", "id": JOY_BUTTON_Y }, c_pos + Vector2(0, -span), size, parent)
	_create_controller_button({ "type": "btn", "id": JOY_BUTTON_A }, c_pos + Vector2(0, span), size, parent)
	_create_controller_button({ "type": "btn", "id": JOY_BUTTON_X }, c_pos + Vector2(-span, 0), size, parent)
	_create_controller_button({ "type": "btn", "id": JOY_BUTTON_B }, c_pos + Vector2(span, 0), size, parent)


# ==============================================================================
# --- BASIS BUTTON GENERATOR ---
# ==============================================================================
func _create_controller_button(btn_data: Dictionary, pos: Vector2, btn_size: Vector2, target_parent: Control) -> Control:
	var btn: Control = PROMPT_BUTTON_SCENE.instantiate()
	btn.position = pos
	btn.size = btn_size
	btn.custom_minimum_size = btn_size
	btn.expand_icon = true
	btn.set_anchors_preset(Control.PRESET_TOP_LEFT)
	
	var empty_style = StyleBoxEmpty.new()
	btn.add_theme_stylebox_override("normal", empty_style)
	btn.add_theme_stylebox_override("hover", empty_style)
	btn.add_theme_stylebox_override("pressed", empty_style)
	btn.add_theme_stylebox_override("disabled", empty_style)
	btn.add_theme_stylebox_override("focus", empty_style)
	
	var listen_event: InputEvent
	var visual_event: InputEvent
	var registry_key: int = btn_data["id"]
	
	if btn_data["type"] == "axis":
		var ax = InputEventJoypadMotion.new()
		ax.axis = btn_data["id"]
		ax.axis_value = btn_data.get("val", 1.0)
		listen_event = ax
		visual_event = ax.duplicate()
	else:
		var btn_ev = InputEventJoypadButton.new()
		btn_ev.button_index = btn_data["id"]
		listen_event = btn_ev
		visual_event = btn_ev.duplicate()
	
	if not registered_buttons.has(registry_key):
		registered_buttons[registry_key] = [] as Array[Control]
	registered_buttons[registry_key].append(btn)
		
	# Nutzt das gewählte Device direkt als Icon-Referenz!
	btn.force_device_type = controller_type as int
	
	btn.setup(listen_event, false, false, button_display_mode, button_style_index, 1, true, visual_event)
	target_parent.add_child(btn)
	
	return btn
