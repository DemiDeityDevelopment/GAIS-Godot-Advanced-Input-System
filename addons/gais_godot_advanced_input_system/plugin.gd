@tool
extends EditorPlugin

# --- AUTOLOADS ---
const AUTOLOAD_DEVICE_NAME: String = "GaisDeviceManager"
const AUTOLOAD_DEVICE_PATH: String = "res://addons/gais_godot_advanced_input_system/core/device_manager.gd"

const AUTOLOAD_COMBO_NAME: String = "GaisComboManager"
const AUTOLOAD_COMBO_PATH: String = "res://addons/gais_godot_advanced_input_system/core/combo_manager.gd"

const AUTOLOAD_INPUT_NAME: String = "GaisInputLoader"
const AUTOLOAD_INPUT_PATH: String = "res://addons/gais_godot_advanced_input_system/core/input_loader.gd"

const AUTOLOAD_BUFFER_NAME: String = "GaisInputBuffer"
const AUTOLOAD_BUFFER_PATH: String = "res://addons/gais_godot_advanced_input_system/core/input_buffer.gd"

const AUTOLOAD_PLAYERS_NAME: String = "GaisLocalPlayers"
const AUTOLOAD_PLAYERS_PATH: String = "res://addons/gais_godot_advanced_input_system/core/local_players.gd"

const AUTOLOAD_GAIS_INPUT_NAME: String = "GaisInput"
const AUTOLOAD_GAIS_INPUT_PATH: String = "res://addons/gais_godot_advanced_input_system/core/gais_input.gd"

## All autoloads of the plugin, in load order
const AUTOLOADS: Dictionary[String, String] = {
	AUTOLOAD_DEVICE_NAME: AUTOLOAD_DEVICE_PATH,
	AUTOLOAD_COMBO_NAME: AUTOLOAD_COMBO_PATH,
	AUTOLOAD_INPUT_NAME: AUTOLOAD_INPUT_PATH,
	AUTOLOAD_BUFFER_NAME: AUTOLOAD_BUFFER_PATH,
	AUTOLOAD_PLAYERS_NAME: AUTOLOAD_PLAYERS_PATH,
	AUTOLOAD_GAIS_INPUT_NAME: AUTOLOAD_GAIS_INPUT_PATH,
}
## Internal project setting: autoloads the plugin has already offered to this project.
## A new plugin version adds only autoloads that are not in it, so an autoload the developer
## removed on purpose (e.g. GaisComboManager) is not added again.
const KNOWN_AUTOLOADS_SETTING: String = "gais/plugin/known_autoloads"
## Autoloads that existed before KNOWN_AUTOLOADS_SETTING (2026-12-09): counted as known in
## projects that do not have the setting yet
const AUTOLOADS_BEFORE_TRACKING: Array[String] = ["DeviceManager", "ComboManager", "InputLoader", "InputBuffer", "LocalPlayers"]
## Autoloads renamed with the Gais prefix (2026-12-09): old name -> new name. On editor start an
## old entry is replaced by the new one; an old one the developer had removed stays removed.
const RENAMED_AUTOLOADS: Dictionary[String, String] = {
	"DeviceManager": "GaisDeviceManager",
	"ComboManager": "GaisComboManager",
	"InputLoader": "GaisInputLoader",
	"InputBuffer": "GaisInputBuffer",
	"LocalPlayers": "GaisLocalPlayers",
}

## Autoloads of earlier versions that pointed into this plugin (removed automatically)
const LEGACY_AUTOLOADS: Array[String] = ["PlayerManager"]
const PLUGIN_DIR: String = "res://addons/gais_godot_advanced_input_system/"

# Define the keys and joypad buttons here (use StringName &"..." for the keys)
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
	# Type, file hint and default value are not stored in project.godot -> set them on every editor start
	_register_settings()
	_remove_legacy_autoloads()
	_rename_old_autoloads()
	# After a plugin update: add autoloads that are new in this version (no disable/enable needed)
	_add_new_autoloads()


func _enable_plugin() -> void:
	# Enabling adds every autoload (also ones removed earlier) and remembers them as known
	for autoload_name: String in AUTOLOADS:
		add_autoload_singleton(autoload_name, AUTOLOADS[autoload_name])
	_set_known_autoloads(PackedStringArray(AUTOLOADS.keys()))
	_add_custom_inputs()
	_add_settings()
	print("GAIS plugin: enabled")


