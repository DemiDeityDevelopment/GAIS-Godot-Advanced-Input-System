@tool
extends RefCounted
class_name GaisSettings

## All GAIS settings under Project -> Project Settings -> General -> Gais.
## One section per manager: Device Manager, Combo Manager, Input Loader.
## The plugin registers them on editor start (type, hint, default value).
## At runtime read them with the static functions below. Values changed at runtime
## (set_value) last until the game ends and are not written to project.godot.
## Note: Godot (still in 4.8) cannot show tooltips for custom project settings, so every setting
## is described here and in the README.

# --- Device Manager ---
const DEVICE_MAPPING: String = "gais/device_manager/device_mapping"
const JOYPAD_SWITCH_DEADZONE: String = "gais/device_manager/joypad_switch_deadzone"
const VR_ACTIVITY_THRESHOLD: String = "gais/device_manager/vr_activity_threshold"
const RELEASE_FLASH_MS: String = "gais/device_manager/release_flash_ms"
const DEBUG_DEVICE_DETECTION: String = "gais/device_manager/debug_device_detection"
const DEBUG_ICON_PATHS: String = "gais/device_manager/debug_icon_paths"
const DEBUG_ICON_PATHS_BY_NAME: String = "gais/device_manager/debug_icon_paths_by_name"
const VIBRATION_ENABLED: String = "gais/device_manager/vibration_enabled"
const VIBRATION_STRENGTH: String = "gais/device_manager/vibration_strength"
const VR_HAPTIC_ACTION: String = "gais/device_manager/vr_haptic_action"

# --- Combo Manager ---
const COMBO_LIBRARY: String = "gais/combo_manager/combo_library"
const COMBO_TIME_WINDOW: String = "gais/combo_manager/default_time_window"
const COMBO_MODE: String = "gais/combo_manager/default_mode"
const COMBO_TIMING_MODE: String = "gais/combo_manager/timing_mode"
const COMBO_GLOBAL_COOLDOWN: String = "gais/combo_manager/global_cooldown"
const COMBO_CANCEL_OTHERS: String = "gais/combo_manager/cancel_others_on_trigger"
const COMBO_CONSUME_FINAL_INPUT: String = "gais/combo_manager/consume_final_input"
const COMBO_INPUT_SOURCE: String = "gais/combo_manager/input_source"
const COMBO_AXIS_THRESHOLD: String = "gais/combo_manager/axis_threshold"
const COMBO_START_PAUSED: String = "gais/combo_manager/start_paused"
const COMBO_FOLLOW_TREE_PAUSE: String = "gais/combo_manager/follow_tree_pause"
const COMBO_IGNORED_ACTIONS: String = "gais/combo_manager/ignored_actions"
const COMBO_IGNORE_PREFIXES: String = "gais/combo_manager/ignore_prefixes"
const COMBO_BREAKER_ACTIONS: String = "gais/combo_manager/breaker_actions"
const COMBO_LOAD_SAVED: String = "gais/combo_manager/load_saved_combos"
const COMBO_SAVE_CHANGES: String = "gais/combo_manager/save_changed_combos"
const DEBUG_COMBOS: String = "gais/combo_manager/debug_prints"
const COMBO_HIGHLIGHT_DUPLICATES: String = "gais/combo_manager/highlight_duplicate_combos"
const COMBO_DUPLICATE_COLOR: String = "gais/combo_manager/duplicate_color"

# --- Input Loader ---
const INPUT_LOAD_SAVED: String = "gais/input_loader/load_saved_bindings"
const INPUT_SAVE_CHANGES: String = "gais/input_loader/save_changed_bindings"
const INPUT_HIGHLIGHT_DUPLICATES: String = "gais/input_loader/highlight_duplicate_bindings"
const INPUT_DUPLICATE_COLOR: String = "gais/input_loader/duplicate_color"
const INPUT_CANCEL_HOLD_TIME: String = "gais/input_loader/cancel_hold_time"
const INPUT_DELETE_SAVES_ON_DISABLE: String = "gais/input_loader/delete_saves_on_disable"
const DEBUG_INPUT_LOADER: String = "gais/input_loader/debug_prints"

