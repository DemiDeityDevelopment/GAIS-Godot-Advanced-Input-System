extends Button
class_name GaisPromptMainButton

signal request_add
signal request_remove_last
signal request_focus_first_key 
signal request_reset_all
signal request_delete_all 

const ACTION_PLUS: StringName = &"ui_plus"
const ACTION_MINUS: StringName = &"ui_minus"
const ACTION_SELECT: StringName = &"ui_select"
const ACTION_RESET: StringName = &"ui_reset"
const ACTION_DELETE: StringName = &"ui_delete" 

@export_group("Press Colors")
@export var use_custom_colors: bool = true
@export var pressed_bg_color: Color = Color(0.0, 1.0, 0.0)   # Default: green
@export var pressed_text_color: Color = Color(0.0, 0.0, 0.0, 1.0) # Default: black

var action_name: StringName = &""
## Local multiplayer: light up only for this GaisLocalPlayers player's input (-1 = any input)
var local_player: int = -1
var allow_editing: bool = false
var _is_currently_pressed: bool = false
var _flash_timer: float = 0.0

# Own StyleBox for the colored background
var _custom_stylebox: StyleBoxFlat


func _ready() -> void:
	# Prepare the color area once at start
	_custom_stylebox = StyleBoxFlat.new()
	_custom_stylebox.corner_radius_top_left = 4
	_custom_stylebox.corner_radius_top_right = 4
	_custom_stylebox.corner_radius_bottom_left = 4
	_custom_stylebox.corner_radius_bottom_right = 4
	
	# --- Copy margins ---
	# Get the button's original default style...
	var default_style: StyleBox = get_theme_stylebox("normal")
	if default_style:
		# ...and copy its exact margins to the new box
		_custom_stylebox.content_margin_left = default_style.content_margin_left
		_custom_stylebox.content_margin_right = default_style.content_margin_right
		_custom_stylebox.content_margin_top = default_style.content_margin_top
		_custom_stylebox.content_margin_bottom = default_style.content_margin_bottom
	
	pressed.connect(func() -> void: request_focus_first_key.emit())


func setup(p_action: StringName, p_allow_edit: bool) -> void:
	action_name = p_action
	allow_editing = p_allow_edit
	
	focus_mode = Control.FOCUS_ALL if allow_editing else Control.FOCUS_NONE
	toggle_mode = true
	button_mask = MOUSE_BUTTON_MASK_LEFT if allow_editing else 0
	mouse_filter = Control.MOUSE_FILTER_PASS


func _process(delta: float) -> void:
	if action_name == &"": return
	
	var is_pressed: bool
	var just_pressed: bool
	var local_players: Node = get_node_or_null(^"/root/GaisLocalPlayers") if local_player >= 0 else null
	if local_players and local_players.has_player(local_player):
		is_pressed = local_players.is_action_pressed(local_player, action_name)
		just_pressed = local_players.is_action_just_pressed(local_player, action_name)
	else:
		is_pressed = Input.is_action_pressed(action_name)
		just_pressed = Input.is_action_just_pressed(action_name)
	
	if just_pressed:
		_flash_timer = 0.2 
		
	if _flash_timer > 0.0:
		_flash_timer -= delta
		is_pressed = true 
		
	if is_pressed != _is_currently_pressed:
		_is_currently_pressed = is_pressed
		button_pressed = is_pressed
		
		# Control text and background separately
		if use_custom_colors:
			if is_pressed:
				_custom_stylebox.bg_color = pressed_bg_color
				
				add_theme_stylebox_override("normal", _custom_stylebox)
				add_theme_stylebox_override("hover", _custom_stylebox)
				add_theme_stylebox_override("pressed", _custom_stylebox)
				add_theme_stylebox_override("focus", _custom_stylebox)
				
				add_theme_color_override("font_color", pressed_text_color)
				add_theme_color_override("font_focus_color", pressed_text_color)
				add_theme_color_override("font_pressed_color", pressed_text_color)
				add_theme_color_override("font_hover_color", pressed_text_color)
			else:
				remove_theme_stylebox_override("normal")
				remove_theme_stylebox_override("hover")
				remove_theme_stylebox_override("pressed")
				remove_theme_stylebox_override("focus")
				
				remove_theme_color_override("font_color")
				remove_theme_color_override("font_focus_color")
				remove_theme_color_override("font_pressed_color")
				remove_theme_color_override("font_hover_color")


func _gui_input(event: InputEvent) -> void:
	if not allow_editing:
		return
		
	if event.is_action_pressed(ACTION_PLUS):
		request_add.emit()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(ACTION_MINUS):
		request_remove_last.emit()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(ACTION_SELECT): 
		request_focus_first_key.emit()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(ACTION_RESET):
		request_reset_all.emit()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(ACTION_DELETE): 
		request_delete_all.emit()
		get_viewport().set_input_as_handled()
