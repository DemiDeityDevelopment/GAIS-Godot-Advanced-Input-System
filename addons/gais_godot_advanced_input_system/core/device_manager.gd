extends Node

# ==============================================================================
# --- THEME DATABASE ---
# ==============================================================================
## Loaded from Project -> Project Settings -> Gais -> Device Manager -> Device Mapping.
## If it is missing or the path is invalid, the bundled Kenney mapping is used.
var theme_db: GaisDeviceThemeMapping = _load_mapping()

const DeviceType = GaisDeviceThemeMapping.DeviceType


static func _load_mapping() -> GaisDeviceThemeMapping:
	var path: String = str(GaisSettings.get_value(GaisSettings.DEVICE_MAPPING))
	var mapping: GaisDeviceThemeMapping = null
	if path != "" and ResourceLoader.exists(path):
		mapping = load(path) as GaisDeviceThemeMapping
	if mapping == null:
		if path != GaisDeviceThemeMapping.DEFAULT_PATH:
			push_warning("GAIS: Device mapping '%s' not found or not a GaisDeviceThemeMapping resource. Using the default mapping." % path)
		mapping = load(GaisDeviceThemeMapping.DEFAULT_PATH) as GaisDeviceThemeMapping
	return mapping

signal device_changed(new_device: DeviceType)

# --- SETTINGS ---
# Located under Project -> Project Settings -> Gais -> Device Manager (see GaisSettings).
# The variables here only forward to them (changes at runtime last until the game ends).
var debug_device_detection: bool:
	get:
		return GaisSettings.get_bool(GaisSettings.DEBUG_DEVICE_DETECTION)
	set(value):
		GaisSettings.set_value(GaisSettings.DEBUG_DEVICE_DETECTION, value)
var debug_icon_paths: bool:
	get:
		return GaisSettings.get_bool(GaisSettings.DEBUG_ICON_PATHS)
	set(value):
		GaisSettings.set_value(GaisSettings.DEBUG_ICON_PATHS, value)
var debug_icon_paths_by_name: bool:
	get:
		return GaisSettings.get_bool(GaisSettings.DEBUG_ICON_PATHS_BY_NAME)
	set(value):
		GaisSettings.set_value(GaisSettings.DEBUG_ICON_PATHS_BY_NAME, value)

# --- KEY DISPLAY (for the virtual keyboard) ---
## Pause and Num Lock share the same scancode on Windows -> only distinguishable by keycode.
const SCANCODE_AMBIGUOUS_KEYS: Array[int] = [KEY_PAUSE, KEY_NUMLOCK]
## Keys that Windows only reports on release (pressing opens the screenshot tool).
const RELEASE_ONLY_KEYS: Array[int] = [KEY_PRINT]
## Modifier keys that exist on the left and right.
const SIDED_KEYS: Array[int] = [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META]

var _held_sided_keys: Dictionary = {}      # Vector2i(key, location) -> true
var _release_flash_until: Dictionary = {}  # key -> Time.get_ticks_msec()

var current_active_device: 	DeviceType 	= DeviceType.KEYBOARD_MOUSE
var is_using_keyboard: 		bool 		= true
var current_device_id: 		int 		= -2 

# --- VR ---
## current_device_id while a VR controller is active
const VR_DEVICE_ID: int = -3
## OpenXR interaction profile of the last used VR controller (e.g. "/interaction_profiles/oculus/touch_controller")
var current_vr_profile: String = ""

# ==============================================================================
# --- INITIALIZATION ---
# ==============================================================================

func _ready() -> void:
	# Listen for controllers being plugged in or out (or hardware switches)
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	_connect_xr()
	_detect_start_device()
	# Listen to the root window BEFORE the scene tree gets the event: a game node that
	# marks it as handled in _input() can't keep the old device active
	GaisFrames.listen_to_window_input(self, handle_event)