# --- Local Players (local multiplayer) ---
const PLAYERS_MAX: String = "gais/local_players/max_players"
const PLAYERS_JOIN_ACTION: String = "gais/local_players/join_action"
const PLAYERS_LEAVE_ACTION: String = "gais/local_players/leave_action"
const PLAYERS_KEYBOARD_CAN_JOIN: String = "gais/local_players/keyboard_can_join"
const PLAYERS_JOIN_ON_START: String = "gais/local_players/join_on_start"
const PLAYERS_PROFILE_PREFIX: String = "gais/local_players/profile_prefix"
const PLAYERS_CONTROLLER_LIGHT: String = "gais/local_players/controller_light"
const DEBUG_LOCAL_PLAYERS: String = "gais/local_players/debug_prints"

# --- Input Buffer ---
const BUFFER_ENABLED: String = "gais/input_buffer/enabled"
const BUFFER_TIME: String = "gais/input_buffer/buffer_time"
const BUFFER_ACTIONS: String = "gais/input_buffer/buffered_actions"
const DEBUG_INPUT_BUFFER: String = "gais/input_buffer/debug_prints"

# --- Gais Input (contexts, triggers) ---
const INPUT_CONTEXTS: String = "gais/gais_input/contexts"
const INPUT_CONTEXTS_START_DISABLED: String = "gais/gais_input/contexts_disabled_on_start"
const TRIGGER_LIBRARY: String = "gais/gais_input/trigger_library"
const DEBUG_GAIS_INPUT: String = "gais/gais_input/debug_prints"

# --- Localization ---
const TRANSLATE_TEXTS: String = "gais/localization/translate_texts"

## Earlier keys -> current keys (taken over once on editor start, then removed)
const LEGACY_KEYS: Dictionary = {
	"gais/device_mapping": DEVICE_MAPPING,
	"gais/combo_library": COMBO_LIBRARY,
	"gais/resources/device_mapping": DEVICE_MAPPING,
	"gais/resources/combo_library": COMBO_LIBRARY,
	"gais/devices/joypad_switch_deadzone": JOYPAD_SWITCH_DEADZONE,
	"gais/devices/vr_activity_threshold": VR_ACTIVITY_THRESHOLD,
	"gais/devices/release_flash_ms": RELEASE_FLASH_MS,
	"gais/debug/device_detection": DEBUG_DEVICE_DETECTION,
	"gais/debug/icon_paths": DEBUG_ICON_PATHS,
	"gais/debug/icon_paths_by_name": DEBUG_ICON_PATHS_BY_NAME,
	"gais/debug/combo_prints": DEBUG_COMBOS,
	"gais/combos/default_time_window": COMBO_TIME_WINDOW,
	"gais/combos/default_mode": COMBO_MODE,
	"gais/combos/timing_mode": COMBO_TIMING_MODE,
	"gais/combos/global_cooldown": COMBO_GLOBAL_COOLDOWN,
	"gais/combos/input_source": COMBO_INPUT_SOURCE,
	"gais/combos/axis_threshold": COMBO_AXIS_THRESHOLD,
	"gais/combos/load_saved_combos": COMBO_LOAD_SAVED,
	"gais/combos/start_paused": COMBO_START_PAUSED,
	"gais/combos/follow_tree_pause": COMBO_FOLLOW_TREE_PAUSE,
	"gais/combos/ignored_actions": COMBO_IGNORED_ACTIONS,
	"gais/combos/ignore_prefixes": COMBO_IGNORE_PREFIXES,
	"gais/combos/breaker_actions": COMBO_BREAKER_ACTIONS,
	"gais/player_manager/max_players": PLAYERS_MAX,
	"gais/player_manager/join_action": PLAYERS_JOIN_ACTION,
	"gais/player_manager/leave_action": PLAYERS_LEAVE_ACTION,
	"gais/player_manager/keyboard_can_join": PLAYERS_KEYBOARD_CAN_JOIN,
	"gais/player_manager/join_on_start": PLAYERS_JOIN_ON_START,
}


## Cache of the default values (built on first use)
static var _defaults: Dictionary = {}