## Adds autoloads this project has never seen (new in this plugin version). Autoloads the
## developer removed on purpose stay removed, because they are in the known list.
func _add_new_autoloads() -> void:
	var known: PackedStringArray = get_known_autoloads()
	var added: bool = false
	for autoload_name: String in AUTOLOADS:
		if known.has(autoload_name):
			continue
		known.append(autoload_name)
		added = true
		if not ProjectSettings.has_setting("autoload/" + autoload_name):
			add_autoload_singleton(autoload_name, AUTOLOADS[autoload_name])
			print("GAIS plugin: added new autoload ", autoload_name)
	if added or not ProjectSettings.has_setting(KNOWN_AUTOLOADS_SETTING):
		_set_known_autoloads(known)


## Replaces autoloads of the old names (without Gais prefix) by the new ones. An old name that
## is known but missing was removed by the developer: its new name counts as known (not added).
func _rename_old_autoloads() -> void:
	var known: PackedStringArray = get_known_autoloads()
	var changed: bool = false
	for old_name: String in RENAMED_AUTOLOADS:
		var new_name: String = RENAMED_AUTOLOADS[old_name]
		var setting: String = "autoload/" + old_name
		if ProjectSettings.has_setting(setting) and is_legacy_autoload_value(str(ProjectSettings.get_setting(setting))):
			remove_autoload_singleton(old_name)
			if ProjectSettings.has_setting(setting):
				ProjectSettings.set_setting(setting, null)
			if not ProjectSettings.has_setting("autoload/" + new_name):
				add_autoload_singleton(new_name, AUTOLOADS[new_name])
			print("GAIS plugin: renamed autoload ", old_name, " -> ", new_name)
			changed = true
		if known.has(old_name):
			known.remove_at(known.find(old_name))
			if not known.has(new_name):
				known.append(new_name)
			changed = true
	if changed:
		_set_known_autoloads(known)


## Autoloads already offered to this project (see KNOWN_AUTOLOADS_SETTING)
static func get_known_autoloads() -> PackedStringArray:
	if ProjectSettings.has_setting(KNOWN_AUTOLOADS_SETTING):
		return PackedStringArray(ProjectSettings.get_setting(KNOWN_AUTOLOADS_SETTING))
	return PackedStringArray(AUTOLOADS_BEFORE_TRACKING)


func _set_known_autoloads(known: PackedStringArray) -> void:
	ProjectSettings.set_setting(KNOWN_AUTOLOADS_SETTING, known)
	ProjectSettings.set_as_internal(KNOWN_AUTOLOADS_SETTING, true)
	ProjectSettings.save()


## Removes autoloads that older plugin versions registered under another name
func _remove_legacy_autoloads() -> void:
	for autoload_name: String in LEGACY_AUTOLOADS:
		var setting: String = "autoload/" + autoload_name
		if ProjectSettings.has_setting(setting) and is_legacy_autoload_value(str(ProjectSettings.get_setting(setting))):
			remove_autoload_singleton(autoload_name)
			# remove_autoload_singleton does not always clear a broken entry -> make sure it is gone
			if ProjectSettings.has_setting(setting):
				ProjectSettings.set_setting(setting, null)
			ProjectSettings.save()
			print("GAIS plugin: removed old autoload ", autoload_name)


## true if an autoload entry ("*res://..." or "*uid://...") points into this plugin, or is a
## uid whose file no longer exists (the old script was deleted)
static func is_legacy_autoload_value(value: String) -> bool:
	var path: String = value.trim_prefix("*")
	if path.begins_with("uid://"):
		var id: int = ResourceUID.text_to_id(path)
		if id == ResourceUID.INVALID_ID or not ResourceUID.has_id(id):
			return true
		path = ResourceUID.get_id_path(id)
	return path.begins_with(PLUGIN_DIR)


func _disable_plugin() -> void:
	# Remove autoloads only when the plugin is disabled (not when the editor closes)
	for autoload_name: String in AUTOLOADS:
		remove_autoload_singleton(autoload_name)
	_remove_custom_inputs()
	# Saves (profiles) stay unless the project asks for a clean-up
	if GaisSettings.get_bool(GaisSettings.INPUT_DELETE_SAVES_ON_DISABLE):
		_delete_save_files()
	print("GAIS plugin: disabled")