## Decides which device is active at game start:
## If a controller is already connected, its family is detected.
## Otherwise the default_device from the GaisDeviceThemeMapping resource applies.
func _detect_start_device() -> void:
	var pads: Array[int] = Input.get_connected_joypads()
	
	if not pads.is_empty():
		is_using_keyboard = false
		current_device_id = pads[0]
		_update_ui_icons(get_controller_family(pads[0]))
		return
	
	var start_device: DeviceType = DeviceType.KEYBOARD_MOUSE
	if theme_db != null:
		start_device = theme_db.default_device
	
	is_using_keyboard = (start_device == DeviceType.KEYBOARD_MOUSE)
	current_device_id = VR_DEVICE_ID if GaisDeviceThemeMapping.is_vr_device(start_device) else -2
	_update_ui_icons(start_device)


## True while a controller is active (NONE and VR do NOT count as a controller).
func is_joypad_active() -> bool:
	return current_active_device != DeviceType.KEYBOARD_MOUSE and current_active_device != DeviceType.NONE \
		and not GaisDeviceThemeMapping.is_vr_device(current_active_device)


## True while a VR controller is active.
func is_vr_active() -> bool:
	return GaisDeviceThemeMapping.is_vr_device(current_active_device)


func _on_joy_connection_changed(device: int, connected: bool) -> void:
	if debug_device_detection:
		print("[GaisDeviceManager] Controller connection changed! Device ", device, " | Connected: ", connected)
	
	# First remember whether the affected device was the active controller
	# (must happen BEFORE the ID is reset, otherwise the comparison is never true)
	var was_active: bool = (device == current_device_id) and not is_using_keyboard
	
	# Reset the ID so the next input forces an immediate re-evaluation
	current_device_id = -2
	
	# If the active controller is disconnected, switch to keyboard right away
	if not connected and was_active:
		is_using_keyboard = true
		_update_ui_icons(DeviceType.KEYBOARD_MOUSE)

# ==============================================================================
# --- INPUT DETECTION & SIGNALING ---
# ==============================================================================

func _input(event: InputEvent) -> void:
	handle_event(event)


## Detects the device switch. Called for every input event (root window, see _ready).
func handle_event(event: InputEvent) -> void:
	if event is InputEventKey:
		_track_key_for_display(event)
		
	if event is InputEventKey or event is InputEventMouseButton:
		if not is_using_keyboard or current_active_device == DeviceType.NONE:
			is_using_keyboard = true
			current_device_id = -2
			_update_ui_icons(DeviceType.KEYBOARD_MOUSE)
			
	elif event is InputEventJoypadButton or event is InputEventJoypadMotion:
		if event is InputEventJoypadMotion and abs(event.axis_value) < GaisSettings.get_float(GaisSettings.JOYPAD_SWITCH_DEADZONE):
			return
			
		if is_using_keyboard or current_device_id != event.device:
			is_using_keyboard = false
			current_device_id = event.device
			var detected_type: DeviceType = get_controller_family(event.device)
			_update_ui_icons(detected_type)


func _update_ui_icons(detected_type: DeviceType) -> void:
	if current_active_device != detected_type:
		if debug_device_detection:
			var old_name = DeviceType.keys()[DeviceType.values().find(current_active_device)]
			var new_name = DeviceType.keys()[DeviceType.values().find(detected_type)]
			print(">>> [GaisDeviceManager] SWITCH: ", old_name, " -> ", new_name, " <<<")
			
		current_active_device = detected_type
		device_changed.emit(current_active_device)


