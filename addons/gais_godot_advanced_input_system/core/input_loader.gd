extends Node

## Loads the player's saved key bindings on start and applies them to the InputMap.
## Saving happens in the rebinding menus via GaisPlayerInputSaveData.
## Also switches save profiles (see GaisProfiles): bindings and combos of the new profile are applied.
## Settings: Project Settings -> Gais -> Input Loader (load_saved_bindings, save_changed_bindings).

## The active profile changed (rebinding and combo menus rebuild themselves)
signal profile_changed(profile: String)


func _ready() -> void:
	profile_changed.connect(func(profile: String) -> void: _debug("Active profile: %s" % profile))
	if GaisSettings.get_bool(GaisSettings.INPUT_LOAD_SAVED):
		_load_saved_inputs()


## Prints only with Gais -> Input Loader -> Debug Prints
func _debug(message: String) -> void:
	GaisSettings.debug_print(GaisSettings.DEBUG_INPUT_LOADER, "GaisInputLoader", message)


# ==============================================================================
# --- PROFILES ---
# ==============================================================================

func get_current_profile() -> String:
	return GaisProfiles.get_current()


func list_profiles() -> PackedStringArray:
	return GaisProfiles.list_profiles()


## Creates a profile (empty or as a copy). Does not switch to it.
func create_profile(profile: String, copy_from: String = "") -> bool:
	var created: bool = GaisProfiles.create_profile(profile, copy_from)
	_debug("Create profile '%s'%s: %s" % [profile, " (copy of '%s')" % copy_from if copy_from != "" else "", "ok" if created else "failed"])
	return created


## Deletes a profile. If it was active, the default profile is applied.
func delete_profile(profile: String) -> bool:
	var was_current: bool = profile == GaisProfiles.get_current()
	if not GaisProfiles.delete_profile(profile):
		_debug("Delete profile '%s': failed" % profile)
		return false
	_debug("Deleted profile '%s'" % profile)
	GaisAccessibility.clear_cache()
	if was_current:
		_apply_current_profile()
	return true


func rename_profile(old_name: String, new_name: String) -> bool:
	var was_current: bool = old_name == GaisProfiles.get_current()
	if not GaisProfiles.rename_profile(old_name, new_name):
		_debug("Rename profile '%s' -> '%s': failed" % [old_name, new_name])
		return false
	_debug("Renamed profile '%s' -> '%s'" % [old_name, new_name])
	GaisAccessibility.clear_cache()
	if was_current:
		profile_changed.emit(new_name)
	return true


## Switches to another profile: resets the InputMap to the project defaults, applies the
## profile's saved bindings, reloads its combos and emits profile_changed.
func switch_profile(profile: String) -> bool:
	if not GaisProfiles.set_current(profile):
		_debug("Switch to profile '%s': failed" % profile)
		return false
	_apply_current_profile()
	return true


## Re-applies the bindings of the active profile (InputMap = project defaults + saved bindings)
func reload_bindings() -> void:
	InputMap.load_from_project_settings()
	if GaisSettings.get_bool(GaisSettings.INPUT_LOAD_SAVED):
		_load_saved_inputs()
	var local_players: Node = get_node_or_null(^"/root/GaisLocalPlayers")
	if local_players != null:
		local_players.refresh_bindings()


func _apply_current_profile() -> void:
	reload_bindings()
	var combo_manager: Node = get_node_or_null(^"/root/GaisComboManager")
	if combo_manager != null:
		combo_manager.reload_saved_sequences()
	profile_changed.emit(GaisProfiles.get_current())


# ==============================================================================
# --- EXPORT / IMPORT ---
# ==============================================================================

## Marker and format version of an export file
const EXPORT_KEY: String = "gais_export"
const EXPORT_VERSION: int = 1


## Writes key bindings, combos and accessibility options of a profile (default: active one)
## into one JSON file, e.g. to move them to another PC or share them. Returns OK or an error.
func export_profile(path: String, profile: String = "") -> Error:
	var error: Error = _export_profile(path, profile)
	_debug("Export profile '%s' to %s: %s" % [profile if profile != "" else GaisProfiles.get_current(), path, error_string(error)])
	return error


