extends GaisTestCase

## GaisComboSettings and GaisPlayerInputSaveData: file I/O and the load/save switches.
## Runs in its own temporary profile, so the player's save files are never touched.

const TEST_PROFILE: String = "__gais_test_save"
const SWITCHES: Array[String] = [
	GaisSettings.COMBO_SAVE_CHANGES, GaisSettings.COMBO_LOAD_SAVED,
	GaisSettings.INPUT_SAVE_CHANGES, GaisSettings.INPUT_LOAD_SAVED,
]

var _previous_profile: String = ""
var _switches: Dictionary = {}


func before_each() -> void:
	_previous_profile = GaisProfiles.get_current()
	if _previous_profile == TEST_PROFILE:
		_previous_profile = GaisProfiles.DEFAULT_PROFILE
	GaisProfiles.delete_profile(TEST_PROFILE)
	GaisProfiles.create_profile(TEST_PROFILE)
	# Not saved to profiles.json: an interrupted run can never leave the game in the test profile
	GaisProfiles._current = TEST_PROFILE
	for setting: String in SWITCHES:
		_switches[setting] = GaisSettings.get_value(setting)
		GaisSettings.set_value(setting, true)


func after_each() -> void:
	GaisProfiles._current = _previous_profile
	GaisProfiles.delete_profile(TEST_PROFILE)
	for setting: String in _switches:
		GaisSettings.set_value(setting, _switches[setting])


func test_files_live_in_the_active_profile() -> void:
	assert_eq(GaisComboSettings.get_save_path(), GaisProfiles.PROFILES_DIR + TEST_PROFILE + "/combo_settings.json")
	assert_eq(GaisPlayerInputSaveData.get_save_path(), GaisProfiles.PROFILES_DIR + TEST_PROFILE + "/custom_input_settings.json")


func test_combo_roundtrip_keeps_empty_slots() -> void:
	var sequence: Array[StringName] = [&"up", &"", &"down"]
	GaisComboSettings.get_instance().save_combo(&"combo_attack", sequence)
	var loaded := GaisComboSettings.get_instance()
	assert_true(loaded.has_combo(&"combo_attack"))
	assert_eq(loaded.get_combo(&"combo_attack"), sequence)


func test_save_files_have_a_version() -> void:
	GaisComboSettings.get_instance().save_combo(&"combo_attack", [&"up"] as Array[StringName])
	var data: Dictionary = GaisSaveFile.read(GaisComboSettings.get_save_path())
	assert_eq(int(data.get(GaisSaveFile.VERSION_KEY, 0)), GaisProfiles.SAVE_VERSION)


func test_combo_erase() -> void:
	GaisComboSettings.get_instance().save_combo(&"combo_attack", [&"up"] as Array[StringName])
	GaisComboSettings.get_instance().erase_combo(&"combo_attack")
	assert_false(GaisComboSettings.get_instance().has_combo(&"combo_attack"))


func test_combo_save_switch_off_writes_nothing() -> void:
	GaisSettings.set_value(GaisSettings.COMBO_SAVE_CHANGES, false)
	GaisComboSettings.get_instance().save_combo(&"combo_attack", [&"up"] as Array[StringName])
	assert_false(FileAccess.file_exists(GaisComboSettings.get_save_path()))


func test_combo_unknown_returns_empty() -> void:
	assert_eq(GaisComboSettings.get_instance().get_combo(&"nope"), [] as Array[StringName])


func test_input_roundtrip() -> void:
	var events: Array = [key(KEY_SPACE), joy_button(JOY_BUTTON_A)]
	GaisPlayerInputSaveData.get_instance().save_action(&"jump", events)
	var loaded: Array = GaisPlayerInputSaveData.get_instance().get_saved_action(&"jump")
	assert_eq(loaded.size(), 2)
	assert_true(loaded[0] is InputEventKey and loaded[0].physical_keycode == KEY_SPACE, "key restored")
	assert_true(loaded[1] is InputEventJoypadButton and loaded[1].button_index == JOY_BUTTON_A, "button restored")


func test_input_erase() -> void:
	GaisPlayerInputSaveData.get_instance().save_action(&"jump", [key(KEY_SPACE)])
	GaisPlayerInputSaveData.get_instance().erase_action(&"jump")
	assert_eq(GaisPlayerInputSaveData.get_instance().get_saved_action(&"jump"), [])


func test_input_load_switch_off_returns_nothing() -> void:
	GaisPlayerInputSaveData.get_instance().save_action(&"jump", [key(KEY_SPACE)])
	GaisSettings.set_value(GaisSettings.INPUT_LOAD_SAVED, false)
	assert_eq(GaisPlayerInputSaveData.get_instance().get_saved_action(&"jump"), [])


