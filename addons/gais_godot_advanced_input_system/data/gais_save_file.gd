@tool
class_name GaisSaveFile
extends RefCounted

## Safe save files for GAIS (key bindings, combos, profile selection).
##
## Save files in user:// can be edited or shared by players, so they are treated as untrusted.
## ConfigFile and .tres are NOT safe for this: their text format can create objects with a
## script, and that script runs while the file is loaded. GAIS therefore stores plain JSON
## (numbers, strings, arrays, dictionaries) and builds InputEvents itself.
## Old .cfg files are only read after a check (see read_legacy_cfg) and then converted.

## Written into every save file (key "version") for future format changes.
## 1 = ConfigFile (until 2026-12-09), 2 = JSON
const VERSION: int = 2
const VERSION_KEY: String = "version"

## Input event classes allowed in old .cfg files (nothing else is loaded from them)
const LEGACY_EVENT_CLASSES: Array[String] = [
	"InputEventKey", "InputEventMouseButton", "InputEventJoypadButton", "InputEventJoypadMotion",
]


## Reads a JSON save file. Returns {} if it is missing, broken or not a dictionary.
static func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		push_warning("GAIS: save file '%s' is not valid JSON and was ignored." % path)
		return {}
	return json.data if json.data is Dictionary else {}


## Writes data (plain values only) as JSON, with the version number
static func write(path: String, data: Dictionary) -> Error:
	var content: Dictionary = data.duplicate()
	content[VERSION_KEY] = VERSION
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(content, "\t"))
	file.close()
	return OK


## Loads an old ConfigFile save only if its text cannot create anything but the allowed
## InputEvent classes (no scripts, no resources). Returns null if missing or rejected.
static func read_legacy_cfg(path: String, allowed_classes: Array[String] = []) -> ConfigFile:
	if not FileAccess.file_exists(path):
		return null
	var text: String = FileAccess.get_file_as_string(path)
	if not is_safe_cfg_text(text, allowed_classes):
		push_warning("GAIS: old save file '%s' contains objects or resources and was NOT loaded." % path)
		return null
	var config := ConfigFile.new()
	return config if config.parse(text) == OK else null


## true if the ConfigFile text only creates objects of the allowed classes and loads no resources
static func is_safe_cfg_text(text: String, allowed_classes: Array[String] = []) -> bool:
	# ConfigFile writes "script": null for every object; only a real script is a danger
	text = RegEx.create_from_string("\"script\"\\s*:\\s*null").sub(text, "", true)
	for forbidden: String in ["Resource(", "SubResource(", "ExtResource(", "\"script\"", "Callable(", "Signal("]:
		if text.contains(forbidden):
			return false
	var regex := RegEx.create_from_string("Object\\s*\\(\\s*([A-Za-z0-9_]*)")
	for found: RegExMatch in regex.search_all(text):
		if not allowed_classes.has(found.get_string(1)):
			return false
	return true


## Converts an old .cfg save into JSON (convert = Callable(ConfigFile) -> Dictionary) and deletes
## the old file. A rejected file is renamed to .rejected so it is not checked again.
static func migrate_legacy_cfg(cfg_path: String, json_path: String, allowed_classes: Array[String], convert: Callable) -> void:
	if not FileAccess.file_exists(cfg_path) or FileAccess.file_exists(json_path):
		return
	var config: ConfigFile = read_legacy_cfg(cfg_path, allowed_classes)
	if config == null:
		DirAccess.rename_absolute(cfg_path, cfg_path + ".rejected")
		return
	if write(json_path, convert.call(config)) == OK:
		DirAccess.remove_absolute(cfg_path)


# ==============================================================================
# --- INPUT EVENTS AS PLAIN DATA ---
# ==============================================================================

## InputEvent -> Dictionary of plain values ({} for event types that cannot be bound)
static func event_to_data(event: InputEvent) -> Dictionary:
	var data: Dictionary = {}
	if event is InputEventKey:
		data = {"type": "key", "physical_keycode": event.physical_keycode, "keycode": event.keycode,
			"key_label": event.key_label, "location": event.location}
	elif event is InputEventMouseButton:
		data = {"type": "mouse_button", "button_index": event.button_index}
	elif event is InputEventJoypadButton:
		data = {"type": "joy_button", "button_index": event.button_index, "device": event.device}
	elif event is InputEventJoypadMotion:
		data = {"type": "joy_motion", "axis": event.axis, "axis_value": event.axis_value, "device": event.device}
	if event is InputEventWithModifiers and not data.is_empty():
		data["shift"] = event.shift_pressed
		data["ctrl"] = event.ctrl_pressed
		data["alt"] = event.alt_pressed
		data["meta"] = event.meta_pressed
	return data


## Dictionary from event_to_data -> new InputEvent (null if the data is unknown or broken)
static func data_to_event(data: Variant) -> InputEvent:
	if not data is Dictionary:
		return null
	var event: InputEvent = null
	match str(data.get("type", "")):
		"key":
			var key := InputEventKey.new()
			key.physical_keycode = int(data.get("physical_keycode", KEY_NONE)) as Key
			key.keycode = int(data.get("keycode", KEY_NONE)) as Key
			key.key_label = int(data.get("key_label", KEY_NONE)) as Key
			key.location = int(data.get("location", KEY_LOCATION_UNSPECIFIED)) as KeyLocation
			event = key
		"mouse_button":
			var mouse := InputEventMouseButton.new()
			mouse.button_index = int(data.get("button_index", MOUSE_BUTTON_NONE)) as MouseButton
			event = mouse
		"joy_button":
			var button := InputEventJoypadButton.new()
			button.button_index = int(data.get("button_index", JOY_BUTTON_INVALID)) as JoyButton
			button.device = int(data.get("device", -1))
			event = button
		"joy_motion":
			var motion := InputEventJoypadMotion.new()
			motion.axis = int(data.get("axis", JOY_AXIS_INVALID)) as JoyAxis
			motion.axis_value = clampf(float(data.get("axis_value", 0.0)), -1.0, 1.0)
			motion.device = int(data.get("device", -1))
			event = motion
	if event is InputEventWithModifiers:
		event.shift_pressed = bool(data.get("shift", false))
		event.ctrl_pressed = bool(data.get("ctrl", false))
		event.alt_pressed = bool(data.get("alt", false))
		event.meta_pressed = bool(data.get("meta", false))
	return event
