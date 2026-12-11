extends GaisTestCase

## GaisInput: input contexts, accessibility (toggle, invert, deadzone, sensitivity),
## triggers (hold, double tap, charge), export/import, [input=...] text, translations.
## Runs in its own temporary profile, so the player's save files are never touched.

const TEST_PROFILE: String = "__gais_test_input"
const EXPORT_PATH: String = "user://__gais_test_export.json"

var gais: Node
var _previous_profile: String = ""
var _previous_locale: String = ""
var _previous_translate: bool = false


func before_each() -> void:
	gais = tree.root.get_node("GaisInput")
	_previous_profile = GaisProfiles.get_current()
	if _previous_profile == TEST_PROFILE:
		_previous_profile = GaisProfiles.DEFAULT_PROFILE
	GaisProfiles.delete_profile(TEST_PROFILE)
	GaisProfiles.create_profile(TEST_PROFILE)
	GaisProfiles._current = TEST_PROFILE
	GaisAccessibility.clear_cache()
	_previous_locale = TranslationServer.get_locale()
	_previous_translate = GaisTranslation.is_enabled()
	GaisTranslation.set_enabled(true)


func after_each() -> void:
	for action: StringName in [&"up", &"down", &"left", &"right"]:
		Input.action_release(action)
	for context: String in ["test_move", "test_menu"]:
		gais.remove_context(context)
	gais._disabled_contexts.clear()
	gais._toggled.clear()
	gais._toggle_source_held.clear()
	gais.remove_trigger(&"test_super")
	gais.remove_trigger(&"combo_magic")
	gais._virtual_frames.clear()
	GaisProfiles._current = _previous_profile
	GaisProfiles.delete_profile(TEST_PROFILE)
	GaisAccessibility.clear_cache()
	# Imports into the test profile change the InputMap -> back to the player's bindings
	tree.root.get_node("GaisInputLoader").reload_bindings()
	if FileAccess.file_exists(EXPORT_PATH):
		DirAccess.remove_absolute(EXPORT_PATH)
	TranslationServer.set_locale(_previous_locale)
	GaisTranslation.set_enabled(_previous_translate)
	tree.root.get_node("GaisInputBuffer").clear_all()


