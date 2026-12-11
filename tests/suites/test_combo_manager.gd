extends GaisTestCase

## GaisComboManager: recognition, modes, timing, pause, cancel others, priority, API.
## Uses the demo library (combo_attack = up,up,down / combo_magic = left,up,down / combo_block = right,up,down)
## and the demo key bindings W = up, S = down, A = left, D = right.

const UP: Key = KEY_W
const DOWN: Key = KEY_S
const LEFT: Key = KEY_A
const RIGHT: Key = KEY_D
const STICK_ACTION: StringName = &"gais_test_stick_up"
## Settings changed by the tests (restored after each test)
const TOUCHED_SETTINGS: Array[String] = [
	GaisSettings.COMBO_TIME_WINDOW, GaisSettings.COMBO_MODE, GaisSettings.COMBO_TIMING_MODE,
	GaisSettings.COMBO_GLOBAL_COOLDOWN, GaisSettings.COMBO_CANCEL_OTHERS, GaisSettings.COMBO_INPUT_SOURCE,
	GaisSettings.COMBO_SAVE_CHANGES, GaisSettings.COMBO_BREAKER_ACTIONS, GaisSettings.COMBO_FOLLOW_TREE_PAUSE,
	GaisSettings.COMBO_CONSUME_FINAL_INPUT,
]

var cm: Node
var executed: Array[StringName] = []
var failed: Array[StringName] = []
var _saved_settings: Dictionary = {}
var _added: Array[StringName] = []
## The player's sequences (loaded from the profile's combo_settings.json); the tests use the library defaults
var _player_sequences: Dictionary = {}


func before_each() -> void:
	cm = tree.root.get_node("GaisComboManager")
	for setting: String in TOUCHED_SETTINGS:
		_saved_settings[setting] = GaisSettings.get_value(setting)
	# Defaults for predictable tests; never write the player's save file
	GaisSettings.set_value(GaisSettings.COMBO_SAVE_CHANGES, false)
	GaisSettings.set_value(GaisSettings.COMBO_TIME_WINDOW, 2.0)
	GaisSettings.set_value(GaisSettings.COMBO_MODE, GaisComboLibrary.ComboMode.STRICT_WITH_IGNORES)
	GaisSettings.set_value(GaisSettings.COMBO_TIMING_MODE, GaisComboLibrary.TimingMode.PER_STEP)
	GaisSettings.set_value(GaisSettings.COMBO_CANCEL_OTHERS, true)
	GaisSettings.set_value(GaisSettings.COMBO_INPUT_SOURCE, GaisComboLibrary.InputSource.ALL_INPUT)
	cm.is_active = true
	# Saved player combos may differ from the demo library: test with the defaults, restore afterwards
	_player_sequences.clear()
	for combo: StringName in cm.get_combo_names():
		_player_sequences[combo] = cm.get_sequence(combo)
		cm._states[combo].set_sequence(cm.get_default_sequence(combo))
	cm.resume_combos()
	_clear_cooldowns()
	cm.reset_all_combos()
	cm.combo_executed.connect(_on_executed)
	cm.combo_reset.connect(_on_reset)


func after_each() -> void:
	cm.combo_executed.disconnect(_on_executed)
	cm.combo_reset.disconnect(_on_reset)
	for combo: StringName in _added:
		cm.remove_combo(combo)
	for combo: StringName in _player_sequences:
		if cm.has_combo(combo):
			cm._states[combo].set_sequence(_player_sequences[combo])
	if InputMap.has_action(STICK_ACTION):
		InputMap.erase_action(STICK_ACTION)
	for setting: String in _saved_settings:
		GaisSettings.set_value(setting, _saved_settings[setting])
	cm.resume_combos()
	_clear_cooldowns()
	cm.reset_all_combos()
	# Release combo actions pressed by _trigger
	await tree.process_frame


func _on_executed(combo: StringName) -> void:
	executed.append(combo)


func _on_reset(combo: StringName) -> void:
	failed.append(combo)


func _clear_cooldowns() -> void:
	cm._cooldown_until_ms = 0
	for state in cm._states.values():
		state.cooldown_until_ms = 0


func press(keys: Array) -> void:
	for k: Key in keys:
		cm._handle_event(key(k, true))
		cm._handle_event(key(k, false))


func add(action: StringName, sequence: Array[StringName], priority: int = 0, mode: GaisComboDefinition.ModeOverride = GaisComboDefinition.ModeOverride.STANDARD) -> GaisComboDefinition:
	var definition := GaisComboDefinition.new()
	definition.action = action
	definition.sequence = sequence
	definition.priority = priority
	definition.mode = mode
	cm.add_combo(definition)
	_added.append(action)
	return definition


# ==============================================================================