func get_controller_family(device_id: int) -> DeviceType:
	var joy_info: Dictionary = Input.get_joy_info(device_id)
	var raw_joy_name: String = Input.get_joy_name(device_id)
	var joy_name: String = raw_joy_name.to_lower()
	
	if debug_device_detection:
		print("\n--- 🎮 Controller detection started ---")
		print("Device ID: ", device_id)
		print("Raw Name:  '", raw_joy_name, "'")
		print("GUID:      ", Input.get_joy_guid(device_id))
		print("Info:      ", joy_info)
	
	# Fallback from the resource
	var current_fallback: DeviceType = DeviceType.GENERIC
	if theme_db != null:
		current_fallback = theme_db.controller_fallback_device
		
	var best_match_type: DeviceType = current_fallback
	var longest_match: int = 0
	
	# 1. Vendor and product ID (unique, also behind Steam Input)
	var product_key: String = get_product_key(device_id)
	if debug_device_detection and product_key != "":
		print("Product:   ", product_key)
	if theme_db != null and product_key != "":
		for type: DeviceType in theme_db.product_ids:
			if product_key in theme_db.product_ids[type]:
				if debug_device_detection:
					print("-> Result (product ID): ", DeviceType.keys()[DeviceType.values().find(type)])
					print("-----------------------------------------\n")
				return type
	
	# 2. Detection strings in the name
	if theme_db != null and "detection_strings" in theme_db:
		for type: DeviceType in theme_db.detection_strings:
			# VR strings are for OpenXR profiles, not for joypad names
			if GaisDeviceThemeMapping.is_vr_device(type):
				continue
			var identifiers: Array = theme_db.detection_strings[type]
			for id: String in identifiers:
				if id != "" and id in joy_name and id.length() > longest_match:
					longest_match = id.length()
					best_match_type = type
					
	# Fallback for the Steam Input API (checks against the fallback from the resource)
	if best_match_type == current_fallback and joy_info.has("steam_input_index"):
		if debug_device_detection: print("-> Steam Input API detected (fallback)")
		best_match_type = DeviceType.STEAM_CONTROLLER
		
	if debug_device_detection:
		var detected_name: String = DeviceType.keys()[DeviceType.values().find(best_match_type)]
		print("-> Result: ", detected_name)
		if best_match_type == current_fallback:
			print("-> WARNING: The name '", raw_joy_name, "' contains no known detection string.")
			print("-> FIX:     Add e.g. '", joy_name.substr(0, 8), "' to your GaisDeviceThemeMapping resource.")
		print("-----------------------------------------\n")
		
	return best_match_type

## "vendor:product" in hex (e.g. "28de:1302"), or "" if the system reports no IDs
func get_product_key(device_id: int) -> String:
	var joy_info: Dictionary = Input.get_joy_info(device_id)
	if not joy_info.has("vendor_id") or not joy_info.has("product_id"):
		return ""
	return "%04x:%04x" % [int(joy_info["vendor_id"]), int(joy_info["product_id"])]

# ==============================================================================
# --- VR DETECTION ---
# ==============================================================================
# VR controllers send no InputEvents. Instead, the XRServer trackers "left_hand" / "right_hand"
# report action names and the OpenXR interaction profile of the controller.
# Without XR (normal desktop game) nothing happens here.

func _connect_xr() -> void:
	XRServer.tracker_added.connect(_on_xr_tracker_added)
	for tracker_name: StringName in [&"left_hand", &"right_hand"]:
		_connect_xr_tracker(tracker_name)


func _on_xr_tracker_added(tracker_name: StringName, type: int) -> void:
	if type == XRServer.TRACKER_CONTROLLER:
		_connect_xr_tracker(tracker_name)


func _connect_xr_tracker(tracker_name: StringName) -> void:
	var tracker := XRServer.get_tracker(tracker_name) as XRPositionalTracker
	if tracker == null or tracker.type != XRServer.TRACKER_CONTROLLER or tracker.has_meta(&"gais_connected"):
		return
	tracker.set_meta(&"gais_connected", true)
	tracker.profile_changed.connect(_on_xr_profile_signal.bind(tracker))
	tracker.button_pressed.connect(_on_xr_button_signal.bind(tracker))
	tracker.input_float_changed.connect(_on_xr_float_signal.bind(tracker))
	tracker.input_vector2_changed.connect(_on_xr_vector_signal.bind(tracker))
	if tracker.profile != "":
		_on_xr_profile_changed(tracker)


func _on_xr_profile_signal(_role: String, tracker: XRPositionalTracker) -> void:
	_on_xr_profile_changed(tracker)


func _on_xr_button_signal(_action: String, tracker: XRPositionalTracker) -> void:
	_on_xr_activity(tracker)


