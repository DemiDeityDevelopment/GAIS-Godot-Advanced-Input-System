@tool
extends Node
class_name GaisInputPromptList

const PROMPT_SCENE = preload("res://addons/gais_godot_advanced_input_system/ui/prompts/multi_input_combo_prompt.tscn")

@export_category("Node References")
## The container (VBoxContainer or HBoxContainer) the rows are added to.
@export var list_container: BoxContainer 

@export_category("Global UI Buttons")
## A button that resets ALL generated actions in the list to their defaults.
@export var btn_reset_all: Button
## A button that sets ALL generated actions in the list to "unbound".
@export var btn_delete_all: Button

@export_category("Action Generation")
## "VIP list": actions in here (e.g. "ui_accept") are ALWAYS generated and ignore the filter.
@export var specific_actions: Array[String] = []

## Turns the filter system on or off.
@export var use_filter: bool = true
## All Godot actions starting with one of these strings are ignored (unless they are in specific_actions).
@export var action_filter: Array[String] = ["ui_","combo"]

## Local multiplayer: the rows rebind the keys of this player; only the player's
## device can enter new keys.
## Player number: 1 = player 1, 2 = player 2, ... 0 = single player (InputMap).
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
## Passed to every row (loop_keys): true = the key buttons of a row form a ring; false = at the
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

var _generated_prompts: Array[GaisMultiInputComboPrompt] = []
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


func _ready() -> void:
	# @tool only for the configuration warnings in the editor: do not run runtime logic in the editor
	if Engine.is_editor_hint():
		return
	
	if not list_container:
		push_warning("GaisInputPromptList: no list_container assigned. Aborting.")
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
	var actions_to_build: Array[String] = []
	
	for action in specific_actions:
		if not actions_to_build.has(action):
			actions_to_build.append(action)
	
	var all_actions := InputMap.get_actions()
	for action in all_actions:
		if actions_to_build.has(action):
			continue
			
		var skip_action := false
		
		if use_filter:
			for filter_str in action_filter:
				if action.begins_with(filter_str):
					skip_action = true
					break
					
		if not skip_action:
			actions_to_build.append(action)
			
	# 3. Generate rows
	for action in actions_to_build:
		var prompt_node := PROMPT_SCENE.instantiate() as GaisMultiInputComboPrompt
		if not prompt_node:
			push_error("Error while instantiating the prompt scene.")
			continue
			
		# Override the row's values
		prompt_node.action_name = action
		prompt_node.local_player = local_player
		prompt_node.main_button_text = action.capitalize().replace("_", " ") 
		prompt_node.allow_editing = allow_editing_all
		prompt_node.allow_reset_to_default = allow_reset_all
		prompt_node.loop_keys = loop_row_buttons
		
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


		# --- Controller top/bottom/left/right ---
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
				
		# Call update so the prompt applies the new targets internally
		current_prompt._update_external_focus()

# ==============================================================================
# --- MASTER CONTROLS ---
# ==============================================================================

# ==============================================================================
# --- MASTER CONTROLS ---
# ==============================================================================

## Calls the reset function for every generated row
func reset_all_actions_in_list() -> void:
	# Remember the focus here too, to be safe
	var current_focus: Control = get_viewport().gui_get_focus_owner()
	
	for prompt in _generated_prompts:
		if is_instance_valid(prompt):
			prompt.reset_inputs_to_default()
			
	# Give the focus back (prevents invisible errors)
	if is_instance_valid(current_focus):
		current_focus.grab_focus()


## Calls the "delete / unbind" function for every generated row
func delete_all_actions_in_list() -> void:
	# 1. Remember who is focused right now (e.g. btn_delete_all)
	var current_focus: Control = get_viewport().gui_get_focus_owner()
	
	# 2. Delete all prompts (they all try to steal the focus internally)
	for prompt in _generated_prompts:
		if is_instance_valid(prompt) and prompt.has_method("_on_delete_all_requested"):
			prompt._on_delete_all_requested()
			
	# 3. Give the focus back to the original owner right away
	# (this happens in the same frame, so there is no visible flicker)
	if is_instance_valid(current_focus):
		current_focus.grab_focus()
