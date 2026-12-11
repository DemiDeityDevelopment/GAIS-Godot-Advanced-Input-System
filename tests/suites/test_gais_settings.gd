extends GaisTestCase

## GaisSettings: definitions, defaults, legacy migration.


func test_definitions_are_unique_and_described() -> void:
	var seen: Dictionary = {}
	for definition: Dictionary in GaisSettings.definitions():
		var setting: String = definition.name
		assert_false(seen.has(setting), "duplicate setting " + setting)
		seen[setting] = true
		assert_true(setting.begins_with("gais/"), "%s is not under gais/" % setting)
		assert_eq(setting.split("/").size(), 3, "%s must be gais/<manager>/<name>" % setting)
		var description: String = definition.description
		assert_true(description.length() > 10, "%s has no description" % setting)
		var manager: String = setting.split("/")[1]
		# Autoload sections name the autoload (Gais prefix), others the section itself
		var expected_prefix: String = manager.to_pascal_case() + ":"
		if not expected_prefix.begins_with("Gais"):
			expected_prefix = "Gais" + expected_prefix
		assert_true(description.begins_with(expected_prefix) or description.begins_with(manager.to_pascal_case() + ":"),
			"%s description must start with '%s'" % [setting, expected_prefix])


func test_default_types_match_property_type() -> void:
	for definition: Dictionary in GaisSettings.definitions():
		var default_type: int = typeof(definition.default)
		assert_eq(default_type, definition.type, "%s default type" % definition.name)


func test_get_default_and_description() -> void:
	assert_eq(GaisSettings.get_default(GaisSettings.COMBO_CANCEL_OTHERS), true)
	assert_eq(GaisSettings.get_default(GaisSettings.COMBO_LIBRARY), GaisComboLibrary.DEFAULT_PATH)
	assert_eq(GaisSettings.get_default("gais/nope/nothing"), null)
	assert_ne(GaisSettings.get_description(GaisSettings.INPUT_LOAD_SAVED), "")
	assert_eq(GaisSettings.get_description("gais/nope/nothing"), "")


func test_missing_setting_falls_back_to_default() -> void:
	var setting: String = GaisSettings.COMBO_AXIS_THRESHOLD
	var had: bool = ProjectSettings.has_setting(setting)
	var old: Variant = ProjectSettings.get_setting(setting) if had else null
	ProjectSettings.set_setting(setting, null)
	assert_eq(GaisSettings.get_float(setting), 0.5)
	if had:
		ProjectSettings.set_setting(setting, old)


func test_get_actions_skips_empty_entries() -> void:
	var setting: String = GaisSettings.COMBO_BREAKER_ACTIONS
	var old: Variant = GaisSettings.get_value(setting)
	GaisSettings.set_value(setting, PackedStringArray(["jump", "", "dash"]))
	assert_eq(GaisSettings.get_actions(setting), [&"jump", &"dash"] as Array[StringName])
	GaisSettings.set_value(setting, old)


func test_legacy_keys_point_to_known_settings() -> void:
	var known: Array = GaisSettings.definitions().map(func(d: Dictionary) -> String: return d.name)
	for old_key: String in GaisSettings.LEGACY_KEYS:
		assert_has(known, GaisSettings.LEGACY_KEYS[old_key], "legacy %s ->" % old_key)


func test_legacy_migration_moves_value() -> void:
	var old_key: String = GaisSettings.LEGACY_KEYS.keys()[0]
	var new_key: String = GaisSettings.LEGACY_KEYS[old_key]
	var had_new: bool = ProjectSettings.has_setting(new_key)
	var saved_new: Variant = ProjectSettings.get_setting(new_key) if had_new else null
	# New key at its default, old key with a custom value -> value moves over
	ProjectSettings.set_setting(new_key, GaisSettings.get_default(new_key))
	var custom: Variant = _custom_value(GaisSettings.get_default(new_key))
	ProjectSettings.set_setting(old_key, custom)
	assert_true(GaisSettings._migrate_legacy_keys(), "migration reports a change")
	assert_false(ProjectSettings.has_setting(old_key), "old key removed")
	assert_eq(ProjectSettings.get_setting(new_key), custom, "value moved")
	ProjectSettings.set_setting(new_key, saved_new if had_new else null)