func test_demo_library_loaded() -> void:
	var names: Array[StringName] = cm.get_combo_names()
	assert_has(names, &"combo_attack")
	assert_has(names, &"combo_magic")
	assert_has(names, &"combo_block")
	assert_eq(cm.get_step_count(&"combo_attack"), 3)


func test_combo_fires() -> void:
	press([UP, UP, DOWN])
	assert_eq(executed, [&"combo_attack"] as Array[StringName])
	assert_eq(cm.get_progress(&"combo_attack"), 0, "progress after fire")


func test_fired_action_is_pressed_briefly() -> void:
	press([UP, UP, DOWN])
	assert_true(Input.is_action_pressed(&"combo_attack"), "combo action pressed right after fire")
	await tree.physics_frame
	assert_true(Input.is_action_pressed(&"combo_attack"), "still pressed in the next physics step")
	await tree.process_frame
	await tree.process_frame
	assert_false(Input.is_action_pressed(&"combo_attack"), "released once _process and _physics_process saw it")


func test_progress_counts_steps() -> void:
	press([UP])
	assert_eq(cm.get_progress(&"combo_attack"), 1)
	press([UP])
	assert_eq(cm.get_progress(&"combo_attack"), 2)


func test_release_and_echo_do_not_count() -> void:
	cm._handle_event(key(UP, false))
	assert_eq(cm.get_progress(&"combo_attack"), 0, "release")
	var echo: InputEventKey = key(UP, true)
	echo.echo = true
	cm._handle_event(key(UP, true))
	cm._handle_event(echo)
	assert_eq(cm.get_progress(&"combo_attack"), 1, "echo must not count")


func test_strict_wrong_key_breaks() -> void:
	press([UP, RIGHT])
	assert_eq(cm.get_progress(&"combo_attack"), 0)
	assert_has(failed, &"combo_attack")
	# RIGHT is the first step of combo_block
	assert_eq(cm.get_progress(&"combo_block"), 1)


func test_ignored_ui_action_does_not_break() -> void:
	# ui_* actions are ignored (prefix "ui_"), e.g. ui_accept = Enter
	press([UP])
	cm._handle_event(key(KEY_ENTER))
	assert_eq(cm.get_progress(&"combo_attack"), 1)


func test_restart_after_mismatch_keeps_suffix() -> void:
	# up, up, up, down: the last two "up" are a valid start
	press([UP, UP, UP])
	assert_eq(cm.get_progress(&"combo_attack"), 2)
	press([DOWN])
	assert_eq(executed, [&"combo_attack"] as Array[StringName])


func test_loose_mode_ignores_wrong_keys() -> void:
	GaisSettings.set_value(GaisSettings.COMBO_MODE, GaisComboLibrary.ComboMode.LOOSE)
	press([UP, RIGHT, UP, LEFT, DOWN])
	assert_has(executed, &"combo_attack")


func test_loose_with_breakers() -> void:
	GaisSettings.set_value(GaisSettings.COMBO_MODE, GaisComboLibrary.ComboMode.LOOSE_WITH_BREAKERS)
	GaisSettings.set_value(GaisSettings.COMBO_BREAKER_ACTIONS, PackedStringArray(["right"]))
	press([UP, LEFT])
	assert_eq(cm.get_progress(&"combo_attack"), 1, "left is no breaker")
	press([RIGHT])
	assert_eq(cm.get_progress(&"combo_attack"), 0, "right is a breaker")


func test_per_combo_mode_override() -> void:
	add(&"gais_test_loose", [&"up", &"down"] as Array[StringName], 0, GaisComboDefinition.ModeOverride.LOOSE)
	press([UP, RIGHT])
	assert_eq(cm.get_progress(&"gais_test_loose"), 1, "own LOOSE mode keeps progress")
	assert_eq(cm.get_progress(&"combo_attack"), 0, "global STRICT breaks")


func test_timeout_fails_combo() -> void:
	press([UP])
	var state = cm._states[&"combo_attack"]
	# Pretend the last step was 3 s ago (window 2 s)
	state.last_step_ms -= 3000
	state.first_step_ms -= 3000
	cm._process(0.0)
	assert_eq(cm.get_progress(&"combo_attack"), 0)
	assert_has(failed, &"combo_attack")


func test_per_step_vs_whole_combo_timing() -> void:
	press([UP, UP])
	var state = cm._states[&"combo_attack"]
	state.first_step_ms -= 1500  # first step 1.5 s ago, last step now
	assert_true(cm.get_combo_time_left(&"combo_attack") > 1.9, "per step: window restarts on every step")
	GaisSettings.set_value(GaisSettings.COMBO_TIMING_MODE, GaisComboLibrary.TimingMode.WHOLE_COMBO)
	var left: float = cm.get_combo_time_left(&"combo_attack")
	assert_true(left > 0.4 and left < 0.6, "whole combo: 0.5 s left, got %f" % left)