## All settings: name, default, type, hint, hint string and an English description
static func definitions() -> Array[Dictionary]:
	return [
		# --- Device Manager ---
		_def(DEVICE_MAPPING, GaisDeviceThemeMapping.DEFAULT_PATH, TYPE_STRING, PROPERTY_HINT_FILE, "*.tres,*.res",
			"GaisDeviceManager: GaisDeviceThemeMapping resource with icon themes and controller detection. Falls back to the bundled Kenney mapping if the path is invalid."),
		_def(JOYPAD_SWITCH_DEADZONE, 0.2, TYPE_FLOAT, PROPERTY_HINT_RANGE, "0,1,0.01",
			"GaisDeviceManager: how far a stick/trigger must move before the active device switches to the controller (ignores stick drift)."),
		_def(VR_ACTIVITY_THRESHOLD, 0.5, TYPE_FLOAT, PROPERTY_HINT_RANGE, "0,1,0.01",
			"GaisDeviceManager: how far a VR trigger/stick must move before the active device switches to VR."),
		_def(RELEASE_FLASH_MS, 200, TYPE_INT, PROPERTY_HINT_RANGE, "0,2000,10,suffix:ms",
			"GaisDeviceManager: how long the virtual keyboard lights up keys that Windows only reports on release (Print Screen)."),
		_def(DEBUG_DEVICE_DETECTION, false, TYPE_BOOL, PROPERTY_HINT_NONE, "",
			"GaisDeviceManager: print name, GUID, vendor/product ID and result of every controller detection."),
		_def(DEBUG_ICON_PATHS, false, TYPE_BOOL, PROPERTY_HINT_NONE, "",
			"GaisDeviceManager: print every get_icon_path() call."),
		_def(DEBUG_ICON_PATHS_BY_NAME, false, TYPE_BOOL, PROPERTY_HINT_NONE, "",
			"GaisDeviceManager: print every get_icon_path_by_name() call."),
		_def(VIBRATION_ENABLED, true, TYPE_BOOL, PROPERTY_HINT_NONE, "",
			"GaisDeviceManager: allow controller vibration and VR haptics (vibrate(), play_haptic(), vibrate_vr()). Turn off for an in-game 'vibration off' option."),
		_def(VIBRATION_STRENGTH, 1.0, TYPE_FLOAT, PROPERTY_HINT_RANGE, "0,1,0.01",
			"GaisDeviceManager: global vibration strength, every vibration is multiplied by it (e.g. a player's vibration slider)."),
		_def(VR_HAPTIC_ACTION, "haptic", TYPE_STRING, PROPERTY_HINT_NONE, "",
			"GaisDeviceManager: name of the haptic output action in your OpenXR action map (Godot's default map calls it 'haptic')."),

		# --- Combo Manager ---
		_def(COMBO_LIBRARY, GaisComboLibrary.DEFAULT_PATH, TYPE_STRING, PROPERTY_HINT_FILE, "*.tres,*.res",
			"GaisComboManager: GaisComboLibrary resource with all combos. Falls back to the bundled demo library if the path is invalid."),
		_def(COMBO_TIME_WINDOW, 2.0, TYPE_FLOAT, PROPERTY_HINT_RANGE, "0.05,10,0.05,or_greater,suffix:s",
			"GaisComboManager: time window in seconds for combos without their own time window."),
		_def(COMBO_MODE, GaisComboLibrary.ComboMode.STRICT_WITH_IGNORES, TYPE_INT, PROPERTY_HINT_ENUM, "Loose,Loose With Breakers,Strict,Strict With Ignores",
			"GaisComboManager: what a wrong input does for combos without their own mode. Loose ignores it, Loose With Breakers only breaks on breaker actions, Strict always breaks, Strict With Ignores breaks except on ignored actions."),
		_def(COMBO_TIMING_MODE, GaisComboLibrary.TimingMode.PER_STEP, TYPE_INT, PROPERTY_HINT_ENUM, "Per Step,Whole Combo",
			"GaisComboManager: Per Step = the time window restarts with every correct step. Whole Combo = the whole combo must be done within the time window."),
		_def(COMBO_GLOBAL_COOLDOWN, 0.5, TYPE_FLOAT, PROPERTY_HINT_RANGE, "0,10,0.05,or_greater,suffix:s",
			"GaisComboManager: after a combo fires, combos are blocked for this long (combos can override it). With Cancel Others On Trigger off, only the fired combo is blocked."),
		_def(COMBO_CANCEL_OTHERS, true, TYPE_BOOL, PROPERTY_HINT_NONE, "",
			"GaisComboManager: when a combo fires, all other running combos are reset. Off = they keep their progress, e.g. W,W,W fires and W,W,A can still finish with A."),
		_def(COMBO_CONSUME_FINAL_INPUT, true, TYPE_BOOL, PROPERTY_HINT_NONE, "",
			"GaisComboManager: the input event that completes a combo is marked as handled, so GUI and _unhandled_input() don't see it (only the combo action fires). Polling with Input.is_action_pressed() still sees the key. Off = the event goes on as usual."),
		_def(COMBO_INPUT_SOURCE, GaisComboLibrary.InputSource.ALL_INPUT, TYPE_INT, PROPERTY_HINT_ENUM, "All Input,Unhandled Only",
			"GaisComboManager: All Input counts every press, even if a focused menu button uses it too. Unhandled Only counts only input no menu has used."),
		_def(COMBO_AXIS_THRESHOLD, 0.5, TYPE_FLOAT, PROPERTY_HINT_RANGE, "0.1,1,0.05",
			"GaisComboManager: how far a stick/trigger must move to count as one combo step."),
		_def(COMBO_START_PAUSED, false, TYPE_BOOL, PROPERTY_HINT_NONE, "",
			"GaisComboManager: start paused (e.g. in the main menu). Call GaisComboManager.resume_combos() when gameplay starts."),
		_def(COMBO_FOLLOW_TREE_PAUSE, true, TYPE_BOOL, PROPERTY_HINT_NONE, "",
			"GaisComboManager: pause all combos automatically while get_tree().paused is true; remaining time is frozen."),
		_def(COMBO_IGNORED_ACTIONS, PackedStringArray(), TYPE_PACKED_STRING_ARRAY, PROPERTY_HINT_NONE, "",
			"GaisComboManager: actions that never break a combo in Strict With Ignores mode."),
		_def(COMBO_IGNORE_PREFIXES, PackedStringArray(["ui_"]), TYPE_PACKED_STRING_ARRAY, PROPERTY_HINT_NONE, "",
			"GaisComboManager: every action whose name starts with one of these is ignored too (Strict With Ignores)."),
		_def(COMBO_BREAKER_ACTIONS, PackedStringArray(), TYPE_PACKED_STRING_ARRAY, PROPERTY_HINT_NONE, "",
			"GaisComboManager: actions that break a running combo in Loose With Breakers mode."),
		_def(COMBO_LOAD_SAVED, true, TYPE_BOOL, PROPERTY_HINT_NONE, "",
			"GaisComboManager: load combos the player changed (combo_settings.json in the active profile) on start."),
		_def(COMBO_SAVE_CHANGES, true, TYPE_BOOL, PROPERTY_HINT_NONE, "",
			"GaisComboManager: save combos the player changes to combo_settings.json in the active profile."),
		_def(COMBO_HIGHLIGHT_DUPLICATES, true, TYPE_BOOL, PROPERTY_HINT_NONE, "",
			"GaisComboManager: mark combos in the combo menus (GaisComboEditPrompt) with Duplicate Color when another enabled combo has exactly the same sequence."),
		_def(COMBO_DUPLICATE_COLOR, Color(1.0, 0.25, 0.25), TYPE_COLOR, PROPERTY_HINT_NONE, "",
			"GaisComboManager: color of the duplicate marker in the combo menus."),
		_def(DEBUG_COMBOS, false, TYPE_BOOL, PROPERTY_HINT_NONE, "",
			"GaisComboManager: print a message for every combo that fires."),

		# --- Input Loader ---
		_def(INPUT_LOAD_SAVED, true, TYPE_BOOL, PROPERTY_HINT_NONE, "",
			"GaisInputLoader: load the player's key bindings (custom_input_settings.json in the active profile) on start and apply them to the InputMap."),
		_def(INPUT_SAVE_CHANGES, true, TYPE_BOOL, PROPERTY_HINT_NONE, "",
			"GaisInputLoader: save key bindings the player changes in the rebinding menus to custom_input_settings.json in the active profile."),
		_def(INPUT_HIGHLIGHT_DUPLICATES, true, TYPE_BOOL, PROPERTY_HINT_NONE, "",
			"GaisInputLoader: mark key/button slots in the rebinding menus with Duplicate Color when the same input is bound more than once."),
		_def(INPUT_DUPLICATE_COLOR, Color(1.0, 0.25, 0.25), TYPE_COLOR, PROPERTY_HINT_NONE, "",
			"GaisInputLoader: color of the duplicate marker in the rebinding menus."),
		_def(INPUT_CANCEL_HOLD_TIME, 0.5, TYPE_FLOAT, PROPERTY_HINT_RANGE, "0,3,0.05,suffix:s",
			"GaisInputLoader: while a slot waits for a new input, the cancel/delete inputs (ui_cancel, ui_delete) of the same device type must be HELD this long to cancel/delete. A short press binds them like any other input, so e.g. controller B stays bindable. 0 = cancel/delete instantly (those inputs can't be bound then)."),
		_def(INPUT_DELETE_SAVES_ON_DISABLE, false, TYPE_BOOL, PROPERTY_HINT_NONE, "",
			"GaisInputLoader: delete all save profiles (user://gais/) of this project on the developer's PC when the plugin is disabled in the editor. Off = the saves stay."),
		_def(DEBUG_INPUT_LOADER, false, TYPE_BOOL, PROPERTY_HINT_NONE, "",
			"GaisInputLoader: print loaded bindings, profile changes (switch, create, delete, rename) and export / import results."),

		# --- Local Players ---
		_def(PLAYERS_MAX, 4, TYPE_INT, PROPERTY_HINT_RANGE, "1,8,1,or_greater",
			"GaisLocalPlayers: maximum number of local players (split screen / couch co-op)."),
		_def(PLAYERS_JOIN_ACTION, "ui_accept", TYPE_STRING, PROPERTY_HINT_INPUT_NAME, "show_builtin,loose_mode",
			"GaisLocalPlayers: while joining is on (start_joining()), a controller or the keyboard that presses this action becomes a new player."),
		_def(PLAYERS_LEAVE_ACTION, "", TYPE_STRING, PROPERTY_HINT_INPUT_NAME, "show_builtin,loose_mode",
			"GaisLocalPlayers: a joined player who presses this action leaves. Empty = players only leave when the game calls leave()."),
		_def(PLAYERS_KEYBOARD_CAN_JOIN, true, TYPE_BOOL, PROPERTY_HINT_NONE, "",
			"GaisLocalPlayers: keyboard + mouse can join as one player (off = controllers only)."),
		_def(PLAYERS_JOIN_ON_START, false, TYPE_BOOL, PROPERTY_HINT_NONE, "",
			"GaisLocalPlayers: joining is on from the start. Off = the game calls start_joining() (e.g. in the lobby)."),
		_def(PLAYERS_PROFILE_PREFIX, "player_", TYPE_STRING, PROPERTY_HINT_NONE, "",
			"GaisLocalPlayers: a joining player gets the save profile <prefix><number> (e.g. player_2) for own key bindings and combos. Empty = no profile (players use the InputMap, nothing is saved; the game can call set_player_profile())."),
		_def(PLAYERS_CONTROLLER_LIGHT, true, TYPE_BOOL, PROPERTY_HINT_NONE, "",
			"GaisLocalPlayers: controllers with an LED light (e.g. PlayStation light bar) light up in the player's color (GaisLocalPlayer.color) when joining or reconnecting. Call refresh_controller_light(player) after changing the color."),
		_def(DEBUG_LOCAL_PLAYERS, false, TYPE_BOOL, PROPERTY_HINT_NONE, "",
			"GaisLocalPlayers: print joins, leaves, disconnects / reconnects, admin changes, joining on/off and binding changes per player."),

		# --- Input Buffer ---
		_def(BUFFER_ENABLED, true, TYPE_BOOL, PROPERTY_HINT_NONE, "",
			"GaisInputBuffer: remember action presses for a short time, so GaisInputBuffer.consume(action) still sees a press made slightly too early (e.g. jump before landing)."),
		_def(BUFFER_TIME, 0.15, TYPE_FLOAT, PROPERTY_HINT_RANGE, "0.01,1,0.01,or_greater,suffix:s",
			"GaisInputBuffer: how long a press stays buffered when is_buffered()/consume() are called without their own window."),
		_def(BUFFER_ACTIONS, PackedStringArray(), TYPE_PACKED_STRING_ARRAY, PROPERTY_HINT_NONE, "",
			"GaisInputBuffer: actions that are buffered. Empty = all actions of the InputMap."),
		_def(DEBUG_INPUT_BUFFER, false, TYPE_BOOL, PROPERTY_HINT_NONE, "",
			"GaisInputBuffer: print every buffered press and every consumed press."),

		# --- Gais Input ---
		_def(INPUT_CONTEXTS, {}, TYPE_DICTIONARY, PROPERTY_HINT_NONE, "",
			"GaisInput: input contexts. Key = context name (e.g. \"menu\"), value = array of action names (an entry ending in * matches a prefix, e.g. \"ui_*\"). A switched-off context makes its actions read as not pressed in GaisInput, combos and the input buffer. Actions in no context are always active."),
		_def(INPUT_CONTEXTS_START_DISABLED, PackedStringArray(), TYPE_PACKED_STRING_ARRAY, PROPERTY_HINT_NONE, "",
			"GaisInput: contexts that are switched off when the game starts."),
		_def(TRIGGER_LIBRARY, "", TYPE_STRING, PROPERTY_HINT_FILE, "*.tres,*.res",
			"GaisInput: GaisActionTriggerLibrary with hold / double tap / charge triggers. Empty = none (GaisInput.add_trigger() still works)."),
		_def(DEBUG_GAIS_INPUT, false, TYPE_BOOL, PROPERTY_HINT_NONE, "",
			"GaisInput: print context changes, accessibility changes, fired triggers and released charges."),

		# --- Localization ---
		_def(TRANSLATE_TEXTS, false, TYPE_BOOL, PROPERTY_HINT_NONE, "",
			"Localization: translate the GAIS texts (menus, tooltips, key names) with translations/gais_translations.csv into the language of TranslationServer.get_locale(). Off = the GAIS texts stay English."),
	]


