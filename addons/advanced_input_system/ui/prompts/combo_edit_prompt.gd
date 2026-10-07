extends Control
class_name ComboEditPrompt

enum DisplayMode { STANDARD, ICON_ONLY, TEXT_ONLY, ICON_AND_TEXT } 

const COMBO_STEP_BTN = preload("res://addons/advanced_input_system/ui/components/combo_step_option_button.tscn")

@export_category("Node References")
@export var main_button: PromptMainButton
@export var steps_hbox: BoxContainer 
@export var combo_hud: ComboHUD


@export_category("Combo Prompt Settings")
@export var combo_action_name: StringName = &""
@export var main_button_text: String = ""
@export var show_main_button_text: bool = true
@export var display_mode: DisplayMode = DisplayMode.STANDARD
@export var ignore_prefixes: Array[String] = ["combo_", "ui_"]
@export var custom_separator: PackedScene 

@export_group("Tooltips")
## Der Text, der vor der eigentlichen Combo im Tooltip steht
@export var tooltip_prefix: String = "Press: "

@export_group("Save & Load")
@export var load_saved_inputs_on_start: bool = true
@export var save_inputs_on_change: bool = true
@export var allow_reset_to_default: bool = true

@export_group("Focus Neighbors")
@export var neighbor_top: Control
@export var neighbor_bottom: Control
@export var neighbor_left: Control
@export var neighbor_right: Control
@export var neighbor_prev: Control
@export var neighbor_next: Control 

@export_group("Press Feedback")
@export var action_when_pressed: bool = true
# --- NEU: Style Variablen für die Dropdowns ---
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

var _active_dropdowns: Array[ComboStepOptionButton] = []
var _original_default_combo: Array[StringName] = []


func _ready() -> void:
	if ComboManager:
		# 1. Globales Signal für die Tooltips verbinden
		if ComboManager.has_signal("combo_bindings_changed") and not ComboManager.combo_bindings_changed.is_connected(_update_tooltip):
			ComboManager.combo_bindings_changed.connect(_update_tooltip)
			
		# 2. Alles, was den spezifischen Combo-Namen benötigt, zusammenfassen
		if combo_action_name != &"":
			
			# 2a. Originale Standardwerte (Defaults) sichern
			if ComboManager.default_combos.has(combo_action_name):
				var seq: Array = ComboManager.default_combos[combo_action_name]
				for a: StringName in seq:
					_original_default_combo.append(a)
					
			# 2b. Gespeicherte Daten laden, falls gewünscht
			if load_saved_inputs_on_start:
				var res: ComboSettingsResource = ComboSettingsResource.get_instance()
				if res.has_combo(combo_action_name):
					ComboManager.combos[combo_action_name] = res.get_combo(combo_action_name)
					if ComboManager.has_method("reload_combo_listener"):
						ComboManager.reload_combo_listener(combo_action_name)
	
	# 3. Externe Nodes (HUD & Buttons) verbinden
	if combo_hud:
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
	if not ComboManager or combo_action_name == &"": return
	if not ComboManager.combos.has(combo_action_name): return
		
	if steps_hbox:
		for child: Node in steps_hbox.get_children():
			child.queue_free()
			
	_active_dropdowns.clear()
	
	if main_button:
		main_button.setup(combo_action_name, allow_editing)
		if show_main_button_text:
			main_button.text = main_button_text if main_button_text != "" else String(combo_action_name).capitalize()
		else:
			main_button.text = ""
			
	var sequence: Array = ComboManager.combos[combo_action_name]
	var array_changed: bool = false
	
	var actual_min: int = max(1, min_inputs_to_show)
	while sequence.size() < actual_min:
		sequence.append(&"") 
		array_changed = true
		
	if array_changed:
		_apply_changes_to_manager()
		
	var display_seq: Array = sequence.duplicate()
	if max_inputs_to_show > 0 and display_seq.size() > max_inputs_to_show:
		display_seq = display_seq.slice(0, max_inputs_to_show)
	
	if steps_hbox:
		for i: int in range(display_seq.size()):
			if i > 0 and custom_separator != null:
				var sep: Node = custom_separator.instantiate()
				steps_hbox.add_child(sep)
				
			var step_action: StringName = display_seq[i]
			var btn: ComboStepOptionButton = COMBO_STEP_BTN.instantiate() as ComboStepOptionButton
			steps_hbox.add_child(btn)
			
			var original_val: StringName = &""
			if i < _original_default_combo.size():
				original_val = _original_default_combo[i]
				
			# --- GEÄNDERT: Die neuen Style-Variablen werden jetzt sauber an den Child-Button übergeben! ---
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
	var sequence: Array = ComboManager.combos[combo_action_name]
	
	if max_inputs_to_show > 0 and sequence.size() >= max_inputs_to_show:
		return
		
	sequence.append(&"")
	_apply_changes_to_manager()
	_rebuild_ui()
	call_deferred("_rescue_focus", sequence.size() - 1)


func _on_remove_step_requested() -> void:
	if not allow_editing: return
	var sequence: Array = ComboManager.combos[combo_action_name]
	
	var actual_min: int = max(1, min_inputs_to_show)
	if sequence.size() <= actual_min: return
		
	sequence.pop_back()
	_apply_changes_to_manager()
	_rebuild_ui()
	call_deferred("_rescue_focus", max(0, sequence.size() - 1))


