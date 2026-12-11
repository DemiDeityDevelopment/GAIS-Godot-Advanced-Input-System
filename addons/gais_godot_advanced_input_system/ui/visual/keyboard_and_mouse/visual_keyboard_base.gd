extends Control
class_name GaisVisualKeyboardBase

# ==============================================================================
# --- SIGNALS ---
# ==============================================================================
signal layout_built

@export_category("Keyboard Settings")
@export var base_key_size: float = 48.0
@export var keyboard_scale: float = 1.0
@export var gap: Vector2 = Vector2(4.0, 4.0)
@export var function_row_gap: float = 24.0

@export_category("Margins")
@export var margin_top: float = 8.0
@export var margin_bottom: float = 8.0
@export var margin_left: float = 8.0
@export var margin_right: float = 8.0

@export_category("Display Settings")
@export var show_function_row: bool = true
## If false, the space of the -1 row is kept, but the keys disappear.
@export var show_top_row_keys: bool = true 
@export var key_display_mode: int = 0
@export var key_style_index: int = 0

const KEYBOARD_KEY: PackedScene = preload("res://addons/gais_godot_advanced_input_system/ui/components/prompt_key_button.tscn")

var key_weights: Dictionary[Key, float] = {
	KEY_ESCAPE: 1.0, 
	KEY_BACKSPACE: 2.0,
	KEY_TAB: 1.5,
	KEY_ENTER: 1.5, 
	KEY_CAPSLOCK: 1.75,
	KEY_BACKSLASH: 1.0, 
	KEY_SHIFT: 1.25, 
	KEY_CTRL: 1.5,
	KEY_META: 1.25,
	KEY_ALT: 1.25,
	KEY_SPACE: 7.0,
	KEY_MENU: 1.25,
	KEY_KP_0: 2.0,
	KEY_NONE: 0.5 
}

var registered_buttons: Dictionary[Key,Array] = {}

func _ready() -> void:
	scale = Vector2(keyboard_scale, keyboard_scale)


## key_location: LEFT/RIGHT for duplicate modifier keys (Shift, Ctrl, Alt, Win), so only the pressed side lights up.
func _create_button(physical_key_enum: Key, visual_key_enum: Key, pos: Vector2, btn_size: Vector2, is_prompt: bool, target_parent: Control, key_location: KeyLocation = KEY_LOCATION_UNSPECIFIED) -> Control:
	var btn: Control = KEYBOARD_KEY.instantiate() as GaisPromptKeyButton
	btn.position = pos
	btn.size = btn_size
	btn.custom_minimum_size = btn_size
	btn.expand_icon = true
	btn.set_anchors_preset(Control.PRESET_TOP_LEFT)
	
	var listen_event: InputEventKey = InputEventKey.new()
	var visual_event: InputEventKey = InputEventKey.new()
	
	# 1. The list event ALWAYS gets the real code so the manager finds it
	listen_event.physical_keycode = physical_key_enum 
	listen_event.location = key_location
	
	if is_prompt:
		# Normal key: shows its regular icon.
		# visual_key_enum is already the layout key (e.g. Z at the QWERTZ Y position),
		# so it is used as keycode and NOT as physical_keycode, otherwise the GaisDeviceManager
		# would translate it into the layout a second time.
		visual_event.keycode = visual_key_enum
	else:
		# Dummy key: uses KEY_NONE for the visual event -> hidden (stealth mode)
		visual_event.physical_keycode = KEY_NONE
		btn.focus_mode = Control.FOCUS_NONE 
		#btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
		
	# 2. Register the button under its normal visual_key_enum
	# (so the real Enter button and the dummy end up in the same list)
	if visual_key_enum != KEY_NONE:
		if not registered_buttons.has(visual_key_enum):
			registered_buttons[visual_key_enum] = [] as Array[Control]
		registered_buttons[visual_key_enum].append(btn)
		
	btn.force_device_type = 0 
	
	btn.setup(listen_event, false, false, key_display_mode, key_style_index, 1, true, visual_event)
	target_parent.add_child(btn)
	
	return btn


func _resize_container(max_x: float, max_y: float) -> void:
	custom_minimum_size = Vector2(max_x, max_y)
	size = Vector2(max_x, max_y)

func _finalize_build() -> void:
	layout_built.emit()

func _flatten_corners(btn: Control, flat_tl: bool, flat_tr: bool, flat_br: bool, flat_bl: bool) -> void:
	var states = ["normal", "hover", "pressed", "focus"]
	for state in states:
		var sb = btn.get_theme_stylebox(state)
		if sb and sb is StyleBoxFlat:
			var new_sb = sb.duplicate() as StyleBoxFlat
			if flat_tl: new_sb.corner_radius_top_left = 0
			if flat_tr: new_sb.corner_radius_top_right = 0
			if flat_br: new_sb.corner_radius_bottom_right = 0
			if flat_bl: new_sb.corner_radius_bottom_left = 0
			btn.add_theme_stylebox_override(state, new_sb)

# ==============================================================================
# --- CENTRAL LAYOUT FILTER ---
# ==============================================================================
func _prepare_layout(layout: Dictionary) -> Dictionary:
	var active_layout = layout.duplicate(true)
	# If the keys should be hidden, replace the -1 row here
	if not show_top_row_keys and active_layout.has(-1):
		active_layout[-1] = [KEY_NONE] as Array[Key]
	return active_layout
