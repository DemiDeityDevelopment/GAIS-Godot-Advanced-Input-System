@tool
class_name GaisProfiles
extends RefCounted

## Save profiles: every profile is a folder with its own key bindings and combos
## (user://gais/profiles/<name>/custom_input_settings.json and combo_settings.json, plain JSON
## via GaisSaveFile: a changed save file can never run code).
## There is always a "default" profile, which is used until another one is selected.
##
## To switch profiles at runtime use GaisInputLoader.switch_profile(name): it also re-applies the
## bindings to the InputMap, reloads the combos and emits GaisInputLoader.profile_changed.
## The functions here only manage the folders and remember the current profile.

const ROOT_DIR: String = "user://gais/"
const PROFILES_DIR: String = "user://gais/profiles/"
## Remembers the selected profile between game starts
const STATE_PATH: String = "user://gais/profiles.json"
## ConfigFile version of STATE_PATH (until 2026-12-09)
const LEGACY_STATE_PATH: String = "user://gais/profiles.cfg"
const DEFAULT_PROFILE: String = "default"
const MAX_NAME_LENGTH: int = 64
## Written into every save file (key "version") for future format changes
const SAVE_VERSION: int = GaisSaveFile.VERSION
## Save files from before profiles -> moved into the default profile once
const LEGACY_FILES: Dictionary = {
	"user://custom_input_settings.cfg": "custom_input_settings.cfg",
	"user://combo_settings.cfg": "combo_settings.cfg",
}

static var _current: String = ""


## Name of the active profile
static func get_current() -> String:
	if _current == "":
		_initialize()
	return _current


## Selects a profile (it must exist). Returns false if not.
## Does NOT reload bindings or combos: use GaisInputLoader.switch_profile() for that.
static func set_current(profile: String) -> bool:
	get_current()
	if not has_profile(profile):
		return false
	_current = profile
	GaisSaveFile.write(STATE_PATH, {"current": profile})
	return true


## All profiles, "default" first, then alphabetically
static func list_profiles() -> PackedStringArray:
	get_current()
	var result := PackedStringArray()
	for dir_name: String in DirAccess.get_directories_at(PROFILES_DIR):
		if is_valid_name(dir_name) and dir_name != DEFAULT_PROFILE:
			result.append(dir_name)
	result.sort()
	result.insert(0, DEFAULT_PROFILE)
	return result


static func has_profile(profile: String) -> bool:
	return is_valid_name(profile) and DirAccess.dir_exists_absolute(PROFILES_DIR + profile)


## Allowed profile names: not empty, at most 64 characters, usable as a folder name
static func is_valid_name(profile: String) -> bool:
	return profile != "" and profile.length() <= MAX_NAME_LENGTH and profile.is_valid_filename() \
		and not profile.begins_with(".") and profile.strip_edges() == profile


## Creates a profile, empty or as a copy of copy_from. Returns false if the name is invalid or taken.
static func create_profile(profile: String, copy_from: String = "") -> bool:
	get_current()
	if not is_valid_name(profile) or has_profile(profile):
		return false
	if copy_from != "" and not has_profile(copy_from):
		return false
	if DirAccess.make_dir_recursive_absolute(PROFILES_DIR + profile) != OK:
		return false
	if copy_from != "":
		for file: String in DirAccess.get_files_at(PROFILES_DIR + copy_from):
			DirAccess.copy_absolute(PROFILES_DIR + copy_from + "/" + file, PROFILES_DIR + profile + "/" + file)
	return true


static func copy_profile(from: String, to: String) -> bool:
	return create_profile(to, from)


## Deletes a profile and its files. The default profile cannot be deleted.
## Deleting the active profile selects the default profile.
static func delete_profile(profile: String) -> bool:
	if profile == DEFAULT_PROFILE or not has_profile(profile):
		return false
	_remove_dir_recursive(PROFILES_DIR + profile)
	if get_current() == profile:
		set_current(DEFAULT_PROFILE)
	return not has_profile(profile)


## Renames a profile (not the default profile). Keeps it active if it was active.
static func rename_profile(old_name: String, new_name: String) -> bool:
	if old_name == DEFAULT_PROFILE or not has_profile(old_name) or not is_valid_name(new_name) or has_profile(new_name):
		return false
	if DirAccess.rename_absolute(PROFILES_DIR + old_name, PROFILES_DIR + new_name) != OK:
		return false
	if get_current() == old_name:
		set_current(new_name)
	return true


## Folder of a profile (default: the active one), ending with "/"
static func get_profile_dir(profile: String = "") -> String:
	if profile == "":
		profile = get_current()
	return PROFILES_DIR + profile + "/"


## Path of a save file inside a profile (default: the active one)
static func get_file_path(file_name: String, profile: String = "") -> String:
	return get_profile_dir(profile) + file_name


## Deletes all profiles and the remembered selection (used when the plugin is disabled in the editor)
static func delete_all() -> void:
	if DirAccess.dir_exists_absolute(PROFILES_DIR):
		_remove_dir_recursive(PROFILES_DIR)
	for path: String in [STATE_PATH, LEGACY_STATE_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	_current = ""


static func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(PROFILES_DIR + DEFAULT_PROFILE)
	_migrate_legacy_files()
	GaisSaveFile.migrate_legacy_cfg(LEGACY_STATE_PATH, STATE_PATH, [] as Array[String],
		func(config: ConfigFile) -> Dictionary:
			return {"current": str(config.get_value("profiles", "current", DEFAULT_PROFILE))})
	var profile: String = str(GaisSaveFile.read(STATE_PATH).get("current", DEFAULT_PROFILE))
	_current = profile if has_profile(profile) else DEFAULT_PROFILE


## Old save files in user:// -> default profile (only if the profile has no such file yet)
static func _migrate_legacy_files() -> void:
	for old_path: String in LEGACY_FILES:
		var new_path: String = PROFILES_DIR + DEFAULT_PROFILE + "/" + LEGACY_FILES[old_path]
		if FileAccess.file_exists(old_path) and not FileAccess.file_exists(new_path):
			DirAccess.rename_absolute(old_path, new_path)


static func _remove_dir_recursive(path: String) -> void:
	for file: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file))
	for sub: String in DirAccess.get_directories_at(path):
		_remove_dir_recursive(path.path_join(sub))
	DirAccess.remove_absolute(path)
