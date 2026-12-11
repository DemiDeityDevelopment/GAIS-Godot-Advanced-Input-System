extends Control
class_name GaisComboEditPrompt

enum DisplayMode { STANDARD, ICON_ONLY, TEXT_ONLY, ICON_AND_TEXT } 

const COMBO_STEP_BTN = preload("res://addons/gais_godot_advanced_input_system/ui/components/combo_step_option_button.tscn")

@export_category("Node References")
@export var main_button: GaisPromptMainButton
@export var steps_hbox: BoxContainer 
@export var combo_hud: GaisComboHUD


@export_category("Combo Prompt Settings")
@export var combo_action_name: StringName = &""
## Local multiplayer: edit the combos of this player.
## Player number: 1 = player 1, 2 = player 2, ... 0 = single player (global combos).
@export_range(0, 8) var player_number: int = 0
## GaisLocalPlayers index of player_number for code (0 = player 1, -1 = single player)
var local_player: int:
	get:
		return player_number - 1
	set(value):
		player_number = maxi(value, -1) + 1
@export var main_button_text: String = ""
@export var show_main_button_text: bool = true
@export var display_mode: DisplayMode = DisplayMode.STANDARD
@export var ignore_prefixes: Array[String] = ["combo_", "ui_"]
@export var custom_separator: PackedScene 

@export_group("Tooltips")
## The text shown in the tooltip before the actual combo
@export var tooltip_prefix: String = "Press: "

@export_group("Save & Load")
## Off = ignore the player's saved combo and start with the default sequence
## (the loading itself is done by the GaisComboManager, see Gais -> Combo Manager -> Load Saved Combos)
@export var load_saved_inputs_on_start: bool = true
## Save changes in the active profile (combo_settings.json)
@export var save_inputs_on_change: bool = true
@export var allow_reset_to_default: bool = true

@export_group("Focus Neighbors")
@export var neighbor_top: Control
@export var neighbor_bottom: Control
@export var neighbor_left: Control
@export var neighbor_right: Control
@export var neighbor_prev: Control
@export var neighbor_next: Control 
## true: the step buttons form a closed ring (the last one leads back to the first).
## false: at the first / last one the focus leaves the row to neighbor_left / neighbor_right
## (HBox) or neighbor_top / neighbor_bottom (VBox); without a neighbor it stays there.
@export var loop_steps: bool = true

@export_group("Press Feedback")
@export var action_when_pressed: bool = true
# --- Style variables for the dropdowns ---
@export var style: int = 0
@export var style_when_pressed: int = 1

@export_group("Icon Cycling")
@export var auto_cycle: bool = true
@export var cycle_time: float = 1.0

@export_group("Editing")
@export var allow_editing: bool = true
@export var allow_rebind: bool = true

@export_group("Slot Limits")
@export var min_inputs_to_show: int = 2 
@export var max_inputs_to_show: int = 4

var _active_dropdowns: Array[GaisComboStepOptionButton] = []
var _original_default_combo: Array[StringName] = []
## The sequence the step buttons show right now (to notice changes from outside)
var _shown_sequence: Array[StringName] = []



## The GaisComboManager autoload, or null when it was removed (Project Settings -> Globals).
## Looked up by path so this script also compiles without the autoload.
var _combo_manager:
	get:
		return get_node_or_null(^"/root/GaisComboManager") if is_inside_tree() else null