# ==============================================================================
# --- PROJECT SETTINGS (Gais) ---
# ==============================================================================
# Project -> Project Settings -> Gais (all entries are defined in GaisSettings):
#   Device Manager: device mapping, device switching thresholds, debug
#   Combo Manager:  combo library, time window, mode, cooldown, input source, pause, filters, load/save, debug
#   Input Loader:   load saved key bindings / save changes, duplicate markers
#   Input Buffer:   buffer time and buffered actions
# This way every project can use its own values without changing the plugin folder.
# When the plugin is disabled the settings stay (they are not lost).

## Creates the settings (only if missing, own values are never overwritten)
func _add_settings() -> void:
	_register_settings()
	ProjectSettings.save()


## Registers all settings from GaisSettings. If something was created or an old
## key (earlier setting names) was migrated, the project settings are saved right away.
func _register_settings() -> void:
	if GaisSettings.register_all():
		ProjectSettings.save()


## Deletes the user saves (all profiles) when the plugin is disabled in the editor
## and gais/input_loader/delete_saves_on_disable is on.
## The paths come straight from the save classes so they never drift apart.
func _delete_save_files() -> void:
	GaisProfiles.delete_all()
	print("Plugin cleanup: all save profiles deleted.")
	var save_files: Array[String] = [GaisPlayerInputSaveData.LEGACY_SAVE_PATH, GaisComboSettings.LEGACY_CFG_PATH, GaisComboSettings.LEGACY_SAVE_PATH]
	for path: String in save_files:
		if FileAccess.file_exists(path):
			var err: Error = DirAccess.remove_absolute(path)
			if err == OK:
				print("Plugin cleanup: save data (" + path + ") deleted.")
			else:
				push_error("Plugin cleanup: error while deleting ", path, ". Error code: ", err)


func _add_custom_inputs() -> void:
	var changed: bool = false
	
	for action_name: StringName in custom_inputs.keys():
		var setting_name: String = "input/" + String(action_name)
		
		# Only add if the action does not exist yet
		if not ProjectSettings.has_setting(setting_name):
			var events: Array[InputEvent] = _get_default_events_for_action(action_name)
			
			# Add the action to the project settings
			var action_dict: Dictionary = {
				"deadzone": 0.5,
				"events": events
			}
			ProjectSettings.set_setting(setting_name, action_dict)
			changed = true
	
	if changed:
		ProjectSettings.save() 
		print("Custom UI actions were added to the InputMap.")


func _remove_custom_inputs() -> void:
	var changed: bool = false
	
	for action_name: StringName in custom_inputs.keys():
		var setting_name: String = "input/" + String(action_name)
		
		if ProjectSettings.has_setting(setting_name):
			# SAFETY CHECK: only delete if the developer has not changed anything
			if _is_setting_unmodified(action_name):
				ProjectSettings.set_setting(setting_name, null) 
				changed = true
			else:
				print("Plugin cleanup: '", action_name, "' was modified and will NOT be deleted.")
			
	if changed:
		ProjectSettings.save()
		print("Unchanged custom UI actions were removed from the InputMap.")


# ==============================================================================
# --- HELPERS FOR COMPARISON AND GENERATION ---
# ==============================================================================

## Builds the list of InputEvents from the definitions in custom_inputs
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


## Checks whether the current settings exactly match this script's defaults
func _is_setting_unmodified(action_name: StringName) -> bool:
	var setting_name: String = "input/" + String(action_name)
	
	var current_setting: Variant = ProjectSettings.get_setting(setting_name)
	if not current_setting is Dictionary or not current_setting.has("events"):
		return false
		
	var current_events: Array = current_setting["events"]
	var default_events: Array[InputEvent] = _get_default_events_for_action(action_name)
	
	# Does the number of events still match?
	if current_events.size() != default_events.size():
		return false
		
	# Compare every single event exactly
	for i: int in range(current_events.size()):
		var c_ev: InputEvent = current_events[i] as InputEvent
		var d_ev: InputEvent = default_events[i]
		
		# If the type differs (e.g. key vs. joypad)
		if c_ev.get_class() != d_ev.get_class():
			return false
			
		if c_ev is InputEventKey and d_ev is InputEventKey:
			if c_ev.physical_keycode != d_ev.physical_keycode or c_ev.keycode != d_ev.keycode:
				return false
				
		elif c_ev is InputEventJoypadButton and d_ev is InputEventJoypadButton:
			if c_ev.button_index != d_ev.button_index:
				return false
				
	# Everything matches -> the setting is unchanged
	return true
