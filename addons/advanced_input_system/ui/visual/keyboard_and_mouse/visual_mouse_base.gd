extends Control
class_name VisualMouseBase

signal layout_built

const MOUSE_BUTTON_SCENE = preload("uid://bolv46kfkqs6") # Passe die UID/Pfad an!

@export_category("Mouse Visual Settings")
@export var button_display_mode: int = 1
@export var button_style_index: int = 0
@export var build_on_ready: bool = false
@export var mouse_scale: float = 1.0

# --- Schalter zum Deaktivieren der Buttons ---
## Wenn true, wird das Gehäuse gezeichnet, aber keine funktionalen Tasten-Buttons instanziiert
@export var skip_buttons: bool = false

# --- Margins für alle 4 Richtungen ---
@export_group("Margin Settings")
@export var margin_top: int = 0
@export var margin_bottom: int = 0
@export var margin_left: int = 0
@export var margin_right: int = 0

@export_group("Mouse Body Styling")
@export var hide_side_buttons: bool = false
@export var swap_thumb_buttons: bool = false

@export var body_color: Color = Color(0.12, 0.12, 0.13, 1.0)
@export var button_plate_color: Color = Color(0.16, 0.16, 0.17, 1.0)
@export var side_grip_color: Color = Color(0.08, 0.08, 0.09, 1.0)
@export var wheel_track_color: Color = Color(0.05, 0.05, 0.05, 1.0)
@export var accent_color: Color = Color(0.0, 0.8, 1.0, 1.0)
@export var logo_color: Color = Color(0.3, 0.3, 0.3, 0.8)

var registered_buttons: Dictionary[MouseButton,Array] = {}

# ==============================================================================
# --- CONST BLUEPRINTS ---
# ==============================================================================
const MOUSE_LAYOUT: Array[Dictionary] = [
	{ "id": MOUSE_BUTTON_LEFT,       "pos": Vector2(50, 20),   "size": Vector2(60, 100) },
	{ "id": MOUSE_BUTTON_RIGHT,      "pos": Vector2(150, 20),  "size": Vector2(60, 100) },
	{ "id": MOUSE_BUTTON_MIDDLE,     "pos": Vector2(115, 40),  "size": Vector2(30, 40) },
	{ "id": MOUSE_BUTTON_WHEEL_UP,   "pos": Vector2(115, 10),  "size": Vector2(30, 25) },
	{ "id": MOUSE_BUTTON_WHEEL_DOWN, "pos": Vector2(115, 85),  "size": Vector2(30, 25) },
	{ "id": MOUSE_BUTTON_XBUTTON1,   "pos": Vector2(15, 60),   "size": Vector2(30, 40) },
	{ "id": MOUSE_BUTTON_XBUTTON2,   "pos": Vector2(15, 105),  "size": Vector2(30, 40) } 
]

const CHASSIS_BLUEPRINT: Array[Dictionary] = [
	{ "name": "grip",    "pos": Vector2(0, 50),   "size": Vector2(70, 140),  "bg": "side_grip_color",    "r": [40, 0, 70, 0],   "border": 0 },
	{ "name": "body",    "pos": Vector2(40, 10),  "size": Vector2(180, 250), "bg": "body_color",         "r": [70, 70, 90, 90], "border": 10 },
	{ "name": "l_click", "pos": Vector2(44, 14),  "size": Vector2(84, 110),  "bg": "button_plate_color", "r": [60, 10, 20, 10], "border": 0 },
	{ "name": "r_click", "pos": Vector2(132, 14), "size": Vector2(84, 110),  "bg": "button_plate_color", "r": [10, 60, 10, 20], "border": 0 },
	{ "name": "accent",  "pos": Vector2(120, 135), "size": Vector2(20, 3),   "bg": "accent_color",       "r": [2, 2, 2, 2],     "border": 0 },
	{ "name": "track",   "pos": Vector2(115, 10), "size": Vector2(30, 105),  "bg": "wheel_track_color",  "r": [10, 10, 15, 15], "border": 0 },
	{ "name": "wheel",   "pos": Vector2(120, 30), "size": Vector2(20, 50),   "bg": "body_color",         "r": [10, 10, 10, 10], "border": 2, "border_col": "accent_color" },
	{ "name": "logo",    "pos": Vector2(115, 180),"size": Vector2(30, 35),   "bg": "logo_color",         "r": [5, 5, 15, 15],   "border": 0 }
]


func _ready() -> void:
	if build_on_ready:
		_build_block()