func _ready() -> void:
	if _combo_manager:
		# 1. Connect the global signal for the tooltips
		if _combo_manager.has_signal("combo_bindings_changed") and not _combo_manager.combo_bindings_changed.is_connected(_update_tooltip):
			_combo_manager.combo_bindings_changed.connect(_update_tooltip)
		# Sequence changed from outside (reset buttons, code) -> rebuild the steps
		if _combo_manager.has_signal("combo_bindings_changed") and not _combo_manager.combo_bindings_changed.is_connected(_on_combo_bindings_changed):
			_combo_manager.combo_bindings_changed.connect(_on_combo_bindings_changed)
		# Another save profile was selected -> show its combos
		var input_loader: Node = get_node_or_null(^"/root/GaisInputLoader")
		if input_loader != null and input_loader.has_signal(&"profile_changed"):
			input_loader.profile_changed.connect(func(_profile: String) -> void: _rebuild_ui())
			
		# 2. Everything that needs the specific combo name
		if combo_action_name != &"":
			
			# 2a. Store the original defaults
			_original_default_combo = _combo_manager.get_default_sequence(combo_action_name)
					
			# 2b. The GaisComboManager loads saved data. Here only: ignore it if wanted.
			if not load_saved_inputs_on_start:
				_combo_manager.reset_sequence(combo_action_name, false, local_player)
	
	# 3. Connect external nodes (HUD & buttons)
	if combo_hud:
		combo_hud.local_player = local_player
		combo_hud.setup(combo_action_name)
	
	if main_button:
		if not main_button.request_add.is_connected(_on_add_step_requested):
			main_button.request_add.connect(_on_add_step_requested)
		if not main_button.request_remove_last.is_connected(_on_remove_step_requested):
			main_button.request_remove_last.connect(_on_remove_step_requested)
		if not main_button.request_focus_first_key.is_connected(_on_focus_first_step_requested):
			main_button.request_focus_first_key.connect(_on_focus_first_step_requested)
		if not main_button.request_reset_all.is_connected(_on_reset_all_requested):
			main_button.request_reset_all.connect(_on_reset_all_requested)
		if not main_button.request_delete_all.is_connected(_on_delete_all_requested):
			main_button.request_delete_all.connect(_on_delete_all_requested)
			
	_rebuild_ui()


func _rebuild_ui() -> void:
	if not _combo_manager or combo_action_name == &"": return
	if not _combo_manager.has_combo(combo_action_name): return
		
	if steps_hbox:
		for child: Node in steps_hbox.get_children():
			child.queue_free()
			
	_active_dropdowns.clear()
	
	if main_button:
		main_button.local_player = local_player
		main_button.setup(combo_action_name, allow_editing)
		if show_main_button_text:
			main_button.text = GaisTranslation.translate(main_button_text if main_button_text != "" else String(combo_action_name).capitalize())
		else:
			main_button.text = ""
			
	# Only show empty slots up to min_inputs_to_show, do not save them
	var sequence: Array[StringName] = _get_sequence()
	_shown_sequence = sequence.duplicate()
		
	var display_seq: Array = sequence.duplicate()
	if max_inputs_to_show > 0 and display_seq.size() > max_inputs_to_show:
		display_seq = display_seq.slice(0, max_inputs_to_show)
	
	if steps_hbox:
		for i: int in range(display_seq.size()):
			if i > 0 and custom_separator != null:
				var sep: Node = custom_separator.instantiate()
				steps_hbox.add_child(sep)
				
			var step_action: StringName = display_seq[i]
			var btn: GaisComboStepOptionButton = COMBO_STEP_BTN.instantiate() as GaisComboStepOptionButton
			btn.local_player = local_player
			steps_hbox.add_child(btn)
			
			var original_val: StringName = &""
			if i < _original_default_combo.size():
				original_val = _original_default_combo[i]
				
			# Pass the style variables on to the child button
			btn.setup(step_action, original_val, ignore_prefixes, display_mode, style, style_when_pressed, action_when_pressed, allow_editing or allow_rebind, auto_cycle, cycle_time)
			
			if allow_editing or allow_rebind:
				btn.step_action_changed.connect(_on_step_changed.bind(i))
				btn.request_remove.connect(_on_remove_specific_step.bind(i))
				
			_active_dropdowns.append(btn)

	call_deferred("_update_external_focus")
	_update_tooltip()


# ==============================================================================
# --- MAIN BUTTON LOGIC ---
# ==============================================================================

func _on_add_step_requested() -> void:
	if not allow_editing: return
	var sequence: Array[StringName] = _get_sequence()
	
	if max_inputs_to_show > 0 and sequence.size() >= max_inputs_to_show:
		return
		
	sequence.append(&"")
	_apply_changes_to_manager(sequence)
	_rebuild_ui()
	call_deferred("_rescue_focus", sequence.size() - 1)


func _on_remove_step_requested() -> void:
	if not allow_editing: return
	var sequence: Array[StringName] = _get_sequence()
	
	var actual_min: int = max(1, min_inputs_to_show)
	if sequence.size() <= actual_min: return
		
	sequence.pop_back()
	_apply_changes_to_manager(sequence)
	_rebuild_ui()
	call_deferred("_rescue_focus", max(0, sequence.size() - 1))