static func _def(setting: String, default_value: Variant, type: int, hint: int, hint_string: String, description: String) -> Dictionary:
	return {"name": setting, "default": default_value, "type": type, "hint": hint, "hint_string": hint_string, "description": description}


## Editor only: register all settings. Missing ones get their default, own values stay.
## Returns true if something was added or migrated (then the caller should save).
static func register_all() -> bool:
	var changed: bool = _migrate_legacy_keys()
	for definition: Dictionary in definitions():
		var setting: String = definition.name
		if not ProjectSettings.has_setting(setting):
			ProjectSettings.set_setting(setting, definition.default)
			changed = true
		ProjectSettings.set_initial_value(setting, definition.default)
		ProjectSettings.set_as_basic(setting, true)
		ProjectSettings.add_property_info({
			"name": setting,
			"type": definition.type,
			"hint": definition.hint,
			"hint_string": definition.hint_string,
		})
	return changed


static func _migrate_legacy_keys() -> bool:
	var changed: bool = false
	for old_key: String in LEGACY_KEYS:
		if ProjectSettings.has_setting(old_key):
			var new_key: String = LEGACY_KEYS[old_key]
			if not ProjectSettings.has_setting(new_key) or ProjectSettings.get_setting(new_key) == get_default(new_key):
				ProjectSettings.set_setting(new_key, ProjectSettings.get_setting(old_key))
			ProjectSettings.set_setting(old_key, null)
			changed = true
	return changed