func test_input_save_switch_off_writes_nothing() -> void:
	GaisSettings.set_value(GaisSettings.INPUT_SAVE_CHANGES, false)
	GaisPlayerInputSaveData.get_instance().save_action(&"jump", [key(KEY_SPACE)])
	assert_false(FileAccess.file_exists(GaisPlayerInputSaveData.get_save_path()))


func test_event_data_roundtrip() -> void:
	var shift_a := key(KEY_A)
	shift_a.shift_pressed = true
	var motion := InputEventJoypadMotion.new()
	motion.axis = JOY_AXIS_LEFT_Y
	motion.axis_value = -1.0
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	GaisPlayerInputSaveData.get_instance().save_action(&"jump", [shift_a, motion, wheel, joy_button(JOY_BUTTON_B)])
	var loaded: Array = GaisPlayerInputSaveData.get_instance().get_saved_action(&"jump")
	assert_eq(loaded.size(), 4)
	assert_true(loaded[0] is InputEventKey and loaded[0].physical_keycode == KEY_A and loaded[0].shift_pressed, "key + shift")
	assert_true(loaded[1] is InputEventJoypadMotion and loaded[1].axis == JOY_AXIS_LEFT_Y and loaded[1].axis_value < 0.0, "axis direction")
	assert_true(loaded[2] is InputEventMouseButton and loaded[2].button_index == MOUSE_BUTTON_WHEEL_UP, "mouse")
	assert_true(loaded[3] is InputEventJoypadButton and loaded[3].button_index == JOY_BUTTON_B, "button")


func test_save_file_is_plain_json() -> void:
	GaisPlayerInputSaveData.get_instance().save_action(&"jump", [key(KEY_SPACE)])
	var text: String = FileAccess.get_file_as_string(GaisPlayerInputSaveData.get_save_path())
	assert_false(text.contains("Object("), "no serialized objects")
	assert_true(JSON.parse_string(text) is Dictionary, "valid JSON")


func test_legacy_cfg_is_converted() -> void:
	var cfg_path: String = GaisProfiles.get_file_path(GaisPlayerInputSaveData.LEGACY_FILE_NAME)
	var config := ConfigFile.new()
	config.set_value("Keybinds", "jump", [key(KEY_SPACE)])
	config.save(cfg_path)
	var loaded: Array = GaisPlayerInputSaveData.get_instance().get_saved_action(&"jump")
	assert_true(loaded.size() == 1 and loaded[0].physical_keycode == KEY_SPACE, "old binding kept")
	assert_false(FileAccess.file_exists(cfg_path), "old file removed")
	assert_true(FileAccess.file_exists(GaisPlayerInputSaveData.get_save_path()), "JSON written")


func test_legacy_cfg_with_script_is_rejected() -> void:
	var cfg_path: String = GaisProfiles.get_file_path(GaisPlayerInputSaveData.LEGACY_FILE_NAME)
	var file := FileAccess.open(cfg_path, FileAccess.WRITE)
	file.store_string('[Keybinds]\njump=[Object(InputEventKey,"script":Resource("res://tests/gais_test_case.gd"),"physical_keycode":32)]\n')
	file.close()
	var loaded: Array = GaisPlayerInputSaveData.get_instance().get_saved_action(&"jump")
	assert_eq(loaded, [], "nothing loaded")
	assert_true(FileAccess.file_exists(cfg_path + ".rejected"), "file set aside")


func test_unsafe_cfg_text_detection() -> void:
	var allowed: Array[String] = GaisSaveFile.LEGACY_EVENT_CLASSES
	assert_true(GaisSaveFile.is_safe_cfg_text('a=[Object(InputEventKey,"physical_keycode":32)]', allowed))
	assert_false(GaisSaveFile.is_safe_cfg_text('a=[Object(Node,"name":"x")]', allowed), "other class")
	assert_false(GaisSaveFile.is_safe_cfg_text('a=Resource("user://x.gd")', allowed), "resource")
	assert_true(GaisSaveFile.is_safe_cfg_text('a=[Object(InputEventKey,"script": null)]', allowed), "empty script is fine")
	assert_false(GaisSaveFile.is_safe_cfg_text('a=[Object(InputEventKey,"script":Object(GDScript))]', allowed), "script object")


func test_broken_json_loads_empty() -> void:
	var file := FileAccess.open(GaisPlayerInputSaveData.get_save_path(), FileAccess.WRITE)
	file.store_string("{ not json")
	file.close()
	assert_eq(GaisPlayerInputSaveData.get_instance().get_saved_actions(), [] as Array[StringName])