func _on_focus_first_step_requested() -> void:
	if _active_dropdowns.size() > 0:
		_active_dropdowns[0].grab_focus()


func _on_reset_all_requested() -> void:
	if not allow_reset_to_default: return
	
	_combo_manager.reset_sequence(combo_action_name, save_inputs_on_change, local_player)
	_rebuild_ui()
	if main_button: main_button.grab_focus()


func _on_delete_all_requested() -> void:
	if not allow_editing: return
	var sequence: Array[StringName] = _get_sequence()
	
	var target_count: int = max(sequence.size(), min_inputs_to_show)
	var empty: Array[StringName] = []
	for i in range(target_count):
		empty.append(&"")
		
	_apply_changes_to_manager(empty)
	_rebuild_ui()
	if main_button: main_button.grab_focus()


# ==============================================================================
# --- DROPDOWN LOGIC ---
# ==============================================================================

func _on_step_changed(new_action: StringName, step_index: int) -> void:
	var sequence: Array[StringName] = _get_sequence()
	if step_index >= 0 and step_index < sequence.size():
		sequence[step_index] = new_action
		_shown_sequence = sequence.duplicate()
		_apply_changes_to_manager(sequence)


func _on_remove_specific_step(btn: GaisComboStepOptionButton, step_index: int) -> void:
	if not allow_editing: return
	var sequence: Array[StringName] = _get_sequence()
	
	var actual_min: int = max(1, min_inputs_to_show)
	if sequence.size() <= actual_min: return
		
	sequence.remove_at(step_index)
	_apply_changes_to_manager(sequence)
	_rebuild_ui()
	call_deferred("_rescue_focus", max(0, step_index - 1))


func _rescue_focus(slot_idx: int) -> void:
	if _active_dropdowns.is_empty(): 
		if main_button: main_button.grab_focus()
		return
	var safe_idx: int = clampi(slot_idx, 0, _active_dropdowns.size() - 1)
	_active_dropdowns[safe_idx].grab_focus()


## Rebuilds the steps only when the sequence differs from what is shown,
## so editing a step here keeps its focus.
func _on_combo_bindings_changed() -> void:
	if not _combo_manager or combo_action_name == &"": return
	if not _combo_manager.has_combo(combo_action_name): return
	if _get_sequence() != _shown_sequence:
		_rebuild_ui()


## Current sequence from the GaisComboManager, padded with empty slots up to min_inputs_to_show
func _get_sequence() -> Array[StringName]:
	var sequence: Array[StringName] = _combo_manager.get_sequence(combo_action_name, local_player)
	var actual_min: int = max(1, min_inputs_to_show)
	while sequence.size() < actual_min:
		sequence.append(&"")
	return sequence


## Pass a new sequence to the GaisComboManager. It saves (if wanted), resets the progress
## and emits combo_bindings_changed to all prompts (tooltips).
func _apply_changes_to_manager(sequence: Array[StringName]) -> void:
	if combo_action_name == &"":
		return
	_combo_manager.set_sequence(combo_action_name, sequence, save_inputs_on_change, local_player)


# ==============================================================================
# --- TOOLTIP LOGIC ---
# ==============================================================================
func _update_tooltip() -> void:
	if not main_button or not _combo_manager or combo_action_name == &"": return
	if not _combo_manager.has_combo(combo_action_name): return
	
	# 1. Collect all valid inputs of THIS combo (empty ones are ignored)
	var sequence: Array[StringName] = _combo_manager.get_sequence(combo_action_name, local_player)
	var valid_sequence: Array[StringName] = []
	for action: StringName in sequence:
		if action != &"":
			valid_sequence.append(action)
			
	var tooltip: String = GaisTranslation.translate(tooltip_prefix)
	
	# 2. Build the text
	if valid_sequence.is_empty():
		tooltip += "---"
	else:
		var action_strings: PackedStringArray = []
		for action: StringName in valid_sequence:
			action_strings.append(GaisTranslation.translate(String(action)))
		tooltip += " + ".join(action_strings)
		
	# 3. Conflict check: how many enabled combos have exactly this sequence?
	var usage_count: int = _combo_manager.count_same_sequence(combo_action_name, local_player)
	if usage_count > 1:
		tooltip += "\n" + GaisTranslation.translate("Warning: this combo is used %d times") % usage_count
			
	# Pass the tooltip to the main button
	main_button.tooltip_text = tooltip
	_update_duplicate_marker(usage_count > 1)


