@tool
extends Node
class_name GaisComboEditList

# --- IMPORTANT: adjust this path to where your GaisComboEditPrompt scene is stored ---
const PROMPT_SCENE = preload("res://addons/gais_godot_advanced_input_system/ui/prompts/combo_edit_prompt.tscn")

@export_category("Node References")
## The container (VBoxContainer or HBoxContainer) the rows are added to.
@export var list_container: BoxContainer 

@export_category("Global UI Buttons")
## A button that resets ALL generated actions in the list to their defaults.
@export var btn_reset_all: Button
## A button that sets ALL generated actions in the list to "unbound".
@export var btn_delete_all: Button

@export_category("Action Generation")
## "VIP list": actions in here are ALWAYS generated and ignore the filter.
@export var specific_actions: Array[StringName] = []

## Turns the filter system on or off.
@export var use_filter: bool = true
## WHITELIST: only combos starting with one of these strings are generated.
@export var required_prefixes: Array[String] = ["combo_"]

## Local multiplayer: the rows edit the combos of this player.
## Player number: 1 = player 1, 2 = player 2, ... 0 = single player (global combos).
@export_range(0, 8) var player_number: int = 0
## GaisLocalPlayers index of player_number for code (0 = player 1, -1 = single player)
var local_player: int:
	get:
		return player_number - 1
	set(value):
		player_number = maxi(value, -1) + 1

@export_category("Global Overrides")
## Should all generated rows be editable?
@export var allow_editing_all: bool = true
## Allows global resets on all rows
@export var allow_reset_all: bool = true

@export_category("Focus Navigation")
## Connects the first and the last element in scroll direction.
@export var loop_focus: bool = true
## Passed to every row (loop_steps): true = the step buttons of a row form a ring; false = at the
## row's edge the focus leaves sideways (e.g. to the next column, see
## GaisLocalPlayerFocus.link_columns())
@export var loop_row_buttons: bool = true

@export_group("External Neighbors")
@export var neighbor_top: Control
@export var neighbor_bottom: Control
@export var neighbor_left: Control
@export var neighbor_right: Control
@export var neighbor_prev: Control 
@export var neighbor_next: Control

var _generated_prompts: Array[GaisComboEditPrompt] = []
var _built: bool = false


## The rows were (re)built (deferred after _ready). rows = get_rows().
signal rows_built(rows: Array)


## The generated rows, top to bottom (empty until rows_built). For own focus links, e.g.
## GaisLocalPlayerFocus.link_columns([[this_list], [other_list, back_button]]).
func get_rows() -> Array:
	var rows: Array = []
	rows.append_array(_generated_prompts)
	return rows


## true once the rows exist (else wait for rows_built)
func is_built() -> bool:
	return _built



## The GaisComboManager autoload, or null when it was removed (Project Settings -> Globals).
## Looked up by path so this script also compiles without the autoload.
var _combo_manager:
	get:
		return get_node_or_null(^"/root/GaisComboManager") if is_inside_tree() else null

func _ready() -> void:
	# @tool only for the configuration warnings in the editor: do not run runtime logic in the editor
	if Engine.is_editor_hint():
		return
	
	if not list_container:
		push_warning("GaisComboEditList: no list_container assigned. Aborting.")
		return
		
	# Connect the buttons to the master functions
	if btn_reset_all:
		btn_reset_all.pressed.connect(reset_all_actions_in_list)
	if btn_delete_all:
		btn_delete_all.pressed.connect(delete_all_actions_in_list)
		
	call_deferred("_generate_list")


func _get_configuration_warnings() -> PackedStringArray:
	var warnings: PackedStringArray = []
	if not list_container:
		warnings.append("The list container is missing. Please assign a BoxContainer (VBox or HBox).")
	return warnings


