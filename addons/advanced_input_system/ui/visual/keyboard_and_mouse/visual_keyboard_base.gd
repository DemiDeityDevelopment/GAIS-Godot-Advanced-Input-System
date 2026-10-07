extends Control
class_name VisualKeyboardBase

# ==============================================================================
# --- SIGNALE ---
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
## NEU: Wenn false, bleibt der Platz der -1 Zeile erhalten, aber die Tasten verschwinden!
@export var show_top_row_keys: bool = true 
@export var key_display_mode: int = 0
@export var key_style_index: int = 0

const KEYBOARD_KEY: PackedScene = preload("res://addons/advanced_input_system/ui/components/prompt_key_button.tscn")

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


func _create_button(physical_key_enum: Key, visual_key_enum: Key, pos: Vector2, btn_size: Vector2, is_prompt: bool, target_parent: Control) -> Control:
	var btn: Control = KEYBOARD_KEY.instantiate() as PromptKeyButton
	btn.position = pos
	btn.size = btn_size
	btn.custom_minimum_size = btn_size
	btn.expand_icon = true
	btn.set_anchors_preset(Control.PRESET_TOP_LEFT)
	
	var listen_event: InputEventKey = InputEventKey.new()
	var visual_event: InputEventKey = InputEventKey.new()
	
	# 1. Das Listen-Event bekommt IMMER den echten Code, damit der Manager ihn findet!
	listen_event.physical_keycode = physical_key_enum 
	
	if is_prompt:
		# Normale Taste: Zeigt ihr reguläres Icon an
		visual_event.physical_keycode = visual_key_enum
	else:
		# Dummy Taste: Nutzt KEY_NONE für das Visual Event -> Löst deinen Stealth-Mode aus!
		visual_event.physical_keycode = KEY_NONE
		btn.focus_mode = Control.FOCUS_NONE 
		#btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
		
	# 2. In die Registry tragen wir den Button unter seinem normalen visual_key_enum ein
	# (Dadurch landen der echte Enter-Button und der Dummy gemeinsam in derselben Liste)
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
# --- NEU: ZENTRALER LAYOUT FILTER ---
# ==============================================================================
func _prepare_layout(layout: Dictionary) -> Dictionary:
	var active_layout = layout.duplicate(true)
	# Wenn die Tasten verborgen werden sollen, ersetzen wir die -1 Zeile zentral!
	if not show_top_row_keys and active_layout.has(-1):
		active_layout[-1] = [KEY_NONE] as Array[Key]
	return active_layout