func _build_block() -> void:
	for child in get_children():
		child.queue_free()
	registered_buttons.clear()
	
	# ==========================================================================
	# NEU: Dynamische Symmetrie- und Offset-Berechnung
	# ==========================================================================
	var base_width: float = 260.0 # 220 Basis + 40 Puffer rechts für perfekte Symmetrie
	var x_offset: float = 0.0
	
	if hide_side_buttons:
		base_width = 180.0 # Exakte Breite des Hauptgehäuses ohne Seitenteile
		x_offset = -40.0   # Verschiebt alles nach links, um den leeren Raum zu killen
		
	var base_size = Vector2(base_width, 260.0) * mouse_scale
	custom_minimum_size = base_size + Vector2(margin_left + margin_right, margin_top + margin_bottom)
	
	# 1. MarginContainer
	var margin_container = MarginContainer.new()
	margin_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin_container.add_theme_constant_override("margin_top", margin_top)
	margin_container.add_theme_constant_override("margin_bottom", margin_bottom)
	margin_container.add_theme_constant_override("margin_left", margin_left)
	margin_container.add_theme_constant_override("margin_right", margin_right)
	add_child(margin_container)
	
	# 2. CenterContainer (Zentriert die berechnete Canvas perfekt im gelben Panel)
	var center_node = CenterContainer.new()
	center_node.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin_container.add_child(center_node)
	
	var mouse_canvas = Control.new()
	mouse_canvas.custom_minimum_size = base_size
	center_node.add_child(mouse_canvas)
	
	# Gehäuse mit dynamischem X-Offset bauen
	_build_chassis_from_blueprint(mouse_canvas, x_offset)
	
	# 3. Tasten-Buttons mit dynamischem X-Offset bauen
	if not skip_buttons:
		for btn_data in MOUSE_LAYOUT:
			var btn_id: int = btn_data["id"]
			
			if hide_side_buttons and (btn_id == MOUSE_BUTTON_XBUTTON1 or btn_id == MOUSE_BUTTON_XBUTTON2):
				continue
			
			if swap_thumb_buttons:
				if btn_id == MOUSE_BUTTON_XBUTTON1:
					btn_id = MOUSE_BUTTON_XBUTTON2
				elif btn_id == MOUSE_BUTTON_XBUTTON2:
					btn_id = MOUSE_BUTTON_XBUTTON1
			
			# Berechnet das 1:1 Verhältnis inklusive dem X-Offset
			var original_size: Vector2 = btn_data["size"] * mouse_scale
			var original_pos: Vector2 = (btn_data["pos"] + Vector2(x_offset, 0)) * mouse_scale
			
			var min_edge: float = min(original_size.x, original_size.y)
			var square_size := Vector2(min_edge, min_edge)
			
			var offset := (original_size - square_size) / 2.0
			var final_pos: Vector2 = original_pos + offset
			
			_create_mouse_button(btn_id, final_pos, square_size, mouse_canvas)
		
	layout_built.emit()


func _build_chassis_from_blueprint(parent_canvas: Control, x_offset: float) -> void:
	var color_map: Dictionary = {
		"body_color": body_color,
		"button_plate_color": button_plate_color,
		"side_grip_color": side_grip_color,
		"wheel_track_color": wheel_track_color,
		"accent_color": accent_color,
		"logo_color": logo_color
	}
	
	for part in CHASSIS_BLUEPRINT:
		if hide_side_buttons and part["name"] == "grip":
			continue
			
		var panel = Panel.new()
		panel.name = part["name"]
		# NEU: Der X-Offset wird vor der Skalierung auf die Position gerechnet
		panel.position = (part["pos"] + Vector2(x_offset, 0)) * mouse_scale
		panel.size = part["size"] * mouse_scale
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		
		var sb = StyleBoxFlat.new()
		sb.bg_color = color_map[part["bg"]]
		
		var radii: Array = part["r"]
		sb.corner_radius_top_left = int(radii[0] * mouse_scale)
		sb.corner_radius_top_right = int(radii[1] * mouse_scale)
		sb.corner_radius_bottom_left = int(radii[2] * mouse_scale)
		sb.corner_radius_bottom_right = int(radii[3] * mouse_scale)
		
		if part["border"] > 0:
			if part.has("border_col"):
				sb.border_width_left = int(part["border"] * mouse_scale)
				sb.border_width_right = int(part["border"] * mouse_scale)
				sb.border_width_top = int(part["border"] * mouse_scale)
				sb.border_width_bottom = int(part["border"] * mouse_scale)
				sb.border_color = color_map[part["border_col"]]
			else:
				sb.border_width_bottom = int(part["border"] * mouse_scale)
				sb.border_color = Color(0.0, 0.0, 0.0, 0.3)
				
		panel.add_theme_stylebox_override("panel", sb)
		parent_canvas.add_child(panel)


func _create_mouse_button(button_enum: MouseButton, pos: Vector2, btn_size: Vector2, target_parent: Control) -> Control:
	var btn: Control = MOUSE_BUTTON_SCENE.instantiate() as PromptKeyButton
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