func _on_focus_first_step_requested() -> void:
	if _active_dropdowns.size() > 0:
		_active_dropdowns[0].grab_focus()


func _on_reset_all_requested() -> void:
	if not allow_reset_to_default: return
	
	ComboManager.combos[combo_action_name] = _original_default_combo.duplicate()
	_apply_changes_to_manager()
	_rebuild_ui()
	if main_button: main_button.grab_focus()


func _on_delete_all_requested() -> void:
	if not allow_editing: return
	var sequence: Array = ComboManager.combos[combo_action_name]
	
	var target_count: int = max(sequence.size(), min_inputs_to_show)
	ComboManager.combos[combo_action_name].clear()
	for i in range(target_count):
		ComboManager.combos[combo_action_name].append(&"")
		
	_apply_changes_to_manager()
	_rebuild_ui()
	if main_button: main_button.grab_focus()


# ==============================================================================
# --- DROPDOWN LOGIC ---
# ==============================================================================

func _on_step_changed(new_action: StringName, step_index: int) -> void:
	var sequence: Array = ComboManager.combos[combo_action_name]
	if step_index >= 0 and step_index < sequence.size():
		sequence[step_index] = new_action
		_apply_changes_to_manager()


func _on_remove_specific_step(btn: ComboStepOptionButton, step_index: int) -> void:
	if not allow_editing: return
	var sequence: Array = ComboManager.combos[combo_action_name]
	
	var actual_min: int = max(1, min_inputs_to_show)
	if sequence.size() <= actual_min: return
		
	sequence.remove_at(step_index)
	_apply_changes_to_manager()
	_rebuild_ui()
	call_deferred("_rescue_focus", max(0, step_index - 1))


func _rescue_focus(slot_idx: int) -> void:
	if _active_dropdowns.is_empty(): 
		if main_button: main_button.grab_focus()
		return
	var safe_idx: int = clampi(slot_idx, 0, _active_dropdowns.size() - 1)
	_active_dropdowns[safe_idx].grab_focus()


func _apply_changes_to_manager() -> void:
	if save_inputs_on_change and combo_action_name != &"":
		var res: ComboSettingsResource = ComboSettingsResource.get_instance()
		var seq: Array[StringName] = []
		for action: StringName in ComboManager.combos[combo_action_name]:
			seq.append(action)
		res.save_combo(combo_action_name, seq)

	if ComboManager.has_method("reload_combo_listener"):
		ComboManager.reload_combo_listener(combo_action_name)
		
	if combo_hud and ComboManager.combos.has(combo_action_name):
		combo_hud._on_progress_updated(combo_action_name, 0, ComboManager.combos[combo_action_name].size())
		
	# Sagt ALLEN Prompts (inklusive diesem hier), dass sie sich updaten sollen
	if ComboManager.has_signal("combo_bindings_changed"):
		ComboManager.combo_bindings_changed.emit()


# ==============================================================================
# --- TOOLTIP LOGIK ---
# ==============================================================================
func _update_tooltip() -> void:
	if not main_button or not ComboManager or combo_action_name == &"": return
	if not ComboManager.combos.has(combo_action_name): return
	
	# 1. Sammle alle gültigen Inputs DIESER Combo (leere werden ignoriert)
	var sequence: Array = ComboManager.combos[combo_action_name]
	var valid_sequence: Array[StringName] = []
	for action: StringName in sequence:
		if action != &"":
			valid_sequence.append(action)
			
	var tooltip: String = tooltip_prefix
	
	# 2. Text zusammenbauen
	if valid_sequence.is_empty():
		tooltip += "---"
	else:
		var action_strings: PackedStringArray = []
		for action: StringName in valid_sequence:
			action_strings.append(String(action))
		tooltip += " + ".join(action_strings)
		
	# 3. Konflikt-Prüfung (Wie oft kommt DIESE exakte Kombination insgesamt vor?)
	if valid_sequence.size() > 0:
		var usage_count: int = 0
		
		for key: StringName in ComboManager.combos.keys():
			var other_seq: Array = ComboManager.combos[key]
			var other_valid: Array[StringName] = []
			
			for a: StringName in other_seq:
				if a != &"":
					other_valid.append(a)
					
			var is_match: bool = true
			if valid_sequence.size() != other_valid.size():
				is_match = false
			else:
				for i: int in range(valid_sequence.size()):
					if valid_sequence[i] != other_valid[i]:
						is_match = false
						break
						
			if is_match:
				usage_count += 1
				
		# 4. Warnung hinzufügen, wenn es Duplikate gibt
		if usage_count > 1:
			tooltip += "\nWarning this Combo is " + str(usage_count) + " times used"
			
	# Tooltip an den MainButton übergeben
	main_button.tooltip_text = tooltip


# ==============================================================================
# --- FOKUS LOGIK (Nur Dropdowns loopen) ---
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
		var current: ComboStepOptionButton = _active_dropdowns[i]
		var prev_btn: ComboStepOptionButton = _active_dropdowns[(i - 1 + btn_count) % btn_count]
		var next_btn: ComboStepOptionButton = _active_dropdowns[(i + 1) % btn_count]
		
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

		current.focus_previous = current.get_path_to(prev_btn)
		current.focus_next = current.get_path_to(next_btn)