func _on_xr_float_signal(_action: String, value: float, tracker: XRPositionalTracker) -> void:
	if value > _vr_threshold():
		_on_xr_activity(tracker)


func _on_xr_vector_signal(_action: String, value: Vector2, tracker: XRPositionalTracker) -> void:
	if value.length() > _vr_threshold():
		_on_xr_activity(tracker)


func _vr_threshold() -> float:
	return GaisSettings.get_float(GaisSettings.VR_ACTIVITY_THRESHOLD)


## A controller was detected / changed (e.g. Quest controller -> hand tracking -> controller)
func _on_xr_profile_changed(tracker: XRPositionalTracker) -> void:
	if debug_device_detection:
		print("[GaisDeviceManager] VR profile of ", tracker.name, ": '", tracker.profile, "'")
	if tracker.profile == "":
		return
	current_vr_profile = tracker.profile
	is_using_keyboard = false
	current_device_id = VR_DEVICE_ID
	_update_ui_icons(get_vr_family(current_vr_profile))


## A VR controller was used -> switch to VR (e.g. after keyboard or gamepad)
func _on_xr_activity(tracker: XRPositionalTracker) -> void:
	if is_vr_active() and tracker.profile == current_vr_profile:
		return
	if tracker.profile != "":
		current_vr_profile = tracker.profile
	is_using_keyboard = false
	current_device_id = VR_DEVICE_ID
	_update_ui_icons(get_vr_family(current_vr_profile))


## VR device type for an OpenXR profile (the longest matching detection string wins)
func get_vr_family(profile: String) -> DeviceType:
	var result: DeviceType = DeviceType.META_QUEST
	if theme_db != null:
		result = theme_db.vr_fallback_device
	var lower: String = profile.to_lower()
	var longest_match: int = 0
	if theme_db != null:
		for type: DeviceType in theme_db.detection_strings:
			if not GaisDeviceThemeMapping.is_vr_device(type):
				continue
			for id: String in theme_db.detection_strings[type]:
				if id != "" and id in lower and id.length() > longest_match:
					longest_match = id.length()
					result = type
	if debug_device_detection:
		print("[GaisDeviceManager] VR profile '", profile, "' -> ", DeviceType.keys()[DeviceType.values().find(result)])
	return result


# ==============================================================================
# --- VR ICONS (action names instead of InputEvents) ---
# ==============================================================================

## Icon for an OpenXR action, e.g. get_vr_icon_path(GaisVRIconTheme.Hand.LEFT, "trigger_click", 0).
## Without target_device: the active VR device, or (while keyboard/gamepad is active) the last detected one.
func get_vr_icon_path(hand: GaisVRIconTheme.Hand, action: String, request_style: int, fallback: bool = true, target_device: DeviceType = DeviceType.NONE) -> String:
	var theme: GaisVRIconTheme = _get_vr_theme(target_device)
	return theme.get_input_path(hand, action, request_style, fallback) if theme != null else ""


func get_vr_icon_path_by_name(hand: GaisVRIconTheme.Hand, action: String, style_name: String, fallback: bool = true, target_device: DeviceType = DeviceType.NONE) -> String:
	var theme: GaisVRIconTheme = _get_vr_theme(target_device)
	return theme.get_input_path_by_name(hand, action, style_name, fallback) if theme != null else ""


## Icon for a stick / trackpad with direction (the stronger axis wins)
func get_vr_vector_icon_path(hand: GaisVRIconTheme.Hand, action: String, value: Vector2, request_style: int, fallback: bool = true, target_device: DeviceType = DeviceType.NONE) -> String:
	var theme: GaisVRIconTheme = _get_vr_theme(target_device)
	return theme.get_vector_path(hand, action, value, request_style, fallback) if theme != null else ""


func get_vr_readable_name(hand: GaisVRIconTheme.Hand, action: String, with_hand: bool = false, target_device: DeviceType = DeviceType.NONE) -> String:
	var theme: GaisVRIconTheme = _get_vr_theme(target_device)
	return theme.get_input_readable_name(hand, action, with_hand) if theme != null else action