func _export_profile(path: String, profile: String) -> Error:
	if profile == "":
		profile = GaisProfiles.get_current()
	if not GaisProfiles.has_profile(profile):
		return ERR_DOES_NOT_EXIST
	return GaisSaveFile.write(path, {
		EXPORT_KEY: EXPORT_VERSION,
		"profile": profile,
		"bindings": GaisSaveFile.read(GaisPlayerInputSaveData.get_save_path(profile)).get(GaisPlayerInputSaveData.KEY_BINDINGS, {}),
		"combos": GaisSaveFile.read(GaisComboSettings.get_save_path(profile)).get(GaisComboSettings.KEY_COMBOS, {}),
		"accessibility": GaisAccessibility.get_instance(profile).to_data(),
	})


## Reads an export file into a profile (default: active one; created if missing) and applies it
## right away (active profile and local players using it). The file is plain JSON: every value
## is checked and rebuilt, so a shared file can never run code. Returns OK or an error.
func import_profile(path: String, profile: String = "") -> Error:
	var error: Error = _import_profile(path, profile)
	_debug("Import %s into profile '%s': %s" % [path, profile if profile != "" else GaisProfiles.get_current(), error_string(error)])
	return error


func _import_profile(path: String, profile: String) -> Error:
	if not FileAccess.file_exists(path):
		return ERR_FILE_NOT_FOUND
	var data: Dictionary = GaisSaveFile.read(path)
	if not data.has(EXPORT_KEY):
		return ERR_FILE_UNRECOGNIZED
	if profile == "":
		profile = GaisProfiles.get_current()
	if not GaisProfiles.has_profile(profile) and not GaisProfiles.create_profile(profile):
		return ERR_INVALID_PARAMETER

	# Key bindings: rebuilt event by event, unknown entries are dropped
	var bindings: Dictionary = {}
	var raw_bindings: Variant = data.get("bindings", {})
	if raw_bindings is Dictionary:
		for action: Variant in raw_bindings:
			var events: Array = []
			if raw_bindings[action] is Array:
				for event_data: Variant in raw_bindings[action]:
					var event: InputEvent = GaisSaveFile.data_to_event(event_data)
					if event != null:
						events.append(GaisSaveFile.event_to_data(event))
			bindings[str(action)] = events
	# Combos: only lists of action names
	var combos: Dictionary = {}
	var raw_combos: Variant = data.get("combos", {})
	if raw_combos is Dictionary:
		for combo: Variant in raw_combos:
			if raw_combos[combo] is Array:
				combos[str(combo)] = (raw_combos[combo] as Array).map(func(step: Variant) -> String: return str(step))
	var accessibility := GaisAccessibility.new()
	var raw_accessibility: Variant = data.get("accessibility", {})
	accessibility.load_data(raw_accessibility if raw_accessibility is Dictionary else {})

	var error: Error = GaisSaveFile.write(GaisPlayerInputSaveData.get_save_path(profile), {GaisPlayerInputSaveData.KEY_BINDINGS: bindings})
	if error == OK:
		error = GaisSaveFile.write(GaisComboSettings.get_save_path(profile), {GaisComboSettings.KEY_COMBOS: combos})
	if error == OK:
		error = GaisSaveFile.write(GaisAccessibility.get_save_path(profile), accessibility.to_data())
	GaisAccessibility.clear_cache()
	if error != OK:
		return error

	if profile == GaisProfiles.get_current():
		_apply_current_profile()
	var local_players: Node = get_node_or_null(^"/root/GaisLocalPlayers")
	if local_players != null:
		for player: int in local_players.get_player_indices():
			if local_players.get_player_profile(player) == profile:
				local_players.set_player_profile(player, profile)
	return OK


# ==============================================================================
# --- LOADING ---
# ==============================================================================

func _load_saved_inputs() -> void:
	var res: GaisPlayerInputSaveData = GaisPlayerInputSaveData.get_instance()
	var loaded: PackedStringArray = []
	
	for action: StringName in InputMap.get_actions():
		var saved_events: Array = res.get_saved_action(action)
		
		var has_valid_events: bool = false
		for event: Variant in saved_events:
			# Check that it is not null AND really an InputEvent
			if event != null and event is InputEvent:
				has_valid_events = true
				break
				
		if has_valid_events:
			# 1. Remove the old default events
			InputMap.action_erase_events(action)
			loaded.append(action)
			
			# 2. Add the player's saved events
			for event: Variant in saved_events:
				if event != null and event is InputEvent:
					InputMap.action_add_event(action, event)
	_debug("Loaded saved bindings of profile '%s': %s" % [GaisProfiles.get_current(), ", ".join(loaded) if not loaded.is_empty() else "none"])