func test_pause_blocks_input_and_freezes_time() -> void:
	GaisSettings.set_value(GaisSettings.COMBO_TIME_WINDOW, 0.3)
	press([UP])
	var paused_signal: Array = []
	var on_paused := func(p: bool) -> void: paused_signal.append(p)
	cm.paused_changed.connect(on_paused)
	cm.pause_combos()
	assert_true(cm.is_paused())
	assert_false(cm.is_accepting_inputs())
	press([UP])
	assert_eq(cm.get_progress(&"combo_attack"), 1, "input while paused is ignored")
	await tree.create_timer(0.5).timeout
	cm._process(0.0)
	assert_eq(cm.get_progress(&"combo_attack"), 1, "window frozen while paused")
	cm.resume_combos()
	cm.paused_changed.disconnect(on_paused)
	assert_eq(paused_signal, [true, false])
	press([UP, DOWN])
	assert_eq(executed, [&"combo_attack"] as Array[StringName], "combo finishes after resume")


func test_tree_pause_is_followed() -> void:
	GaisSettings.set_value(GaisSettings.COMBO_FOLLOW_TREE_PAUSE, true)
	tree.paused = true
	cm._update_tree_pause()
	assert_true(cm.is_paused())
	tree.paused = false
	cm._update_tree_pause()
	assert_false(cm.is_paused())


func test_inactive_ignores_input() -> void:
	cm.is_active = false
	press([UP])
	assert_eq(cm.get_progress(&"combo_attack"), 0)


func test_reset_all_combos() -> void:
	press([UP, UP])
	cm.reset_all_combos()
	assert_eq(cm.get_progress(&"combo_attack"), 0)
	assert_eq(failed.size(), 0, "silent reset sends no combo_reset")
	press([UP])
	cm.reset_all_combos(true)
	assert_has(failed, &"combo_attack")


func test_global_cooldown_after_fire() -> void:
	GaisSettings.set_value(GaisSettings.COMBO_GLOBAL_COOLDOWN, 1.0)
	press([UP, UP, DOWN])
	press([UP])
	assert_eq(cm.get_progress(&"combo_attack"), 0, "blocked during cooldown")
	assert_false(cm.is_accepting_inputs())


func test_cancel_others_on() -> void:
	add(&"gais_test_www", [&"up", &"up", &"up"] as Array[StringName])
	add(&"gais_test_wwa", [&"up", &"up", &"left"] as Array[StringName])
	press([UP, UP, UP])
	assert_has(executed, &"gais_test_www")
	assert_eq(cm.get_progress(&"gais_test_wwa"), 0, "others reset")


func test_cancel_others_off_keeps_progress() -> void:
	GaisSettings.set_value(GaisSettings.COMBO_CANCEL_OTHERS, false)
	add(&"gais_test_www", [&"up", &"up", &"up"] as Array[StringName])
	add(&"gais_test_wwa", [&"up", &"up", &"left"] as Array[StringName])
	press([UP, UP, UP])
	assert_has(executed, &"gais_test_www")
	assert_eq(cm.get_progress(&"gais_test_wwa"), 2, "W,W,A keeps two steps")
	press([LEFT])
	assert_has(executed, &"gais_test_wwa")


func test_priority_wins_then_length() -> void:
	# Both finish on the same DOWN: longer one wins without priority
	add(&"gais_test_short", [&"up", &"down"] as Array[StringName])
	press([UP, UP, DOWN])
	assert_eq(executed, [&"combo_attack"] as Array[StringName], "longer combo wins")
	executed.clear()
	_clear_cooldowns()
	cm.remove_combo(&"gais_test_short")
	add(&"gais_test_short", [&"up", &"down"] as Array[StringName], 5)
	press([UP, UP, DOWN])
	assert_eq(executed, [&"gais_test_short"] as Array[StringName], "higher priority wins")


func test_disabled_combo_is_skipped() -> void:
	var definition: GaisComboDefinition = add(&"gais_test_disabled", [&"up", &"down"] as Array[StringName])
	definition.enabled = false
	press([UP])
	assert_eq(cm.get_progress(&"gais_test_disabled"), 0)


func test_unknown_action_in_sequence_is_safe() -> void:
	add(&"gais_test_missing", [&"does_not_exist", &"up"] as Array[StringName])
	press([UP, UP, DOWN])
	assert_has(executed, &"combo_attack")