func _press(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	gais.handle_event(event)


# --- Contexts ---

func test_switched_off_context_hides_its_actions() -> void:
	gais.define_context("test_move", ["up", "down"])
	Input.action_press(&"up")
	assert_true(gais.is_action_pressed(&"up"), "context on")
	gais.disable_context("test_move")
	assert_false(gais.is_action_pressed(&"up"), "context off")
	assert_eq(gais.get_action_strength(&"up"), 0.0)
	assert_true(Input.is_action_pressed(&"up"), "Input itself is not changed")
	gais.enable_context("test_move")
	assert_true(gais.is_action_pressed(&"up"))


func test_prefix_entries_and_switch_to_context() -> void:
	gais.define_context("test_move", ["up", "down", "left", "right"])
	gais.define_context("test_menu", ["ui_*"])
	assert_has(gais.get_action_contexts(&"ui_accept"), "test_menu")
	gais.switch_to_context("test_menu")
	assert_false(gais.is_context_enabled("test_move"))
	assert_true(gais.is_context_enabled("test_menu"))
	assert_false(gais.is_action_enabled(&"left"))
	assert_true(gais.is_action_enabled(&"ui_accept"))
	assert_true(gais.is_action_enabled(&"combo_attack"), "actions in no context stay active")


func test_context_per_player() -> void:
	gais.define_context("test_move", ["up"])
	gais.disable_context("test_move", 1)
	assert_false(gais.is_action_enabled(&"up", 1), "off for player 2")
	assert_true(gais.is_action_enabled(&"up", 0), "still on for player 1")
	assert_true(gais.is_action_enabled(&"up"), "still on in single player")


func test_switched_off_context_is_not_buffered() -> void:
	var buffer: Node = tree.root.get_node("GaisInputBuffer")
	gais.define_context("test_move", ["up"])
	gais.disable_context("test_move")
	buffer.buffer_press(&"up")
	assert_false(buffer.is_buffered(&"up"))
	gais.enable_context("test_move")
	buffer.buffer_press(&"up")
	assert_true(buffer.is_buffered(&"up"))


# --- Accessibility ---

func test_toggle_mode_keeps_the_action_pressed() -> void:
	gais.set_toggle_mode(&"up", true)
	_press(key(KEY_W))
	assert_true(gais.is_action_pressed(&"up"))
	assert_true(gais.is_action_just_pressed(&"up"))
	_press(key(KEY_W, false))
	assert_true(gais.is_action_pressed(&"up"), "stays on after the release")
	assert_false(Input.is_action_pressed(&"up"), "Input itself is released")
	_press(key(KEY_W))
	assert_false(gais.is_action_pressed(&"up"), "second press switches off")
	assert_true(gais.is_action_just_released(&"up"))
	_press(key(KEY_W, false))
	assert_false(gais.is_action_pressed(&"up"))


func test_inverted_axis_and_deadzone() -> void:
	Input.action_press(&"down", 0.6)
	assert_true(gais.get_axis(&"up", &"down") > 0.0)
	gais.set_axis_inverted(&"up", &"down", true)
	assert_true(gais.get_axis(&"up", &"down") < 0.0, "inverted")
	assert_true(gais.get_vector(&"left", &"right", &"up", &"down").y < 0.0, "vector inverted too")
	gais.set_stick_deadzone(0.7)
	assert_eq(gais.get_axis(&"up", &"down"), 0.0, "0.6 is inside the deadzone 0.7")
	gais.set_stick_deadzone(-1.0)
	assert_eq(gais.get_stick_deadzone(), GaisAccessibility.USE_ACTION_DEADZONE)


func test_accessibility_is_saved_in_the_profile() -> void:
	gais.set_toggle_mode(&"up", true)
	gais.set_axis_inverted(&"left", &"right", true)
	gais.set_sensitivity("camera", 1.5)
	gais.set_stick_deadzone(0.3)
	assert_true(FileAccess.file_exists(GaisAccessibility.get_save_path(TEST_PROFILE)))
	GaisAccessibility.clear_cache()
	assert_true(gais.is_toggle_mode(&"up"))
	assert_true(gais.is_axis_inverted(&"right", &"left"), "order of the pair does not matter")
	assert_eq(gais.get_sensitivity("camera"), 1.5)
	assert_eq(gais.get_sensitivity("aim", -1, 2.0), 2.0, "default for unknown names")
	assert_true(is_equal_approx(gais.get_stick_deadzone(), 0.3))
	gais.reset_accessibility()
	assert_false(gais.is_toggle_mode(&"up"))
	assert_false(FileAccess.file_exists(GaisAccessibility.get_save_path(TEST_PROFILE)))


# --- Triggers ---

func _trigger(type: GaisActionTrigger.Type, target: StringName = &"test_super") -> GaisActionTrigger:
	var trigger := GaisActionTrigger.new()
	trigger.type = type
	trigger.source_action = &"up"
	trigger.action = target
	trigger.time = 0.5
	gais.add_trigger(trigger)
	return trigger


func test_hold_trigger_fires_once_after_the_time() -> void:
	var trigger: GaisActionTrigger = _trigger(GaisActionTrigger.Type.HOLD)
	var fired: Array = []
	gais.trigger_fired.connect(func(action: StringName, _player: int) -> void: fired.append(action))
	Input.action_press(&"up")
	gais._update_trigger(trigger, -1, 1000)
	gais._update_trigger(trigger, -1, 1400)
	assert_eq(fired.size(), 0, "not yet")
	assert_true(gais.get_hold_progress(&"test_super") >= 0.0)
	gais._update_trigger(trigger, -1, 1500)
	assert_eq(fired, [&"test_super"])
	assert_true(gais.is_action_just_pressed(&"test_super"), "virtual press without InputMap action")
	gais._update_trigger(trigger, -1, 2500)
	assert_eq(fired.size(), 1, "only once per hold")


func test_double_tap_trigger() -> void:
	var trigger: GaisActionTrigger = _trigger(GaisActionTrigger.Type.DOUBLE_TAP, &"combo_magic")
	var fired: Array = []
	gais.trigger_fired.connect(func(action: StringName, _player: int) -> void: fired.append(action))
	Input.action_press(&"up")
	gais._update_trigger(trigger, -1, 1000)
	Input.action_release(&"up")
	gais._update_trigger(trigger, -1, 1100)
	Input.action_press(&"up")
	gais._update_trigger(trigger, -1, 1300)
	assert_eq(fired, [&"combo_magic"])
	assert_true(Input.is_action_pressed(&"combo_magic"), "target in the InputMap is pressed in Input too")
	Input.action_release(&"combo_magic")
	# Too slow: no second fire
	Input.action_release(&"up")
	gais._update_trigger(trigger, -1, 1400)
	Input.action_press(&"up")
	gais._update_trigger(trigger, -1, 3000)
	Input.action_release(&"up")
	gais._update_trigger(trigger, -1, 3100)
	Input.action_press(&"up")
	gais._update_trigger(trigger, -1, 4000)
	assert_eq(fired.size(), 1)


func test_charge_trigger_reports_the_level() -> void:
	var trigger: GaisActionTrigger = _trigger(GaisActionTrigger.Type.CHARGE)
	trigger.min_charge = 0.5
	var released: Array = []
	gais.charge_released.connect(func(_action: StringName, charge: float, fired: bool, _player: int) -> void:
		released.append([snappedf(charge, 0.01), fired]))
	Input.action_press(&"up")
	gais._update_trigger(trigger, -1, 1000)
	Input.action_release(&"up")
	gais._update_trigger(trigger, -1, 1100)
	Input.action_press(&"up")
	gais._update_trigger(trigger, -1, 2000)
	Input.action_release(&"up")
	gais._update_trigger(trigger, -1, 2400)
	assert_eq(released, [[0.2, false], [0.8, true]])


func test_switched_off_context_stops_triggers() -> void:
	var trigger: GaisActionTrigger = _trigger(GaisActionTrigger.Type.HOLD)
	gais.define_context("test_move", ["up"])
	gais.disable_context("test_move")
	var fired: Array = []
	gais.trigger_fired.connect(func(action: StringName, _player: int) -> void: fired.append(action))
	Input.action_press(&"up")
	gais._update_trigger(trigger, -1, 1000)
	gais._update_trigger(trigger, -1, 2000)
	assert_eq(fired.size(), 0)


# --- Export / import ---

func test_export_and_import_a_profile() -> void:
	var loader: Node = tree.root.get_node("GaisInputLoader")
	var key_event: InputEventKey = key(KEY_I)
	GaisPlayerInputSaveData.get_instance(TEST_PROFILE).save_action(&"up", [key_event])
	gais.set_toggle_mode(&"up", true)
	assert_eq(loader.export_profile(EXPORT_PATH, TEST_PROFILE), OK)
	var data: Dictionary = GaisSaveFile.read(EXPORT_PATH)
	assert_true(data.has(loader.EXPORT_KEY))
	# Wipe the profile and import the file again
	GaisProfiles.delete_profile(TEST_PROFILE)
	GaisProfiles.create_profile(TEST_PROFILE)
	GaisProfiles._current = TEST_PROFILE  # deleting the active profile selected "default"
	GaisAccessibility.clear_cache()
	assert_false(gais.is_toggle_mode(&"up"))
	assert_eq(loader.import_profile(EXPORT_PATH, TEST_PROFILE), OK)
	var events: Array = GaisPlayerInputSaveData.get_instance(TEST_PROFILE).get_saved_action(&"up")
	assert_eq(events.size(), 1)
	assert_eq(events[0].physical_keycode, KEY_I)
	assert_true(gais.is_toggle_mode(&"up"), "accessibility imported")


func test_import_rejects_other_files() -> void:
	var loader: Node = tree.root.get_node("GaisInputLoader")
	GaisSaveFile.write(EXPORT_PATH, {"something": "else"})
	assert_eq(loader.import_profile(EXPORT_PATH, TEST_PROFILE), ERR_FILE_UNRECOGNIZED)
	assert_eq(loader.import_profile("user://__missing.json", TEST_PROFILE), ERR_FILE_NOT_FOUND)


func test_import_drops_unknown_events() -> void:
	var loader: Node = tree.root.get_node("GaisInputLoader")
	GaisSaveFile.write(EXPORT_PATH, {loader.EXPORT_KEY: 1, "bindings": {"up": [{"type": "script", "path": "res://x.gd"}, {"type": "key", "physical_keycode": KEY_J}]}})
	assert_eq(loader.import_profile(EXPORT_PATH, TEST_PROFILE), OK)
	var events: Array = GaisPlayerInputSaveData.get_instance(TEST_PROFILE).get_saved_action(&"up")
	assert_eq(events.size(), 1, "only the key is kept")


# --- [input=...] text ---

func test_input_tags_become_icons() -> void:
	var device_manager: Node = tree.root.get_node("GaisDeviceManager")
	var previous: int = device_manager.current_active_device
	device_manager.current_active_device = GaisDeviceThemeMapping.DeviceType.KEYBOARD_MOUSE
	var text: String = GaisInputText.to_bbcode("Press [input=up] to go up", -1, 32)
	var event: InputEvent = GaisInputText.find_event(&"up")
	assert_true(event is InputEventKey, "keyboard binding while the keyboard is active")
	if ResourceLoader.exists(device_manager.get_icon_path(event, 0, true, GaisDeviceThemeMapping.DeviceType.KEYBOARD_MOUSE)):
		assert_true(text.begins_with("Press [img=0x32]res://"), text)
		assert_true(text.ends_with("[/img] to go up"), text)
	else:
		# Icon files missing (Kenney folder not in this copy): the readable name is shown
		assert_eq(text, "Press [%s] to go up" % device_manager.get_readable_name(event, GaisDeviceThemeMapping.DeviceType.KEYBOARD_MOUSE))
	assert_true(GaisInputText.to_bbcode("[input=up text]").begins_with("["), "readable name")
	assert_false(GaisInputText.to_bbcode("[input=up text]").contains("[img"))
	assert_eq(GaisInputText.to_bbcode("[input=__no_such_action]"), "[__no_such_action]")
	assert_eq(GaisInputText.get_actions("[input=up] and [input=down player=2]"), [&"up", &"down"] as Array[StringName])
	device_manager.current_active_device = previous


func test_text_prompt_follows_the_language() -> void:
	var label := RichTextLabel.new()
	var prompt := GaisInputTextPrompt.new()
	prompt.target = label
	label.text = "Move: [input=up] [input=left] [input=down] [input=right]"
	tree.root.add_child(label)
	tree.root.add_child(prompt)
	TranslationServer.set_locale("de")
	prompt.refresh()
	assert_true(label.text.begins_with("Bewegen: "), label.text)
	TranslationServer.set_locale("en")
	prompt.refresh()
	assert_true(label.text.begins_with("Move: "), label.text)
	assert_true(label.bbcode_enabled)
	prompt.queue_free()
	label.queue_free()


func test_text_prompt_uses_parent_label_and_its_text() -> void:
	var label := RichTextLabel.new()
	label.text = "Up: [input=up]"
	var prompt := GaisInputTextPrompt.new()
	label.add_child(prompt)
	tree.root.add_child(label)
	assert_eq(prompt.get_label(), label)
	assert_eq(prompt.get_source_text(), "Up: [input=up]")
	assert_false(label.text.contains("[input="), "tag replaced: " + label.text)
	label.text = "Down: [input=down]"
	prompt._process(0.0)
	assert_eq(prompt.get_source_text(), "Down: [input=down]", "new text from code is picked up")
	assert_true(label.text.begins_with("Down: ") and not label.text.contains("[input="), label.text)
	prompt.refresh()
	assert_eq(prompt.get_source_text(), "Down: [input=down]", "own output is not taken as source")
	label.queue_free()


func test_text_prompt_pressed_style_switches() -> void:
	var label := RichTextLabel.new()
	var prompt := GaisInputTextPrompt.new()
	label.text = "Jump: [input=up]"
	label.add_child(prompt)
	tree.root.add_child(label)
	prompt._process(0.0)
	assert_eq(prompt._held, [] as Array[StringName], "no pressed style -> nothing tracked")
	prompt.pressed_style_index = 1
	Input.action_press(&"up")
	assert_true(GaisInputText.is_action_held(&"up"))
	prompt._process(0.0)
	assert_eq(prompt._held, [&"up"] as Array[StringName], "rebuilt while held")
	Input.action_release(&"up")
	prompt._process(0.0)
	assert_eq(prompt._held, [] as Array[StringName], "rebuilt after release")
	prompt.pressed_style_index = -1
	prompt.set_source_text("Jump: [input=up pressed=1]")
	Input.action_press(&"up")
	prompt._process(0.0)
	assert_eq(prompt._held, [&"up"] as Array[StringName], "pressed= in a tag also switches")
	Input.action_release(&"up")
	label.queue_free()


func test_accessibility_toggle_drives_own_button() -> void:
	var button := CheckBox.new()
	var toggle := GaisAccessibilityToggle.new()
	toggle.action = &"up"
	button.add_child(toggle)
	tree.root.add_child(button)
	assert_true(button.toggle_mode)
	button.button_pressed = true
	assert_true(GaisInput.is_toggle_mode(&"up"), "click saves toggle mode")
	GaisInput.set_toggle_mode(&"up", false)
	assert_false(button.button_pressed, "button follows the saved value")
	button.queue_free()


func test_accessibility_range_drives_spin_box() -> void:
	var spin := SpinBox.new()
	spin.min_value = 0.1
	spin.max_value = 3.0
	spin.step = 0.1
	var range_node := GaisAccessibilityRange.new()
	range_node.target = spin
	range_node.sensitivity_name = "camera"
	tree.root.add_child(spin)
	tree.root.add_child(range_node)
	assert_true(absf(spin.value - 1.0) < 0.001, "default value shown")
	spin.value = 2.0
	assert_true(absf(GaisInput.get_sensitivity("camera") - 2.0) < 0.001, "change saved")
	range_node.queue_free()
	spin.queue_free()


# --- Translations ---

func test_gais_texts_have_their_own_domain() -> void:
	TranslationServer.set_locale("de")
	assert_eq(GaisTranslation.translate("Delete"), "Entf")
	assert_eq(String(TranslationServer.translate("Delete")), "Delete", "the game's own texts are not changed")
	assert_eq(GaisTranslation.translate("Hold: cancel %.1fs") % 0.5, "Halten: abbrechen 0.5s")
	assert_eq(GaisTranslation.translate("not in the csv"), "not in the csv")
	TranslationServer.set_locale("en")
	assert_eq(GaisTranslation.translate("Delete"), "Delete")


func test_translation_is_off_by_default() -> void:
	assert_eq(GaisSettings.get_default(GaisSettings.TRANSLATE_TEXTS), false)
	TranslationServer.set_locale("de")
	GaisTranslation.set_enabled(false)
	assert_eq(GaisTranslation.translate("Delete"), "Delete", "off: English stays")
	GaisTranslation.set_enabled(true)
	assert_eq(GaisTranslation.translate("Delete"), "Entf")


func test_every_csv_language_has_a_translation_file() -> void:
	var header: PackedStringArray = FileAccess.open("res://addons/gais_godot_advanced_input_system/translations/gais_translations.csv", FileAccess.READ).get_csv_line()
	assert_eq(header[0], "keys")
	for i: int in range(1, header.size()):
		var path: String = "res://addons/gais_godot_advanced_input_system/translations/gais_translations.%s.translation" % header[i]
		assert_has(GaisTranslation.FILES, path, "GaisTranslation.FILES lists " + header[i])


# --- Plugin: new autoloads after an update ---

func test_new_autoloads_are_added_after_updates() -> void:
	var plugin: GDScript = load("res://addons/gais_godot_advanced_input_system/plugin.gd")
	var autoloads: Dictionary = plugin.get_script_constant_map()["AUTOLOADS"]
	var before: Array = plugin.get_script_constant_map()["AUTOLOADS_BEFORE_TRACKING"]
	var renamed: Dictionary = plugin.get_script_constant_map()["RENAMED_AUTOLOADS"]
	assert_has(autoloads, "GaisInput")
	assert_false(before.has("GaisInput"), "GaisInput is new -> added on the next editor start")
	for autoload_name: String in before:
		assert_has(renamed, autoload_name, "old autoload %s gets a new name" % autoload_name)
		assert_has(autoloads, renamed[autoload_name])
	for autoload_name: String in autoloads:
		assert_true(autoload_name.begins_with("Gais"), "%s has the Gais prefix" % autoload_name)