func _get_vr_theme(target_device: DeviceType) -> GaisVRIconTheme:
	var dev: DeviceType = target_device
	if not GaisDeviceThemeMapping.is_vr_device(dev):
		dev = current_active_device if is_vr_active() else get_vr_family(current_vr_profile)
	if theme_db != null and theme_db.themes.has(dev):
		return theme_db.themes[dev] as GaisVRIconTheme
	return null


# ==============================================================================
# --- CENTRAL PATH AND NAME LOOKUP (FOR UI & ICONS) ---
# ==============================================================================

func get_icon_path(event: InputEvent, request_style: int, fallback: bool = true, target_device: DeviceType = DeviceType.NONE) -> String:
	var dev: DeviceType = target_device if target_device != DeviceType.NONE else current_active_device
	var result_path: String = ""
	
	if theme_db != null and theme_db.themes.has(dev):
		var theme: GaisInputIconTheme = theme_db.themes[dev]
		if theme != null:
			if event is InputEventKey and theme is GaisKeyboardIconTheme:
				var key_to_check: int = GaisKeyboardIconTheme.get_display_keycode(event)
				result_path = theme.get_key_path(key_to_check, request_style, fallback)
			elif event is InputEventMouseButton and theme is GaisKeyboardIconTheme:
				result_path = theme.get_mouse_button_path(event.button_index, request_style, fallback)
			elif event is InputEventJoypadButton and theme is GaisControllerIconTheme:
				result_path = theme.get_button_path(event.button_index, request_style, fallback)
			elif event is InputEventJoypadMotion and theme is GaisControllerIconTheme:
				result_path = theme.get_axis_path(event.axis, event.axis_value, request_style, fallback)
				
	if debug_icon_paths:
		var ev_name = event.as_text() if event != null else "Null Event"
		print("[GaisDeviceManager] get_icon_path() -> TargetDev: ", dev, " | Event: '", ev_name, "' | Return: '", result_path, "'")
		
	return result_path


func get_icon_path_by_name(event: InputEvent, style_name: String, fallback: bool = true, target_device: DeviceType = DeviceType.NONE) -> String:
	var dev: DeviceType = target_device if target_device != DeviceType.NONE else current_active_device
	var result_path: String = ""
	
	if theme_db != null and theme_db.themes.has(dev):
		var theme: GaisInputIconTheme = theme_db.themes[dev]
		if theme != null:
			if event is InputEventKey and theme is GaisKeyboardIconTheme:
				var key_to_check: int = GaisKeyboardIconTheme.get_display_keycode(event)
				result_path = theme.get_key_path_by_name(key_to_check, style_name, fallback)
			elif event is InputEventMouseButton and theme is GaisKeyboardIconTheme:
				result_path = theme.get_mouse_button_path_by_name(event.button_index, style_name, fallback)
			elif event is InputEventJoypadButton and theme is GaisControllerIconTheme:
				result_path = theme.get_button_path_by_name(event.button_index, style_name, fallback)
			elif event is InputEventJoypadMotion and theme is GaisControllerIconTheme:
				result_path = theme.get_axis_path_by_name(event.axis, event.axis_value, style_name, fallback)
				
	if debug_icon_paths_by_name:
		var ev_name = event.as_text() if event != null else "Null Event"
		print("[GaisDeviceManager] get_icon_path_by_name() -> TargetDev: ", dev, " | Style: '", style_name, "' | Return: '", result_path, "'")
		
	return result_path