func test_stick_counts_once_per_push() -> void:
	InputMap.add_action(STICK_ACTION, 0.5)
	InputMap.action_add_event(STICK_ACTION, joy_motion(JOY_AXIS_LEFT_Y, -1.0))
	add(&"gais_test_stick", [STICK_ACTION, STICK_ACTION] as Array[StringName])
	cm._axis_state.clear()
	for value: float in [-0.6, -0.7, -0.9, -0.8]:
		cm._handle_event(joy_motion(JOY_AXIS_LEFT_Y, value))
	assert_eq(cm.get_progress(&"gais_test_stick"), 1, "holding the stick is one step")
	# Between half threshold and threshold: still held (hysteresis)
	cm._handle_event(joy_motion(JOY_AXIS_LEFT_Y, -0.4))
	cm._handle_event(joy_motion(JOY_AXIS_LEFT_Y, -0.6))
	assert_eq(cm.get_progress(&"gais_test_stick"), 1, "jitter around the threshold is ignored")
	cm._handle_event(joy_motion(JOY_AXIS_LEFT_Y, -0.1))
	cm._handle_event(joy_motion(JOY_AXIS_LEFT_Y, -0.7))
	assert_has(executed, &"gais_test_stick")


func test_input_source_unhandled_only() -> void:
	GaisSettings.set_value(GaisSettings.COMBO_INPUT_SOURCE, GaisComboLibrary.InputSource.UNHANDLED_ONLY)
	cm._input(key(UP))
	assert_eq(cm.get_progress(&"combo_attack"), 0, "_input ignored")
	cm._unhandled_input(key(UP))
	assert_eq(cm.get_progress(&"combo_attack"), 1, "_unhandled_input used")


func test_input_source_all_input() -> void:
	cm._unhandled_input(key(UP))
	assert_eq(cm.get_progress(&"combo_attack"), 0, "_unhandled_input ignored")
	cm._input(key(UP))
	assert_eq(cm.get_progress(&"combo_attack"), 1, "_input used")


func test_set_and_reset_sequence() -> void:
	var changed: Array = []
	var on_changed := func() -> void: changed.append(true)
	cm.combo_bindings_changed.connect(on_changed)
	cm.set_sequence(&"combo_attack", [&"down", &"", &"down"] as Array[StringName], false)
	assert_eq(cm.get_sequence(&"combo_attack"), [&"down", &"", &"down"] as Array[StringName])
	assert_eq(cm.get_step_count(&"combo_attack"), 2, "empty slots are skipped")
	press([DOWN, DOWN])
	assert_has(executed, &"combo_attack")
	cm.reset_sequence(&"combo_attack", false)
	assert_eq(cm.get_sequence(&"combo_attack"), cm.get_default_sequence(&"combo_attack"))
	cm.combo_bindings_changed.disconnect(on_changed)
	assert_eq(changed.size(), 2)


func test_add_and_remove_combo() -> void:
	add(&"gais_test_added", [&"left", &"right"] as Array[StringName])
	assert_true(cm.has_combo(&"gais_test_added"))
	cm.remove_combo(&"gais_test_added")
	_added.erase(&"gais_test_added")
	assert_false(cm.has_combo(&"gais_test_added"))
	assert_false(cm.get_combo_names().has(&"gais_test_added"))


func test_unknown_combo_queries_are_safe() -> void:
	assert_false(cm.has_combo(&"nope"))
	assert_eq(cm.get_progress(&"nope"), 0)
	assert_eq(cm.get_step_count(&"nope"), 0)
	assert_eq(cm.get_sequence(&"nope"), [] as Array[StringName])
	assert_eq(cm.get_combo_time_left(&"nope"), 0.0)


func test_duplicate_sequences() -> void:
	assert_eq(cm.count_same_sequence(&"combo_attack"), 1, "demo combos are unique")
	assert_eq(cm.get_duplicate_combos(), [] as Array[StringName])
	var definition: GaisComboDefinition = add(&"gais_test_copy", [&"up", &"", &"up", &"down"] as Array[StringName])
	assert_eq(cm.count_same_sequence(&"combo_attack"), 2, "empty slots are ignored when comparing")
	assert_eq(cm.get_duplicate_combos(), [&"combo_attack", &"gais_test_copy"] as Array[StringName])
	definition.enabled = false
	assert_eq(cm.count_same_sequence(&"combo_attack"), 1, "disabled combos do not count")
	assert_eq(cm.count_same_sequence(&"gais_test_copy"), 1)
	assert_eq(cm.count_same_sequence(&"nope"), 0)


func test_final_input_is_consumed_only_when_enabled() -> void:
	GaisSettings.set_value(GaisSettings.COMBO_CONSUME_FINAL_INPUT, false)
	var viewport: Viewport = cm.get_viewport()
	viewport.push_input(key(KEY_F12))  # resets the handled flag (F12 is no combo step)
	press([UP, UP, DOWN])
	assert_has(executed, &"combo_attack")
	assert_false(viewport.is_input_handled(), "setting off -> the event goes on")
	assert_true(GaisSettings.get_default(GaisSettings.COMBO_CONSUME_FINAL_INPUT), "default on")
