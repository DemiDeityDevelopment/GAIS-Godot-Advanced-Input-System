extends GaisTestCase

## GaisProfiles and GaisInputLoader.switch_profile(). Uses temporary profiles only.

const A: String = "__gais_test_a"
const B: String = "__gais_test_b"
const C: String = "__gais_test_c"

var _previous_profile: String = ""
var _switches: Dictionary = {}


func before_each() -> void:
	_previous_profile = GaisProfiles.get_current()
	if _previous_profile.begins_with("__gais_test"):
		_previous_profile = GaisProfiles.DEFAULT_PROFILE
	for profile: String in [A, B, C]:
		GaisProfiles.delete_profile(profile)
	for setting: String in [GaisSettings.INPUT_LOAD_SAVED, GaisSettings.INPUT_SAVE_CHANGES, GaisSettings.COMBO_LOAD_SAVED, GaisSettings.COMBO_SAVE_CHANGES]:
		_switches[setting] = GaisSettings.get_value(setting)
		GaisSettings.set_value(setting, true)


func after_each() -> void:
	if GaisProfiles.get_current() != _previous_profile:
		tree.root.get_node("GaisInputLoader").switch_profile(_previous_profile)
	for profile: String in [A, B, C]:
		GaisProfiles.delete_profile(profile)
	for setting: String in _switches:
		GaisSettings.set_value(setting, _switches[setting])


func test_default_profile_exists() -> void:
	assert_true(GaisProfiles.has_profile(GaisProfiles.DEFAULT_PROFILE))
	assert_eq(GaisProfiles.list_profiles()[0], GaisProfiles.DEFAULT_PROFILE)
	assert_false(GaisProfiles.delete_profile(GaisProfiles.DEFAULT_PROFILE), "default cannot be deleted")
	assert_false(GaisProfiles.rename_profile(GaisProfiles.DEFAULT_PROFILE, A), "default cannot be renamed")


func test_create_list_delete() -> void:
	assert_true(GaisProfiles.create_profile(A))
	assert_false(GaisProfiles.create_profile(A), "name taken")
	assert_has(GaisProfiles.list_profiles(), A)
	assert_true(GaisProfiles.delete_profile(A))
	assert_false(GaisProfiles.has_profile(A))


func test_invalid_names() -> void:
	for bad: String in ["", "a/b", "a:b", ".hidden", " space", "x".repeat(65)]:
		assert_false(GaisProfiles.is_valid_name(bad), "'%s' must be invalid" % bad)
		assert_false(GaisProfiles.create_profile(bad))
	assert_true(GaisProfiles.is_valid_name("Player 2"))


func test_copy_and_rename() -> void:
	GaisProfiles.create_profile(A)
	var save := GaisComboSettings.get_instance(A)
	save.save_combo(&"combo_attack", [&"left", &"right"] as Array[StringName])
	assert_true(GaisProfiles.copy_profile(A, B))
	assert_eq(GaisComboSettings.get_instance(B).get_combo(&"combo_attack"), [&"left", &"right"] as Array[StringName], "copy has the files")
	assert_true(GaisProfiles.rename_profile(B, C))
	assert_false(GaisProfiles.has_profile(B))
	assert_true(GaisComboSettings.get_instance(C).has_combo(&"combo_attack"))


func test_switch_applies_bindings_and_combos() -> void:
	var loader: Node = tree.root.get_node("GaisInputLoader")
	var cm: Node = tree.root.get_node("GaisComboManager")
	GaisProfiles.create_profile(A)
	GaisPlayerInputSaveData.get_instance(A).save_action(&"up", [key(KEY_SPACE)])
	GaisComboSettings.get_instance(A).save_combo(&"combo_attack", [&"down", &"down"] as Array[StringName])
	var signals: Array = []
	var on_changed := func(profile: String) -> void: signals.append(profile)
	loader.profile_changed.connect(on_changed)

	assert_true(loader.switch_profile(A))
	assert_eq(GaisProfiles.get_current(), A)
	var events: Array[InputEvent] = InputMap.action_get_events(&"up")
	assert_eq(events.size(), 1, "profile binding replaces the defaults")
	assert_true(events.size() == 1 and events[0] is InputEventKey and events[0].physical_keycode == KEY_SPACE, "up = Space")
	assert_eq(cm.get_sequence(&"combo_attack"), [&"down", &"down"] as Array[StringName], "profile combo loaded")

	assert_true(loader.switch_profile(_previous_profile))
	loader.profile_changed.disconnect(on_changed)
	assert_eq(signals, [A, _previous_profile])
	var has_space: bool = InputMap.action_get_events(&"up").any(func(e: InputEvent) -> bool: return e is InputEventKey and e.physical_keycode == KEY_SPACE)
	assert_false(has_space, "bindings of the previous profile are back")


func test_switch_to_missing_profile_fails() -> void:
	assert_false(tree.root.get_node("GaisInputLoader").switch_profile("__gais_test_missing"))


func test_deleting_active_profile_selects_default() -> void:
	var loader: Node = tree.root.get_node("GaisInputLoader")
	GaisProfiles.create_profile(A)
	loader.switch_profile(A)
	assert_true(loader.delete_profile(A))
	assert_eq(GaisProfiles.get_current(), GaisProfiles.DEFAULT_PROFILE)