## Readable name straight from the theme resource data
func get_readable_name(event: InputEvent, target_device: DeviceType = DeviceType.NONE) -> String:
	var dev: DeviceType = target_device if target_device != DeviceType.NONE else current_active_device
	var result_name: String = ""
	
	# 1. Ask the resource first (for special names like Xbox "A" or "Space")
	if theme_db != null and theme_db.themes.has(dev):
		var theme: GaisInputIconTheme = theme_db.themes[dev]
		if theme != null:
			result_name = theme.get_readable_name(event)
			
	# 2. If the resource knows nothing (empty string), fall back
	if result_name == "" and event != null:
		if event is InputEventKey:
			# Physical key -> real character in the current layout (same logic as for the icons)
			var display_key: int = GaisKeyboardIconTheme.get_display_keycode(event)
			
			# Get the real string (e.g. "Ü", "Z" or "Shift")
			result_name = OS.get_keycode_string(display_key)
			
		else:
			# Fallback for controller/mouse
			result_name = event.as_text().get_slice(" (", 0)
			
	return result_name


# ==============================================================================
# --- VIBRATION / HAPTICS ---
# ==============================================================================
# Settings: Gais -> Device Manager -> Vibration Enabled / Vibration Strength / VR Haptic Action.

## Per controller (joypad id, or VR_HAPTIC_KEYS for VR hands): increased by every new pattern /
## stop, so a running pattern notices it was replaced. Separate per controller, so a pattern of
## one local player never stops another player's pattern.
var _haptic_runs: Dictionary[int, int] = {}
const VR_HAPTIC_KEYS: Dictionary = {GaisVRIconTheme.Hand.LEFT: -10, GaisVRIconTheme.Hand.RIGHT: -11}


## Vibrates a controller. weak/strong = motors 0..1, duration in seconds.
## device -1 = the active controller (nothing happens while keyboard/mouse or VR is active).
func vibrate(weak: float, strong: float, duration: float, device: int = -1) -> void:
	var target: int = _vibration_device(device)
	if target < 0 or not GaisSettings.get_bool(GaisSettings.VIBRATION_ENABLED):
		return
	var strength: float = clampf(GaisSettings.get_float(GaisSettings.VIBRATION_STRENGTH), 0.0, 1.0)
	Input.start_joy_vibration(target, clampf(weak * strength, 0.0, 1.0), clampf(strong * strength, 0.0, 1.0), maxf(duration, 0.01))


## Sets the LED light of a controller (e.g. PlayStation light bar), if it has one.
## device -1 = the active controller. Returns false without a light.
func set_controller_light(color: Color, device: int = -1) -> bool:
	var target: int = _vibration_device(device)
	if target < 0 or not Input.has_joy_light(target):
		return false
	Input.set_joy_light(target, color)
	return true


## Stops controller vibration and running patterns (device -1 = active controller)
func stop_vibration(device: int = -1) -> void:
	var target: int = _vibration_device(device)
	if target >= 0:
		_next_haptic_run(target)
		Input.stop_joy_vibration(target)


## Plays a GaisHapticPattern on a controller. A new pattern replaces a running one.
func play_haptic(pattern: GaisHapticPattern, device: int = -1) -> void:
	var target: int = _vibration_device(device)
	if pattern == null or target < 0:
		return
	var run: int = _next_haptic_run(target)
	for i: int in maxi(pattern.repeat, 1):
		for step: GaisHapticStep in pattern.steps:
			if step == null:
				continue
			if run != _haptic_runs.get(target, 0):
				return
			vibrate(step.weak_magnitude, step.strong_magnitude, step.duration, target)
			await get_tree().create_timer(step.duration + step.pause_after, true, false, true).timeout


## Haptic pulse on a VR controller (OpenXR). amplitude 0..1, frequency 0 = runtime default.
func vibrate_vr(hand: GaisVRIconTheme.Hand, amplitude: float, duration: float, frequency: float = 0.0) -> void:
	if not GaisSettings.get_bool(GaisSettings.VIBRATION_ENABLED):
		return
	var xr: XRInterface = XRServer.primary_interface
	if xr == null or not xr.is_initialized():
		return
	var strength: float = clampf(GaisSettings.get_float(GaisSettings.VIBRATION_STRENGTH), 0.0, 1.0)
	var tracker: StringName = &"left_hand" if hand == GaisVRIconTheme.Hand.LEFT else &"right_hand"
	xr.trigger_haptic_pulse(str(GaisSettings.get_value(GaisSettings.VR_HAPTIC_ACTION)), tracker, frequency,
		clampf(amplitude * strength, 0.0, 1.0), maxf(duration, 0.01), 0.0)