## English description of a setting (empty if unknown)
static func get_description(setting: String) -> String:
	for definition: Dictionary in definitions():
		if definition.name == setting:
			return definition.description
	return ""


## Read a value (default if the setting is missing)
static func get_value(setting: String) -> Variant:
	if ProjectSettings.has_setting(setting):
		return ProjectSettings.get_setting(setting)
	return get_default(setting)


static func get_default(setting: String) -> Variant:
	if _defaults.is_empty():
		for definition: Dictionary in definitions():
			_defaults[definition.name] = definition.default
	return _defaults.get(setting)


## Change a value at runtime (lasts until the game ends, not saved to project.godot)
static func set_value(setting: String, value: Variant) -> void:
	ProjectSettings.set_setting(setting, value)


static func get_bool(setting: String) -> bool:
	return bool(get_value(setting))


## Prints "[source] message" if the debug setting is on (e.g. DEBUG_LOCAL_PLAYERS)
static func debug_print(setting: String, source: String, message: String) -> void:
	if get_bool(setting):
		print("[%s] %s" % [source, message])


static func get_float(setting: String) -> float:
	return float(get_value(setting))


static func get_int(setting: String) -> int:
	return int(get_value(setting))


## As Array[StringName] (for action lists)
static func get_actions(setting: String) -> Array[StringName]:
	var result: Array[StringName] = []
	var value: Variant = get_value(setting)
	if value is PackedStringArray or value is Array:
		for entry: Variant in value:
			if str(entry) != "":
				result.append(StringName(str(entry)))
	return result