func _generate_list() -> void:
	if not list_container:
		return
		
	# 1. Delete the old content (if any)
	for child in list_container.get_children():
		child.queue_free()
	_generated_prompts.clear()
	
	# 2. Collect actions (VIP logic)
	var actions_to_build: Array[StringName] = []
	
	for action in specific_actions:
		if not actions_to_build.has(action):
			actions_to_build.append(action)
	
	# The difference: whitelist logic
	if _combo_manager:
		var all_combos: Array[StringName] = _combo_manager.get_combo_names()
		for action: StringName in all_combos:
			# Already added through specific_actions -> skip
			if actions_to_build.has(action):
				continue
				
			var keep_action := true
			
			if use_filter:
				keep_action = false # Assume it is ignored for now
				var action_str: String = String(action)
				for prefix in required_prefixes:
					if action_str.begins_with(prefix):
						keep_action = true # Prefix found, keep it
						break
						
			if keep_action:
				actions_to_build.append(action)
			
	# 3. Generate rows
	for action in actions_to_build:
		var prompt_node := PROMPT_SCENE.instantiate() as GaisComboEditPrompt
		if not prompt_node:
			push_error("Error while instantiating the prompt scene. Is the PROMPT_SCENE path correct?")
			continue
			
		# Override the row's values
		prompt_node.combo_action_name = action
		prompt_node.local_player = local_player
		prompt_node.main_button_text = String(action).capitalize().replace("_", " ") 
		prompt_node.allow_editing = allow_editing_all
		prompt_node.allow_reset_to_default = allow_reset_all
		prompt_node.loop_steps = loop_row_buttons
		
		list_container.add_child(prompt_node)
		_generated_prompts.append(prompt_node)
		
	# 4. Build the focus navigation
	_link_focus()
	_built = true
	rows_built.emit(get_rows())


func _link_focus() -> void:
	var prompt_count := _generated_prompts.size()
	if prompt_count == 0:
		return
		
	var is_vbox := list_container is VBoxContainer

	for i in range(prompt_count):
		var current_prompt := _generated_prompts[i]
		var prev_prompt := _generated_prompts[(i - 1 + prompt_count) % prompt_count]
		var next_prompt := _generated_prompts[(i + 1) % prompt_count]
		
		# The target is always the main button of the corresponding row
		var prev_target: Control = prev_prompt.main_button if prev_prompt.main_button else prev_prompt
		var next_target: Control = next_prompt.main_button if next_prompt.main_button else next_prompt
		
		# --- Linear prev/next tab navigation ---
		if i == 0:
			current_prompt.neighbor_prev = prev_target if loop_focus else neighbor_prev
		else:
			current_prompt.neighbor_prev = prev_target
			
		if i == prompt_count - 1:
			current_prompt.neighbor_next = next_target if loop_focus else neighbor_next
		else:
			current_prompt.neighbor_next = next_target

		# --- Controller Top/Bottom/Left/Right ---
		if is_vbox:
			current_prompt.neighbor_left = neighbor_left
			current_prompt.neighbor_right = neighbor_right
			
			if i == 0:
				current_prompt.neighbor_top = prev_target if loop_focus else neighbor_top
			else:
				current_prompt.neighbor_top = prev_target
				
			if i == prompt_count - 1:
				current_prompt.neighbor_bottom = next_target if loop_focus else neighbor_bottom
			else:
				current_prompt.neighbor_bottom = next_target
				
		else:
			current_prompt.neighbor_top = neighbor_top
			current_prompt.neighbor_bottom = neighbor_bottom
			
			if i == 0:
				current_prompt.neighbor_left = prev_target if loop_focus else neighbor_left
			else:
				current_prompt.neighbor_left = prev_target
				
			if i == prompt_count - 1:
				current_prompt.neighbor_right = next_target if loop_focus else neighbor_right
			else:
				current_prompt.neighbor_right = next_target
				
		# Call update so the UI applies the new targets internally
		current_prompt._update_external_focus()

# ==============================================================================
# --- MASTER CONTROLS ---
# ==============================================================================

## Calls the reset function for every generated row
func reset_all_actions_in_list() -> void:
	# 1. Remember the current focus owner (e.g. btn_reset_all)
	var current_focus: Control = get_viewport().gui_get_focus_owner()
	
	# 2. Run the loop (the prompts steal the focus internally)
	for prompt in _generated_prompts:
		if is_instance_valid(prompt) and prompt.has_method("_on_reset_all_requested"):
			prompt._on_reset_all_requested()
			
	# 3. Give the focus back at the end of the same frame
	if is_instance_valid(current_focus):
		current_focus.grab_focus()


## Calls the "delete / unbind" function for every generated row
func delete_all_actions_in_list() -> void:
	# 1. Remember the current focus owner (e.g. btn_delete_all)
	var current_focus: Control = get_viewport().gui_get_focus_owner()
	
	# 2. Run the loop (the prompts steal the focus internally)
	for prompt in _generated_prompts:
		if is_instance_valid(prompt) and prompt.has_method("_on_delete_all_requested"):
			prompt._on_delete_all_requested()
			
	# 3. Give the focus back at the end of the same frame
	if is_instance_valid(current_focus):
		current_focus.grab_focus()
