extends RefCounted
class_name GaisComboSettings

## Stores the combos changed by the player as JSON in the active profile
## (user://gais/profiles/<profile>/combo_settings.json, see GaisProfiles).
## Deliberately no .tres or ConfigFile: both can create objects with scripts from a changed
## save file and run them while loading (see GaisSaveFile).

const FILE_NAME: String = "combo_settings.json"
## ConfigFile save of the same profile (until 2026-12-09), converted to JSON once
const LEGACY_FILE_NAME: String = "combo_settings.cfg"
## Save file from before profiles (moved into the default profile automatically)
const LEGACY_CFG_PATH: String = "user://combo_settings.cfg"
## Old resource save file (until 2026-12), no longer loaded and deleted on the first save
const LEGACY_SAVE_PATH: String = "user://combo_settings.tres"
const LEGACY_SECTION: String = "Combos"
const KEY_COMBOS: String = "combos"

## Combo action -> Array of step names (Strings, "" = empty slot)
var _combos: Dictionary = {}
var _path: String = ""


## Path of the save file (default: active profile)
static func get_save_path(profile: String = "") -> String:
	return GaisProfiles.get_file_path(FILE_NAME, profile)


## Loads the file of a profile (default: active profile)
static func get_instance(profile: String = "") -> GaisComboSettings:
	var instance := GaisComboSettings.new()
	instance._path = get_save_path(profile)
	GaisSaveFile.migrate_legacy_cfg(GaisProfiles.get_file_path(LEGACY_FILE_NAME, profile), instance._path,
		[] as Array[String], _convert_legacy)
	var combos: Variant = GaisSaveFile.read(instance._path).get(KEY_COMBOS, {})
	if combos is Dictionary:
		instance._combos = combos
	return instance


## Saves a combo sequence (empty slots are kept).
## Only if Gais -> Combo Manager -> Save Changed Combos is on.
func save_combo(combo_name: StringName, sequence: Array[StringName]) -> void:
	if not GaisSettings.get_bool(GaisSettings.COMBO_SAVE_CHANGES):
		return
	var data: Array = []
	for step: StringName in sequence:
		data.append(String(step))
	_combos[String(combo_name)] = data
	_save()


## Loads a combo sequence ([] if not saved)
func get_combo(combo_name: StringName) -> Array[StringName]:
	var result: Array[StringName] = []
	var data: Variant = _combos.get(String(combo_name), [])
	if data is Array:
		for step: Variant in data:
			result.append(StringName(str(step)))
	return result


func has_combo(combo_name: StringName) -> bool:
	return _combos.has(String(combo_name))


## Deletes a saved combo (the library default applies again)
func erase_combo(combo_name: StringName) -> void:
	if not GaisSettings.get_bool(GaisSettings.COMBO_SAVE_CHANGES):
		return
	if _combos.erase(String(combo_name)):
		_save()


func _save() -> void:
	GaisSaveFile.write(_path, {KEY_COMBOS: _combos})
	if FileAccess.file_exists(LEGACY_SAVE_PATH):
		DirAccess.remove_absolute(LEGACY_SAVE_PATH)


## Old ConfigFile ([Combos] name = PackedStringArray) -> JSON data
static func _convert_legacy(config: ConfigFile) -> Dictionary:
	var combos: Dictionary = {}
	if config.has_section(LEGACY_SECTION):
		for combo_name: String in config.get_section_keys(LEGACY_SECTION):
			var data: Variant = config.get_value(LEGACY_SECTION, combo_name, [])
			if data is PackedStringArray or data is Array:
				var steps: Array = []
				for step: Variant in data:
					steps.append(str(step))
				combos[combo_name] = steps
	return {KEY_COMBOS: combos}
