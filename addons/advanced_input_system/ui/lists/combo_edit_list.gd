extends Node
class_name ComboPromptList

# --- WICHTIG: Passe diesen Pfad an den Speicherort deiner ComboEditPrompt-Szene an! ---
const PROMPT_SCENE = preload("res://addons/advanced_input_system/ui/prompts/combo_edit_prompt.tscn")

@export_category("Node References")
## Der Container (VBoxContainer oder HBoxContainer), in den die Reihen eingefügt werden.
@export var list_container: BoxContainer 

@export_category("Global UI Buttons")
## Ein Button, der ALLE generierten Aktionen in der Liste auf den Standard zurücksetzt.
@export var btn_reset_all: Button
## Ein Button, der ALLE generierten Aktionen in der Liste auf "Ungebunden" setzt.
@export var btn_delete_all: Button

@export_category("Action Generation")
## "VIP-Liste": Aktionen hier drin werden IMMER generiert und ignorieren den Filter!
@export var specific_actions: Array[StringName] = []

## Schaltet das Filter-System ein oder aus.
@export var use_filter: bool = true
## WHITELIST: Nur Combos, die mit einem dieser Strings beginnen, werden generiert!
@export var required_prefixes: Array[String] = ["combo_"]

@export_category("Global Overrides")
## Sollen alle generierten Reihen bearbeitbar sein?
@export var allow_editing_all: bool = true
## Erlaubt globale Resets auf allen Reihen
@export var allow_reset_all: bool = true

@export_category("Focus Navigation")
## Verbindet das erste und das letzte Element in Scroll-Richtung miteinander.
@export var loop_focus: bool = true

@export_group("External Neighbors")
@export var neighbor_top: Control
@export var neighbor_bottom: Control
@export var neighbor_left: Control
@export var neighbor_right: Control
@export var neighbor_prev: Control 
@export var neighbor_next: Control

var _generated_prompts: Array[ComboEditPrompt] = []


func _ready() -> void:
	if not list_container:
		push_warning("ComboPromptList: Es wurde kein list_container zugewiesen! Abbruch.")
		return
		
	# Die neuen Buttons mit den Master-Funktionen verbinden
	if btn_reset_all:
		btn_reset_all.pressed.connect(reset_all_actions_in_list)
	if btn_delete_all:
		btn_delete_all.pressed.connect(delete_all_actions_in_list)
		
	call_deferred("_generate_list")


func _get_configuration_warnings() -> PackedStringArray:
	var warnings: PackedStringArray = []
	if not list_container:
		warnings.append("Es fehlt der List Container! Bitte weise einen BoxContainer (VBox oder HBox) zu.")
	return warnings


func _generate_list() -> void:
	if not list_container:
		return
		
	# 1. Alten Inhalt löschen (falls vorhanden)
	for child in list_container.get_children():
		child.queue_free()
	_generated_prompts.clear()
	
	# 2. Aktionen ermitteln (VIP-Logik)
	var actions_to_build: Array[StringName] = []
	
	for action in specific_actions:
		if not actions_to_build.has(action):
			actions_to_build.append(action)
	
	# HIER IST DER UNTERSCHIED: Whitelist Logik!
	if ComboManager:
		var all_combos: Array = ComboManager.combos.keys()
		for action: StringName in all_combos:
			# Wenn es schon durch specific_actions drin ist, überspringen wir
			if actions_to_build.has(action):
				continue
				
			var keep_action := true
			
			if use_filter:
				keep_action = false # Gehe erstmal davon aus, dass wir es ignorieren
				var action_str: String = String(action)
				for prefix in required_prefixes:
					if action_str.begins_with(prefix):
						keep_action = true # Präfix gefunden, also behalten!
						break
						
			if keep_action:
				actions_to_build.append(action)
			
	# 3. Reihen generieren
	for action in actions_to_build:
		var prompt_node := PROMPT_SCENE.instantiate() as ComboEditPrompt
		if not prompt_node:
			push_error("Fehler beim Instanziieren der Prompt-Szene! Stimmt der PROMPT_SCENE Pfad?")
			continue
			
		# Werte der Reihe überschreiben
		prompt_node.combo_action_name = action
		prompt_node.main_button_text = String(action).capitalize().replace("_", " ") 
		prompt_node.allow_editing = allow_editing_all
		prompt_node.allow_reset_to_default = allow_reset_all
		
		list_container.add_child(prompt_node)
		_generated_prompts.append(prompt_node)
		
	# 4. Fokus-Navigation aufbauen
	_link_focus()


func _link_focus() -> void:
	var prompt_count := _generated_prompts.size()
	if prompt_count == 0:
		return
		
	var is_vbox := list_container is VBoxContainer

	for i in range(prompt_count):
		var current_prompt := _generated_prompts[i]
		var prev_prompt := _generated_prompts[(i - 1 + prompt_count) % prompt_count]
		var next_prompt := _generated_prompts[(i + 1) % prompt_count]
		
		# Ziel ist immer der Main-Button der entsprechenden Reihe
		var prev_target: Control = prev_prompt.main_button if prev_prompt.main_button else prev_prompt
		var next_target: Control = next_prompt.main_button if next_prompt.main_button else next_prompt
		
		# --- Lineare Prev/Next Tab-Navigation ---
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
				
		# Update aufrufen, damit das UI die neuen Targets intern anwendet
		current_prompt._update_external_focus()

# ==============================================================================
# --- MASTER CONTROLS ---
# ==============================================================================

## Ruft für jede generierte Zeile die Reset-Funktion auf
func reset_all_actions_in_list() -> void:
	# 1. Aktuellen Fokus-Besitzer merken (z.B. der btn_reset_all)
	var current_focus: Control = get_viewport().gui_get_focus_owner()
	
	# 2. Schleife durchlaufen (die Prompts klauen intern den Fokus)
	for prompt in _generated_prompts:
		if is_instance_valid(prompt) and prompt.has_method("_on_reset_all_requested"):
			prompt._on_reset_all_requested()
			
	# 3. Fokus am Ende desselben Frames wieder zurückgeben
	if is_instance_valid(current_focus):
		current_focus.grab_focus()


## Ruft für jede generierte Zeile die "Löschen / Unbind"-Funktion auf
func delete_all_actions_in_list() -> void:
	# 1. Aktuellen Fokus-Besitzer merken (z.B. der btn_delete_all)
	var current_focus: Control = get_viewport().gui_get_focus_owner()
	
	# 2. Schleife durchlaufen (die Prompts klauen intern den Fokus)
	for prompt in _generated_prompts:
		if is_instance_valid(prompt) and prompt.has_method("_on_delete_all_requested"):
			prompt._on_delete_all_requested()
			
	# 3. Fokus am Ende desselben Frames wieder zurückgeben
	if is_instance_valid(current_focus):
		current_focus.grab_focus()
