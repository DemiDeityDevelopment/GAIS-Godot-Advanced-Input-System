@tool
extends EditorPlugin

# --- AUTOLOADS ---
const AUTOLOAD_DEVICE_NAME: String = "DeviceManager"
const AUTOLOAD_DEVICE_PATH: String = "res://addons/advanced_input_system/core/device_manager.gd"

const AUTOLOAD_COMBO_NAME: String = "ComboManager"
const AUTOLOAD_COMBO_PATH: String = "res://addons/advanced_input_system/core/combo_manager.gd"

const AUTOLOAD_INPUT_NAME: String = "InputLoader"
const AUTOLOAD_INPUT_PATH: String = "res://addons/advanced_input_system/core/input_loader.gd"

# --- SAVE FILES ---
const INPUT_SAVE_FILE_PATH: String = "user://custom_input_settings.tres"
const COMBO_SAVE_FILE_PATH: String = "user://combo_settings.tres"

# Definiere hier die Tasten und Controller-Buttons (Nutze StringName &"..." für die Keys)
var custom_inputs: Dictionary = {
	&"ui_plus": {
		"keys": [KEY_KP_ADD],
		"joy_btns": [JOY_BUTTON_RIGHT_SHOULDER] 
	},
	&"ui_minus": {
		"keys": [KEY_KP_SUBTRACT],
		"joy_btns": [JOY_BUTTON_LEFT_SHOULDER] 
	},
	&"ui_delete": {
		"keys": [KEY_DELETE],
		"joy_btns": [JOY_BUTTON_X] 
	},
	&"ui_reset": {
		"keys": [KEY_END],
		"joy_btns": [JOY_BUTTON_RIGHT_STICK] 
	},
	&"up": {
		"keys": [KEY_W],
		"joy_btns": [JOY_BUTTON_DPAD_UP]
	},
	&"down": {
		"keys": [KEY_S],
		"joy_btns": [JOY_BUTTON_DPAD_DOWN]
	},
	&"left": {
		"keys": [KEY_A],
		"joy_btns": [JOY_BUTTON_DPAD_LEFT]
	},
	&"right": {
		"keys": [KEY_D],
		"joy_btns": [JOY_BUTTON_DPAD_RIGHT]
	},
	&"combo_attack": {
		"keys": [],
		"joy_btns": []
	},
	&"combo_magic": {
		"keys": [],
		"joy_btns": []
	},
	&"combo_block": {
		"keys": [],
		"joy_btns": []
	}
}


func _enter_tree() -> void:
	# Alle drei Autoloads registrieren!
	add_autoload_singleton(AUTOLOAD_DEVICE_NAME, AUTOLOAD_DEVICE_PATH)
	add_autoload_singleton(AUTOLOAD_COMBO_NAME, AUTOLOAD_COMBO_PATH)
	add_autoload_singleton(AUTOLOAD_INPUT_NAME, AUTOLOAD_INPUT_PATH)
	print("Advanced Input System Plugin: Aktiviert!")


func _exit_tree() -> void:
	# Alle drei Autoloads entfernen
	remove_autoload_singleton(AUTOLOAD_DEVICE_NAME)
	remove_autoload_singleton(AUTOLOAD_COMBO_NAME)
	remove_autoload_singleton(AUTOLOAD_INPUT_NAME)
	print("Advanced Input System Plugin: Deaktiviert!")
	
	# HINWEIS: Löscht die User-Saves, wenn das Plugin im Editor deaktiviert wird.
	var save_files: Array[String] = [INPUT_SAVE_FILE_PATH, COMBO_SAVE_FILE_PATH]
	for path in save_files:
		if FileAccess.file_exists(path):
			var err: Error = DirAccess.remove_absolute(path)
			if err == OK:
				print("Plugin Cleanup: Save-Daten (" + path + ") erfolgreich gelöscht.")
			else:
				push_error("Plugin Cleanup: Fehler beim Löschen von ", path, ". Error Code: ", err)


