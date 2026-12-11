class_name GaisPlayerInputSaveData

## Stores the player's key bindings as JSON in the active profile
## (user://gais/profiles/<profile>/custom_input_settings.json, see GaisProfiles).
## Plain data only: the events are rebuilt by GaisSaveFile, so a changed or shared save
## file can never run code (a ConfigFile with InputEvent objects could).

const FILE_NAME: String = "custom_input_settings.json"
## ConfigFile save of the same profile (until 2026-12-09), converted to JSON once
const LEGACY_FILE_NAME: String = "custom_input_settings.cfg"
## Save file from before profiles (moved into the default profile automatically)
const LEGACY_SAVE_PATH: String = "user://custom_input_settings.cfg"
const LEGACY_SECTION: String = "Keybinds"
const KEY_BINDINGS: String = "bindings"

## Action name -> Array of event dictionaries (GaisSaveFile.event_to_data)
var _bindings: Dictionary = {}
var _path: String = ""


## Path of the save file (default: active profile)
static func get_save_path(profile: String = "") -> String:
	return GaisProfiles.get_file_path(FILE_NAME, profile)


## Loads the save file of a profile (default: active profile)
static func get_instance(profile: String = "") -> GaisPlayerInputSaveData:
	var instance := GaisPlayerInputSaveData.new()
	instance._path = get_save_path(profile)
	GaisSaveFile.migrate_legacy_cfg(GaisProfiles.get_file_path(LEGACY_FILE_NAME, profile), instance._path,
		GaisSaveFile.LEGACY_EVENT_CLASSES, _convert_legacy)
	var data: Dictionary = GaisSaveFile.read(instance._path)
	var bindings: Variant = data.get(KEY_BINDINGS, {})
	if bindings is Dictionary:
		instance._bindings = bindings
	return instance


## Only saves if Gais -> Input Loader -> Save Changed Bindings is on
func save_action(action: StringName, events: Array) -> void:
	if not GaisSettings.get_bool(GaisSettings.INPUT_SAVE_CHANGES):
		return
	var data: Array = []
	for event: Variant in events:
		if event is InputEvent:
			var event_data: Dictionary = GaisSaveFile.event_to_data(event)
			if not event_data.is_empty():
				data.append(event_data)
	_bindings[String(action)] = data
	_save()


## Returns [] if Gais -> Input Loader -> Load Saved Bindings is off or the action was not saved
func get_saved_action(action: StringName) -> Array:
	if not GaisSettings.get_bool(GaisSettings.INPUT_LOAD_SAVED):
		return []
	var result: Array = []
	var data: Variant = _bindings.get(String(action), [])
	if data is Array:
		for event_data: Variant in data:
			var event: InputEvent = GaisSaveFile.data_to_event(event_data)
			if event != null:
				result.append(event)
	return result


## true if the action has a saved entry (independent of Load Saved Bindings)
func has_action(action: StringName) -> bool:
	return _bindings.has(String(action))


## Names of all saved actions ([] if Load Saved Bindings is off)
func get_saved_actions() -> Array[StringName]:
	var result: Array[StringName] = []
	if not GaisSettings.get_bool(GaisSettings.INPUT_LOAD_SAVED):
		return result
	for key: Variant in _bindings:
		result.append(StringName(str(key)))
	return result


func erase_action(action: StringName) -> void:
	if not GaisSettings.get_bool(GaisSettings.INPUT_SAVE_CHANGES):
		return
	if _bindings.erase(String(action)):
		_save()


func _save() -> void:
	GaisSaveFile.write(_path, {KEY_BINDINGS: _bindings})


## Old ConfigFile ([Keybinds] action = [InputEvent, ...]) -> JSON data
static func _convert_legacy(config: ConfigFile) -> Dictionary:
	var bindings: Dictionary = {}
	if config.has_section(LEGACY_SECTION):
		for action: String in config.get_section_keys(LEGACY_SECTION):
			var data: Array = []
			var events: Variant = config.get_value(LEGACY_SECTION, action, [])
			if events is Array:
				for event: Variant in events:
					if event is InputEvent:
						var event_data: Dictionary = GaisSaveFile.event_to_data(event)
						if not event_data.is_empty():
							data.append(event_data)
			bindings[action] = data
	return {KEY_BINDINGS: bindings}