## Red frame on the main button and the steps when another combo has the same sequence
## (Gais -> Combo Manager -> Highlight Duplicate Combos)
func _update_duplicate_marker(is_duplicate: bool) -> void:
	var marked: bool = is_duplicate and GaisSettings.get_bool(GaisSettings.COMBO_HIGHLIGHT_DUPLICATES)
	var color: Color = GaisSettings.get_value(GaisSettings.COMBO_DUPLICATE_COLOR)
	GaisDuplicateMarker.set_marked(main_button, marked, color)
	for dropdown: GaisComboStepOptionButton in _active_dropdowns:
		if is_instance_valid(dropdown):
			GaisDuplicateMarker.set_marked(dropdown, marked, color)


# ==============================================================================
# --- FOCUS LOGIC (only dropdowns loop) ---
# ==============================================================================
func _update_external_focus() -> void:
	var btn_count: int = _active_dropdowns.size()
	var is_vbox: bool = steps_hbox is VBoxContainer

	if main_button:
		main_button.focus_neighbor_left = main_button.get_path_to(neighbor_left) if neighbor_left else main_button.get_path_to(main_button)
		main_button.focus_neighbor_right = main_button.get_path_to(neighbor_right) if neighbor_right else main_button.get_path_to(main_button)
		main_button.focus_neighbor_top = main_button.get_path_to(neighbor_top) if neighbor_top else main_button.get_path_to(main_button)
		main_button.focus_neighbor_bottom = main_button.get_path_to(neighbor_bottom) if neighbor_bottom else main_button.get_path_to(main_button)
		main_button.focus_previous = main_button.get_path_to(neighbor_prev) if neighbor_prev else main_button.get_path_to(main_button)
		
		if btn_count > 0:
			main_button.focus_next = main_button.get_path_to(_active_dropdowns[0])
		else:
			main_button.focus_next = main_button.get_path_to(neighbor_next) if neighbor_next else main_button.get_path_to(main_button)

	if btn_count == 0:
		return

	for i: int in range(btn_count):
		var current: GaisComboStepOptionButton = _active_dropdowns[i]
		var prev_btn: GaisComboStepOptionButton = _active_dropdowns[(i - 1 + btn_count) % btn_count]
		var next_btn: GaisComboStepOptionButton = _active_dropdowns[(i + 1) % btn_count]
		
		if is_vbox:
			current.focus_neighbor_top = current.get_path_to(prev_btn)
			current.focus_neighbor_bottom = current.get_path_to(next_btn)
			current.focus_neighbor_left = current.get_path_to(main_button) if main_button else current.get_path_to(current)
			current.focus_neighbor_right = current.get_path_to(neighbor_right) if neighbor_right else current.get_path_to(current)
		else:
			current.focus_neighbor_left = current.get_path_to(prev_btn)
			current.focus_neighbor_right = current.get_path_to(next_btn)
			current.focus_neighbor_top = current.get_path_to(main_button) if main_button else current.get_path_to(current)
			current.focus_neighbor_bottom = current.get_path_to(neighbor_bottom) if neighbor_bottom else current.get_path_to(current)

		if not loop_steps:
			_leave_row_at_edges(current, i == 0, i == btn_count - 1, is_vbox)

		current.focus_previous = current.get_path_to(prev_btn)
		current.focus_next = current.get_path_to(next_btn)


## loop_steps off: the first / last step button leads out of the row instead of around
func _leave_row_at_edges(button: Control, is_first: bool, is_last: bool, is_vbox: bool) -> void:
	var self_path: NodePath = button.get_path_to(button)
	var before: Control = neighbor_top if is_vbox else neighbor_left
	var after: Control = neighbor_bottom if is_vbox else neighbor_right
	var side_before: Side = SIDE_TOP if is_vbox else SIDE_LEFT
	var side_after: Side = SIDE_BOTTOM if is_vbox else SIDE_RIGHT
	if is_first:
		button.set_focus_neighbor(side_before, button.get_path_to(before) if before else self_path)
	if is_last:
		button.set_focus_neighbor(side_after, button.get_path_to(after) if after else self_path)