func _enable_plugin() -> void:
	_add_custom_inputs()


func _disable_plugin() -> void:
	_remove_custom_inputs()


func _add_custom_inputs() -> void:
	var changed: bool = false
	
	for action_name: StringName in custom_inputs.keys():
		var setting_name: String = "input/" + String(action_name)
		
		# Nur hinzufügen, wenn die Aktion noch nicht existiert
		if not ProjectSettings.has_setting(setting_name):
			var events: Array[InputEvent] = _get_default_events_for_action(action_name)
			
			# Aktion in die Projekt-Einstellungen eintragen
			var action_dict: Dictionary = {
				"deadzone": 0.5,
				"events": events
			}
			ProjectSettings.set_setting(setting_name, action_dict)
			changed = true
	
	if changed:
		ProjectSettings.save() 
		print("Custom UI-Actions wurden automatisch zur InputMap hinzugefügt.")


func _remove_custom_inputs() -> void:
	var changed: bool = false
	
	for action_name: StringName in custom_inputs.keys():
		var setting_name: String = "input/" + String(action_name)
		
		if ProjectSettings.has_setting(setting_name):
			# SICHERHEITSCHECK: Nur löschen, wenn der Entwickler nichts daran verändert hat!
			if _is_setting_unmodified(action_name):
				ProjectSettings.set_setting(setting_name, null) 
				changed = true
			else:
				print("Plugin Cleanup: '", action_name, "' wurde modifiziert und wird NICHT gelöscht.")
			
	if changed:
		ProjectSettings.save()
		print("Unveränderte Custom UI-Actions wurden aus der InputMap entfernt.")


# ==============================================================================
# --- HILFSFUNKTIONEN FÜR VERGLEICH UND GENERIERUNG ---
# ==============================================================================

## Generiert die Array-Liste der InputEvents anhand der Vorgaben aus custom_inputs
func _get_default_events_for_action(action_name: StringName) -> Array[InputEvent]:
	var events: Array[InputEvent] = []
	var input_data: Dictionary = custom_inputs[action_name]
	
	if input_data.has("keys"):
		var keys: Array = input_data["keys"]
		for keycode: Key in keys:
			var event := InputEventKey.new()
			event.physical_keycode = keycode
			events.append(event)
			
	if input_data.has("joy_btns"):
		var joy_btns: Array = input_data["joy_btns"]
		for btn_index: JoyButton in joy_btns:
			var event := InputEventJoypadButton.new()
			event.button_index = btn_index
			events.append(event)
			
	return events


## Prüft, ob die aktuellen Einstellungen exakt dem Standard dieses Skripts entsprechen
func _is_setting_unmodified(action_name: StringName) -> bool:
	var setting_name: String = "input/" + String(action_name)
	
	var current_setting: Variant = ProjectSettings.get_setting(setting_name)
	if not current_setting is Dictionary or not current_setting.has("events"):
		return false
		
	var current_events: Array = current_setting["events"]
	var default_events: Array[InputEvent] = _get_default_events_for_action(action_name)
	
	# Stimmt die Anzahl der Tasten noch überein?
	if current_events.size() != default_events.size():
		return false
		
	# Vergleiche jede einzelne Taste exakt
	for i: int in range(current_events.size()):
		var c_ev: InputEvent = current_events[i] as InputEvent
		var d_ev: InputEvent = default_events[i]
		
		# Wenn der Typ unterschiedlich ist (z.B. Key vs. Joypad)
		if c_ev.get_class() != d_ev.get_class():
			return false
			
		if c_ev is InputEventKey and d_ev is InputEventKey:
			if c_ev.physical_keycode != d_ev.physical_keycode or c_ev.keycode != d_ev.keycode:
				return false
				
		elif c_ev is InputEventJoypadButton and d_ev is InputEventJoypadButton:
			if c_ev.button_index != d_ev.button_index:
				return false
				
	# Alles stimmt überein -> Einstellung ist unverändert
	return true