func test_legacy_migration_keeps_custom_new_value() -> void:
	var old_key: String = GaisSettings.LEGACY_KEYS.keys()[0]
	var new_key: String = GaisSettings.LEGACY_KEYS[old_key]
	var had_new: bool = ProjectSettings.has_setting(new_key)
	var saved_new: Variant = ProjectSettings.get_setting(new_key) if had_new else null
	var custom: Variant = _custom_value(GaisSettings.get_default(new_key))
	ProjectSettings.set_setting(new_key, custom)
	ProjectSettings.set_setting(old_key, GaisSettings.get_default(new_key))
	GaisSettings._migrate_legacy_keys()
	assert_eq(ProjectSettings.get_setting(new_key), custom, "own new value wins")
	ProjectSettings.set_setting(new_key, saved_new if had_new else null)


func _custom_value(default_value: Variant) -> Variant:
	match typeof(default_value):
		TYPE_BOOL:
			return not default_value
		TYPE_INT:
			return default_value + 7
		TYPE_FLOAT:
			return default_value + 0.25
		TYPE_STRING:
			return "res://gais_test_custom.tres"
	return default_value


func test_saves_survive_disabling_the_plugin_by_default() -> void:
	assert_false(GaisSettings.get_default(GaisSettings.INPUT_DELETE_SAVES_ON_DISABLE), "profiles stay by default")


func test_every_autoload_has_a_debug_switch_off_by_default() -> void:
	for setting: String in [GaisSettings.DEBUG_DEVICE_DETECTION, GaisSettings.DEBUG_COMBOS,
			GaisSettings.DEBUG_INPUT_LOADER, GaisSettings.DEBUG_LOCAL_PLAYERS,
			GaisSettings.DEBUG_INPUT_BUFFER, GaisSettings.DEBUG_GAIS_INPUT]:
		assert_eq(GaisSettings.get_default(setting), false, "%s is off by default" % setting)
		assert_true(setting.ends_with("debug_prints") or setting.begins_with("gais/device_manager/debug_"), "%s is a debug switch" % setting)


func test_debug_prints_run_with_the_switch_on() -> void:
	# Turns every debug switch on for a moment: the print paths must not crash (strict runner)
	var keys: Array[String] = [GaisSettings.DEBUG_INPUT_LOADER, GaisSettings.DEBUG_LOCAL_PLAYERS,
		GaisSettings.DEBUG_INPUT_BUFFER, GaisSettings.DEBUG_GAIS_INPUT]
	for key: String in keys:
		GaisSettings.set_value(key, true)
	var lp: Node = tree.root.get_node("GaisLocalPlayers")
	var player: int = lp.join(GaisLocalPlayer.KEYBOARD)
	lp.set_joining(true)
	lp.set_joining(false)
	var buffer: Node = tree.root.get_node("GaisInputBuffer")
	buffer.buffer_press(&"ui_accept")
	buffer.consume(&"ui_accept")
	buffer.buffer_press(&"ui_accept", player)
	var gais_input: Node = tree.root.get_node("GaisInput")
	gais_input.set_axis_inverted(&"up", &"down", true, player)
	gais_input.set_axis_inverted(&"up", &"down", false, player)
	var loader: Node = tree.root.get_node("GaisInputLoader")
	loader.create_profile("__gais_test_debug")
	loader.delete_profile("__gais_test_debug")
	lp.leave(player)
	for key: String in keys:
		GaisSettings.set_value(key, false)
	assert_true(true, "no script error with debug prints on")