## Plays a GaisHapticPattern on a VR controller (amplitude = stronger motor of each step)
func play_haptic_vr(hand: GaisVRIconTheme.Hand, pattern: GaisHapticPattern) -> void:
	if pattern == null:
		return
	var key: int = VR_HAPTIC_KEYS.get(hand, -10)
	var run: int = _next_haptic_run(key)
	for i: int in maxi(pattern.repeat, 1):
		for step: GaisHapticStep in pattern.steps:
			if step == null:
				continue
			if run != _haptic_runs.get(key, 0):
				return
			vibrate_vr(hand, maxf(step.weak_magnitude, step.strong_magnitude), step.duration)
			await get_tree().create_timer(step.duration + step.pause_after, true, false, true).timeout


## Starts a new pattern run on a controller (a running pattern there stops at its next step)
func _next_haptic_run(key: int) -> int:
	_haptic_runs[key] = _haptic_runs.get(key, 0) + 1
	return _haptic_runs[key]


## Explicit device, otherwise the active controller (-1 if none is active)
func _vibration_device(device: int) -> int:
	if device >= 0:
		return device
	if is_joypad_active() and current_device_id >= 0:
		return current_device_id
	return -1


# ==============================================================================
# --- KEY DISPLAY (VIRTUAL KEYBOARD) ---
# ==============================================================================

func _notification(what: int) -> void:
	# After losing focus no release events arrive -> forget remembered sides
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_held_sided_keys.clear()


func _track_key_for_display(event: InputEventKey) -> void:
	var key: int = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
	
	# Remember left/right modifier keys separately (Godot cannot tell them apart when polling)
	if key in SIDED_KEYS and event.location != KEY_LOCATION_UNSPECIFIED:
		var id := Vector2i(key, event.location)
		if event.pressed:
			_held_sided_keys[id] = true
		else:
			_held_sided_keys.erase(id)
	
	# Print Screen: Windows only reports the release -> light up briefly on release
	if not event.pressed:
		for release_key: int in RELEASE_ONLY_KEYS:
			if key == release_key or event.keycode == release_key:
				_release_flash_until[release_key] = Time.get_ticks_msec() + GaisSettings.get_int(GaisSettings.RELEASE_FLASH_MS)


## Is this key currently pressed for display purposes?
## Handles Pause/Num Lock, Print Screen, left/right and AltGr.
func is_key_display_pressed(ev: InputEventKey) -> bool:
	if ev == null:
		return false
	var key: int = ev.physical_keycode if ev.physical_keycode != KEY_NONE else ev.keycode
	if key == KEY_NONE:
		return false
	
	if key in SCANCODE_AMBIGUOUS_KEYS:
		return Input.is_key_pressed(key)
	
	if key in RELEASE_ONLY_KEYS:
		if Time.get_ticks_msec() < int(_release_flash_until.get(key, 0)):
			return true
		return Input.is_physical_key_pressed(key) or Input.is_key_pressed(key)
	
	if key in SIDED_KEYS and ev.location != KEY_LOCATION_UNSPECIFIED:
		if not Input.is_physical_key_pressed(key):
			_held_sided_keys.erase(Vector2i(key, KEY_LOCATION_LEFT))
			_held_sided_keys.erase(Vector2i(key, KEY_LOCATION_RIGHT))
			return false
		if not _held_sided_keys.has(Vector2i(key, ev.location)):
			return false
		# AltGr: Windows also sends a left Ctrl -> do not show it
		if key == KEY_CTRL and ev.location == KEY_LOCATION_LEFT and _held_sided_keys.has(Vector2i(KEY_ALT, KEY_LOCATION_RIGHT)):
			return false
		return true
	
	if ev.physical_keycode != KEY_NONE:
		return Input.is_physical_key_pressed(ev.physical_keycode)
	return Input.is_key_pressed(ev.keycode)
