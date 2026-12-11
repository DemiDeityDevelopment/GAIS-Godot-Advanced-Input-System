@tool
class_name GaisAccessibility
extends RefCounted
## Accessibility options of one save profile, stored as JSON next to the key bindings
## (user://gais/profiles/<profile>/accessibility.json, see GaisProfiles).
##
## - Toggle mode: the action stays pressed after one press and is released by the next press
##   (instead of holding the key). Evaluated by GaisInput.is_action_pressed().
## - Inverted axes: an action pair (negative, positive) swaps its direction in GaisInput.get_axis()
##   and GaisInput.get_vector() (e.g. camera up/down).
## - Stick deadzone: overrides the InputMap deadzone in GaisInput.get_axis()/get_vector().
## - Sensitivity: named multipliers the game reads with GaisInput.get_sensitivity() (e.g. "camera").
##
## Use the functions of GaisInput: they pick the right profile (active profile or a local player's).

const FILE_NAME: String = "accessibility.json"
## Deadzone value meaning "use the deadzone of the InputMap action"
const USE_ACTION_DEADZONE: float = -1.0

const KEY_TOGGLE: String = "toggle_actions"
const KEY_INVERTED: String = "inverted_axes"
const KEY_DEADZONE: String = "stick_deadzone"
const KEY_SENSITIVITY: String = "sensitivity"

## Loaded files by path (one instance per profile, so every reader sees changes at once)
static var _cache: Dictionary[String, GaisAccessibility] = {}

var _toggle_actions: Array[StringName] = []
## "negative|positive" -> true
var _inverted: Dictionary[String, bool] = {}
var _deadzone: float = USE_ACTION_DEADZONE
var _sensitivity: Dictionary[String, float] = {}
var _path: String = ""


static func get_save_path(profile: String = "") -> String:
	return GaisProfiles.get_file_path(FILE_NAME, profile)


## Options of a profile (default: active profile). Cached, call clear_cache() after the
## file was changed from outside (import).
static func get_instance(profile: String = "") -> GaisAccessibility:
	var path: String = get_save_path(profile)
	if _cache.has(path):
		return _cache[path]
	var instance := GaisAccessibility.new()
	instance._path = path
	instance.load_data(GaisSaveFile.read(path))
	_cache[path] = instance
	return instance


static func clear_cache() -> void:
	_cache.clear()


## Reads the plain JSON data (unknown or broken values are ignored)
func load_data(data: Dictionary) -> void:
	_toggle_actions.clear()
	_inverted.clear()
	_sensitivity.clear()
	_deadzone = USE_ACTION_DEADZONE
	var toggles: Variant = data.get(KEY_TOGGLE, [])
	if toggles is Array:
		for action: Variant in toggles:
			if str(action) != "":
				_toggle_actions.append(StringName(str(action)))
	var inverted: Variant = data.get(KEY_INVERTED, [])
	if inverted is Array:
		for pair: Variant in inverted:
			if str(pair).contains("|"):
				_inverted[str(pair)] = true
	var deadzone: Variant = data.get(KEY_DEADZONE, USE_ACTION_DEADZONE)
	if deadzone is float or deadzone is int:
		_deadzone = clampf(float(deadzone), -1.0, 0.95) if float(deadzone) >= 0.0 else USE_ACTION_DEADZONE
	var sensitivity: Variant = data.get(KEY_SENSITIVITY, {})
	if sensitivity is Dictionary:
		for key: Variant in sensitivity:
			var value: Variant = sensitivity[key]
			if value is float or value is int:
				_sensitivity[str(key)] = float(value)


## Plain data for the save file and for export
func to_data() -> Dictionary:
	var toggles: Array = []
	for action: StringName in _toggle_actions:
		toggles.append(String(action))
	return {
		KEY_TOGGLE: toggles,
		KEY_INVERTED: _inverted.keys(),
		KEY_DEADZONE: _deadzone,
		KEY_SENSITIVITY: _sensitivity.duplicate(),
	}


# --- Toggle mode ---

func is_toggle_action(action: StringName) -> bool:
	return _toggle_actions.has(action)


func get_toggle_actions() -> Array[StringName]:
	return _toggle_actions.duplicate()


func set_toggle_action(action: StringName, enabled: bool) -> void:
	if enabled == _toggle_actions.has(action):
		return
	if enabled:
		_toggle_actions.append(action)
	else:
		_toggle_actions.erase(action)
	_save()


# --- Inverted axes ---

static func axis_key(negative_action: StringName, positive_action: StringName) -> String:
	return "%s|%s" % [negative_action, positive_action]


func is_axis_inverted(negative_action: StringName, positive_action: StringName) -> bool:
	return _inverted.has(axis_key(negative_action, positive_action)) \
		or _inverted.has(axis_key(positive_action, negative_action))


func set_axis_inverted(negative_action: StringName, positive_action: StringName, inverted: bool) -> void:
	var changed: bool = _inverted.erase(axis_key(positive_action, negative_action))
	if inverted:
		changed = changed or not _inverted.has(axis_key(negative_action, positive_action))
		_inverted[axis_key(negative_action, positive_action)] = true
	else:
		changed = _inverted.erase(axis_key(negative_action, positive_action)) or changed
	if changed:
		_save()


# --- Stick deadzone ---

## USE_ACTION_DEADZONE (-1) = the deadzone of the InputMap action
func get_stick_deadzone() -> float:
	return _deadzone


func set_stick_deadzone(deadzone: float) -> void:
	var value: float = USE_ACTION_DEADZONE if deadzone < 0.0 else clampf(deadzone, 0.0, 0.95)
	if is_equal_approx(value, _deadzone):
		return
	_deadzone = value
	_save()


# --- Sensitivity ---

func get_sensitivity(setting_name: String, default_value: float = 1.0) -> float:
	return _sensitivity.get(setting_name, default_value)


func set_sensitivity(setting_name: String, value: float) -> void:
	if _sensitivity.has(setting_name) and is_equal_approx(_sensitivity[setting_name], value):
		return
	_sensitivity[setting_name] = value
	_save()


## Back to the defaults (no toggles, nothing inverted, InputMap deadzone, no sensitivity)
func reset() -> void:
	load_data({})
	if FileAccess.file_exists(_path):
		DirAccess.remove_absolute(_path)


func _save() -> void:
	if _path != "":
		GaisSaveFile.write(_path, to_data())
