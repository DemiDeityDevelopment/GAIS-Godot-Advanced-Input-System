extends GaisTestCase

## Local multiplayer: own key bindings and combos per player (GaisLocalPlayers + GaisComboManager),
## saved in the player's profile, and the rebinding/combo menus with local_player.

const SCRIPT_PATH: String = "res://addons/gais_godot_advanced_input_system/core/local_players.gd"
const ROW_SCENE: String = "res://addons/gais_godot_advanced_input_system/ui/prompts/multi_input_combo_prompt.tscn"
const COMBO_ROW_SCENE: String = "res://addons/gais_godot_advanced_input_system/ui/prompts/combo_edit_prompt.tscn"
const KB: int = GaisLocalPlayer.KEYBOARD
const JUMP: StringName = &"gais_pb_jump"
const COMBO: StringName = &"combo_attack"
const TEST_PROFILE: String = "__gais_test_player"
const AUTO_PREFIX: String = "__gais_test_auto_"

var pm: Node
var _saved_prefix: Variant
var _saved_join: Variant


func before_each() -> void:
	_saved_prefix = GaisSettings.get_value(GaisSettings.PLAYERS_PROFILE_PREFIX)
	_saved_join = GaisSettings.get_value(GaisSettings.PLAYERS_JOIN_ACTION)
	GaisSettings.set_value(GaisSettings.PLAYERS_PROFILE_PREFIX, "")
	InputMap.add_action(JUMP, 0.2)
	InputMap.action_add_event(JUMP, key(KEY_SPACE, false))
	InputMap.action_add_event(JUMP, joy_button(JOY_BUTTON_A, false, -1))
	pm = load(SCRIPT_PATH).new()


func after_each() -> void:
	pm.free()
	var autoload: Node = _autoload()
	if autoload:
		autoload.leave_all()
	if InputMap.has_action(JUMP):
		InputMap.erase_action(JUMP)
	for profile: String in [TEST_PROFILE, AUTO_PREFIX + "1", AUTO_PREFIX + "2"]:
		if GaisProfiles.has_profile(profile):
			GaisProfiles.delete_profile(profile)
	GaisSettings.set_value(GaisSettings.PLAYERS_PROFILE_PREFIX, _saved_prefix)
	GaisSettings.set_value(GaisSettings.PLAYERS_JOIN_ACTION, _saved_join)


func _autoload() -> Node:
	return tree.root.get_node_or_null(^"GaisLocalPlayers")


func test_own_bindings_per_player() -> void:
	pm.join(KB)
	pm.join(0)
	pm.set_action_events(0, JUMP, [key(KEY_K, false)], false)
	assert_true(pm.has_own_events(0, JUMP))
	pm.handle_event(key(KEY_SPACE))
	assert_false(pm.is_action_pressed(0, JUMP), "old key no longer jumps for P1")
	pm.handle_event(key(KEY_K))
	assert_true(pm.is_action_pressed(0, JUMP), "new key jumps")
	pm.handle_event(joy_button(JOY_BUTTON_A, true, 0))
	assert_true(pm.is_action_pressed(1, JUMP), "P2 keeps the InputMap binding")
	assert_eq(InputMap.action_get_events(JUMP).size(), 2, "InputMap untouched")
	pm.reset_action(0, JUMP, false)
	assert_false(pm.has_own_events(0, JUMP))
	assert_eq(pm.get_action_events(0, JUMP).size(), 2, "back to the InputMap events")


func test_unbound_slots_never_match() -> void:
	pm.join(0)
	var dummy := InputEventJoypadButton.new()
	dummy.button_index = JOY_BUTTON_INVALID
	pm.set_action_events(0, JUMP, [dummy], false)
	pm.handle_event(joy_button(JOY_BUTTON_A, true, 0))
	assert_false(pm.is_action_pressed(0, JUMP))


func test_bindings_saved_in_player_profile() -> void:
	pm.join(0)
	assert_true(pm.set_player_profile(0, TEST_PROFILE), "profile created")
	assert_true(GaisProfiles.has_profile(TEST_PROFILE))
	pm.set_action_events(0, JUMP, [joy_button(JOY_BUTTON_Y, false, -1)])
	# A new manager (e.g. next game start) loads the binding from the profile
	var other: Node = load(SCRIPT_PATH).new()
	other.join(3)
	other.set_player_profile(0, TEST_PROFILE)
	var events: Array[InputEvent] = other.get_action_events(0, JUMP)
	assert_eq(events.size(), 1)
	assert_eq((events[0] as InputEventJoypadButton).button_index, JOY_BUTTON_Y)
	other.handle_event(joy_button(JOY_BUTTON_Y, true, 3))
	assert_true(other.is_action_pressed(0, JUMP))
	other.reset_action(0, JUMP)
	assert_eq(GaisPlayerInputSaveData.get_instance(TEST_PROFILE).get_saved_action(JUMP), [], "reset erases the save")
	other.free()


func test_auto_profile_on_join() -> void:
	GaisSettings.set_value(GaisSettings.PLAYERS_PROFILE_PREFIX, AUTO_PREFIX)
	pm.join(KB)
	pm.join(0)
	assert_eq(pm.get_player_profile(0), AUTO_PREFIX + "1")
	assert_eq(pm.get_player_profile(1), AUTO_PREFIX + "2")
	assert_true(GaisProfiles.has_profile(AUTO_PREFIX + "2"))


func test_no_profile_saves_nothing() -> void:
	pm.join(0)
	pm.set_action_events(0, JUMP, [key(KEY_K, false)])
	assert_eq(pm.get_player_profile(0), "")
	assert_true(pm.has_own_events(0, JUMP), "kept in memory")


func test_press_action_is_one_frame_for_one_player() -> void:
	pm.join(KB)
	pm.join(0)
	pm.press_action(1, JUMP)
	assert_true(pm.is_action_just_pressed(1, JUMP))
	assert_false(pm.is_action_pressed(0, JUMP), "only P2")
	await tree.process_frame
	assert_false(pm.is_action_pressed(1, JUMP), "released after one frame")
	assert_true(pm.is_action_just_released(1, JUMP))


func test_event_presses_action_checks_device_and_bindings() -> void:
	pm.join(KB)
	pm.join(0)
	pm.set_action_events(1, JUMP, [joy_button(JOY_BUTTON_X, false, -1)], false)
	assert_true(pm.event_presses_action(1, joy_button(JOY_BUTTON_X, true, 0), JUMP))
	assert_false(pm.event_presses_action(1, joy_button(JOY_BUTTON_A, true, 0), JUMP), "old button")
	assert_false(pm.event_presses_action(1, joy_button(JOY_BUTTON_X, true, 5), JUMP), "other device")
	assert_false(pm.event_presses_action(0, joy_button(JOY_BUTTON_X, true, 0), JUMP), "not P1's device")
	assert_true(pm.event_presses_action(0, key(KEY_SPACE), JUMP))


# --- GaisComboManager per player (uses the autoloads) ---

func _combo_setup() -> Array:
	var lp: Node = _autoload()
	var cm: Node = tree.root.get_node_or_null(^"GaisComboManager")
	if lp == null or cm == null or lp.get_player_count() > 0 or not cm.has_combo(COMBO):
		return []
	cm.start_global_cooldown(0.0)
	lp.join(KB)
	lp.join(0)
	return [lp, cm]


func test_combo_fires_only_for_its_player() -> void:
	var nodes: Array = _combo_setup()
	if nodes.is_empty():
		skip("GaisLocalPlayers/GaisComboManager autoload missing or players already joined")
		return
	var lp: Node = nodes[0]
	var cm: Node = nodes[1]
	assert_true(cm.has_player(0) and cm.has_player(1), "players get combo states")
	var fired: Array = []
	var global_fired: Array = []
	var on_player: Callable = func(p: int, c: StringName) -> void: fired.append([p, c])
	var on_global: Callable = func(c: StringName) -> void: global_fired.append(c)
	cm.player_combo_executed.connect(on_player)
	cm.combo_executed.connect(on_global)
	var steps: Array[StringName] = cm.get_sequence(COMBO, 0)
	for step: StringName in steps:
		var ev: InputEvent = _keyboard_event_for(step)
		if ev == null:
			skip("no keyboard key for step %s" % step)
			cm.player_combo_executed.disconnect(on_player)
			cm.combo_executed.disconnect(on_global)
			return
		cm._handle_event(ev)
	assert_has(fired, [0, COMBO], "P1 fired the combo")
	assert_eq(global_fired.size(), 0, "no single player combo")
	assert_true(lp.is_action_just_pressed(0, COMBO), "combo action pressed for P1")
	assert_false(lp.is_action_just_pressed(1, COMBO), "not for P2")
	assert_true(cm.is_accepting_inputs(-1), "single player context not blocked")
	cm.player_combo_executed.disconnect(on_player)
	cm.combo_executed.disconnect(on_global)
	await tree.process_frame


func test_devices_that_did_not_join_feed_no_combos() -> void:
	var nodes: Array = _combo_setup()
	if nodes.is_empty():
		skip("GaisLocalPlayers/GaisComboManager autoload missing or players already joined")
		return
	var lp: Node = nodes[0]
	var cm: Node = nodes[1]
	lp.leave(0)  # keyboard leaves, only joypad 0 stays
	var fired: Array = []
	var on_any: Callable = func(a: Variant, b: Variant = null) -> void: fired.append([a, b])
	cm.player_combo_executed.connect(on_any)
	cm.combo_executed.connect(on_any)
	for step: StringName in cm.get_sequence(COMBO):
		var ev: InputEvent = _keyboard_event_for(step)
		if ev != null:
			cm._handle_event(ev)
	cm.player_combo_executed.disconnect(on_any)
	cm.combo_executed.disconnect(on_any)
	assert_eq(fired.size(), 0, "keyboard is not a player -> no combo")
	assert_eq(cm.get_progress(COMBO), 0, "single player combo not fed")


func test_combo_sequences_per_player() -> void:
	var nodes: Array = _combo_setup()
	if nodes.is_empty():
		skip("GaisLocalPlayers/GaisComboManager autoload missing or players already joined")
		return
	var cm: Node = nodes[1]
	var global_before: Array[StringName] = cm.get_sequence(COMBO)
	var custom: Array[StringName] = [&"down", &"down"]
	cm.set_sequence(COMBO, custom, false, 1)
	assert_eq(cm.get_sequence(COMBO, 1), custom)
	assert_eq(cm.get_sequence(COMBO, 0), cm.get_default_sequence(COMBO), "P1 unchanged (no profile = library default)")
	assert_eq(cm.get_sequence(COMBO), global_before, "single player unchanged")
	cm.reset_sequence(COMBO, false, 1)
	assert_eq(cm.get_sequence(COMBO, 1), cm.get_default_sequence(COMBO))
	nodes[0].leave(1)
	assert_false(cm.has_player(1), "leaving removes the combo states")


func test_combo_uses_player_bindings() -> void:
	var nodes: Array = _combo_setup()
	if nodes.is_empty():
		skip("GaisLocalPlayers/GaisComboManager autoload missing or players already joined")
		return
	var lp: Node = nodes[0]
	var cm: Node = nodes[1]
	cm.set_sequence(COMBO, [JUMP, JUMP] as Array[StringName], false, 0)
	lp.set_action_events(0, JUMP, [key(KEY_K, false)], false)
	cm._handle_event(key(KEY_SPACE))
	assert_eq(cm.get_progress(COMBO, 0), 0, "old key does not count")
	cm._handle_event(key(KEY_K))
	assert_eq(cm.get_progress(COMBO, 0), 1, "own key counts")
	assert_eq(cm.get_progress(COMBO, 1), 0, "P2 has own progress")
	cm.reset_all_combos(false)


# --- Menus with local_player ---

func test_rebinding_row_edits_player_bindings() -> void:
	var lp: Node = _autoload()
	if lp == null or lp.get_player_count() > 0:
		skip("GaisLocalPlayers autoload missing or players already joined")
		return
	lp.join(KB)
	var row: GaisMultiInputComboPrompt = load(ROW_SCENE).instantiate()
	row.action_name = JUMP
	row.local_player = 0
	row.save_inputs_on_change = false
	tree.root.add_child(row)
	await tree.process_frame
	row._on_slot_remap_requested(key(KEY_K, false), false, 0)
	var events: Array[InputEvent] = lp.get_action_events(0, JUMP)
	var has_k: bool = events.any(func(e: InputEvent) -> bool: return e is InputEventKey and e.physical_keycode == KEY_K)
	assert_true(has_k, "player binding changed")
	assert_eq(InputMap.action_get_events(JUMP).size(), 2, "InputMap untouched")
	var button: GaisPromptKeyButton = row._active_buttons[0]
	assert_eq(button.listen_device, KB, "only the player's device can rebind")
	row.free()


func test_combo_row_edits_player_combo() -> void:
	var nodes: Array = _combo_setup()
	if nodes.is_empty():
		skip("GaisLocalPlayers/GaisComboManager autoload missing or players already joined")
		return
	var cm: Node = nodes[1]
	var row: GaisComboEditPrompt = load(COMBO_ROW_SCENE).instantiate()
	row.combo_action_name = COMBO
	row.local_player = 1
	row.save_inputs_on_change = false
	tree.root.add_child(row)
	await tree.process_frame
	var global_before: Array[StringName] = cm.get_sequence(COMBO)
	row._apply_changes_to_manager([&"left", &"right"] as Array[StringName])
	assert_eq(cm.get_sequence(COMBO, 1), [&"left", &"right"] as Array[StringName])
	assert_eq(cm.get_sequence(COMBO), global_before, "single player unchanged")
	row.free()


## A keyboard key bound to the action in the InputMap (null if none)
func _keyboard_event_for(action: StringName) -> InputEvent:
	for ev: InputEvent in InputMap.action_get_events(action):
		if ev is InputEventKey:
			var code: Key = ev.physical_keycode if ev.physical_keycode != KEY_NONE else ev.keycode
			return key(code)
	return null


func test_demo_pause_menus_per_player() -> void:
	var lp: Node = _autoload()
	if lp == null or lp.get_player_count() > 0:
		skip("GaisLocalPlayers autoload missing or players already joined")
		return
	var demo: Node = load("res://addons/gais_godot_advanced_input_system/demo/split_screen_demo.tscn").instantiate()
	tree.root.add_child(demo)
	await tree.process_frame
	lp.join(KB)
	lp.join(0)
	demo._open_menu(0)
	demo._open_menu(1)
	for i: int in 4:
		await tree.process_frame
	assert_true(demo.is_paused(), "game paused")
	assert_eq(demo._menus.size(), 2, "both players have a menu")
	assert_eq(demo._menus[1].get_viewport(), demo._split.get_player_viewport(1), "menu lives in the player's own view")
	var rows: Array[Node] = demo._menus[0].find_children("*", "GaisMultiInputComboPrompt", true, false)
	assert_eq(rows.size(), 4, "4 move actions")
	assert_true(rows.all(func(r: Node) -> bool: return r.local_player == 0), "rows edit player 1")
	assert_eq(demo._menus[1].find_children("*", "GaisComboEditPrompt", true, false).size(), 3, "three combos (attack, magic, block)")
	var cursor: GaisLocalPlayerFocus = demo._menus[1].get_node("Focus")
	assert_true(cursor.is_virtual(), "own focus with 2 players")
	assert_true(cursor.get_focused() is GaisPromptMainButton, "starts on the first row")
	# Each column is a closed loop: up from the first move row reaches the last move row
	var first: Control = cursor.get_focused()
	var up: Control = first.get_node_or_null(first.focus_neighbor_top)
	assert_eq(up, demo._menu_grid[1][0][0].get_rows().back().main_button, "up from the first row is the last move row")
	demo._close_menu(0)
	assert_true(demo.is_paused(), "still paused while P2's menu is open")
	demo._close_menu(1)
	assert_false(demo.is_paused(), "resumed")
	demo.queue_free()
	await tree.process_frame


func test_demo_esc_pause_with_two_players() -> void:
	var lp: Node = _autoload()
	if lp == null or lp.get_player_count() > 0:
		skip("GaisLocalPlayers autoload missing or players already joined")
		return
	var demo: Node = load("res://addons/gais_godot_advanced_input_system/demo/split_screen_demo.tscn").instantiate()
	tree.root.add_child(demo)
	await tree.process_frame
	lp.join(KB)
	lp.join(0)
	for i: int in 3:
		await tree.process_frame
	# The Esc press that opens the menu must not close it again through the new cursor (ui_cancel)
	Input.parse_input_event(key(KEY_ESCAPE, true))
	await tree.process_frame
	Input.parse_input_event(key(KEY_ESCAPE, false))
	for i: int in 3:
		await tree.process_frame
	assert_eq(demo._menus.keys(), [0], "Esc opens P1's menu with 2 players")
	assert_true(demo.is_paused(), "paused")
	demo._close_menu(0)
	demo.queue_free()
	await tree.process_frame


func test_main_button_lights_only_for_own_player() -> void:
	var lp: Node = _autoload()
	if lp == null or lp.get_player_count() > 0:
		skip("GaisLocalPlayers autoload missing or players already joined")
		return
	lp.join(KB)
	lp.join(0)
	var own := GaisPromptMainButton.new()
	own.action_name = JUMP
	own.local_player = 1
	var other := GaisPromptMainButton.new()
	other.action_name = JUMP
	other.local_player = 0
	tree.root.add_child(own)
	tree.root.add_child(other)
	await tree.process_frame
	lp.handle_event(key(KEY_SPACE, true))
	own._process(0.0)
	other._process(0.0)
	assert_false(own._is_currently_pressed, "P1's key does not light up P2's button")
	assert_true(other._is_currently_pressed, "P1's own button lights up")
	lp.handle_event(key(KEY_SPACE, false))
	own.free()
	other.free()


func test_demo_leave_button_logs_out_one_player() -> void:
	var lp: Node = _autoload()
	if lp == null or lp.get_player_count() > 0:
		skip("GaisLocalPlayers autoload missing or players already joined")
		return
	var demo: Node = load("res://addons/gais_godot_advanced_input_system/demo/split_screen_demo.tscn").instantiate()
	tree.root.add_child(demo)
	await tree.process_frame
	lp.join(KB)
	lp.join(0)
	demo._open_menu(1)
	for i: int in 3:
		await tree.process_frame
	var leave: Button = null
	for button: Node in demo._menus[1].find_children("*", "Button", true, false):
		if button is Button and button.text.begins_with("Leave game"):
			leave = button
	assert_true(leave != null, "menu has a leave button")
	if leave:
		leave.pressed.emit()
		await tree.process_frame
		await tree.process_frame
	assert_false(lp.has_player(1), "P2 left")
	assert_true(lp.has_player(0), "P1 still plays")
	assert_true(demo._menus.is_empty(), "P2's menu closed")
	assert_false(demo.is_paused(), "game continues")
	demo.queue_free()
	await tree.process_frame


func test_demo_combo_works_in_pause_menu() -> void:
	var lp: Node = _autoload()
	if lp == null or lp.get_player_count() > 0 or not InputMap.has_action(COMBO):
		skip("GaisLocalPlayers autoload missing, players already joined or no combo action")
		return
	var demo: Node = load("res://addons/gais_godot_advanced_input_system/demo/split_screen_demo.tscn").instantiate()
	tree.root.add_child(demo)
	await tree.process_frame
	lp.join(KB)
	lp.join(0)
	demo._open_menu(0)
	for i: int in 3:
		await tree.process_frame
	assert_false(GaisComboManager.is_paused(), "combos keep running in the pause menu")
	var hud: GaisComboHUD = demo._menus[0].find_children("*", "GaisComboHUD", true, false)[0]
	assert_eq(hud.local_player, 0, "combo row HUD follows P1")
	demo._close_menu(0)
	demo.queue_free()
	await tree.process_frame


func test_combo_hud_shows_only_own_player() -> void:
	var hud := GaisComboHUD.new()
	hud.local_player = 1
	tree.root.add_child(hud)
	hud.target_combo_action = COMBO
	hud._on_player_progress_updated(0, COMBO, 2, 3)
	hud._on_global_progress_updated(COMBO, 2, 3)
	assert_eq(hud._current_step, 0, "other player / global progress ignored")
	hud._on_player_progress_updated(1, COMBO, 2, 3)
	assert_eq(hud._current_step, 2, "own progress shown")
	hud.free()


func test_duplicate_marker_clears_after_reset_per_player() -> void:
	var lp: Node = _autoload()
	if lp == null or lp.get_player_count() > 0:
		skip("GaisLocalPlayers autoload missing or players already joined")
		return
	var demo: Node = load("res://addons/gais_godot_advanced_input_system/demo/split_screen_demo.tscn").instantiate()
	tree.root.add_child(demo)
	await tree.process_frame
	lp.join(KB)
	lp.join(1)
	demo._open_menu(0)
	for i: int in 4:
		await tree.process_frame
	var rows: Array[Node] = demo._menus[0].find_children("*", "GaisMultiInputComboPrompt", true, false)
	var up_row: Node = null
	var down_key: Key = KEY_NONE
	for row: Node in rows:
		if row.action_name == &"up":
			up_row = row
		if row.action_name == &"down":
			var down_events: Array = lp.get_action_events(0, &"down")
			for ev: InputEvent in down_events:
				if ev is InputEventKey and down_key == KEY_NONE:
					down_key = ev.physical_keycode if ev.physical_keycode != KEY_NONE else ev.keycode
	if up_row == null or down_key == KEY_NONE:
		skip("demo has no keyboard up/down rows")
		demo.queue_free()
		return
	var marked := func() -> int:
		var count: int = 0
		for btn: Node in tree.get_nodes_in_group(GaisMultiInputComboPrompt.GRP_KEY_BUTTONS):
			if btn is GaisPromptKeyButton and not btn.is_queued_for_deletion() and btn.get_overlap_count() > 1:
				count += 1
		return count
	var before: int = marked.call()
	up_row._on_slot_remap_requested(key(down_key, true), false, 0)
	for i: int in 3:
		await tree.process_frame
	assert_true(marked.call() > before, "up = down key is marked")
	up_row._on_reset_all_requested()
	for i: int in 3:
		await tree.process_frame
	assert_eq(marked.call(), before, "marker gone after reset")
	lp.reset_all_actions(0, false)
	demo._close_menu(0)
	demo.queue_free()
	await tree.process_frame


func test_demo_quit_button_follows_admin() -> void:
	var lp: Node = _autoload()
	if lp == null or lp.get_player_count() > 0:
		skip("GaisLocalPlayers autoload missing or players already joined")
		return
	var demo: Node = load("res://addons/gais_godot_advanced_input_system/demo/split_screen_demo.tscn").instantiate()
	tree.root.add_child(demo)
	await tree.process_frame
	lp.join(KB)
	lp.join(0)
	demo._open_menu(1)
	for i: int in 3:
		await tree.process_frame
	var quit: Button = demo._quit_buttons[1]
	assert_false(quit.visible, "P2 is not admin")
	lp.leave(0)
	await tree.process_frame
	assert_true(quit.visible, "P2 becomes admin after P1 left")
	assert_true(lp.has_player(1), "P2 stays player 2")
	# Quit is part of the closed focus loop now
	var back: Control = quit.get_node_or_null(quit.focus_neighbor_bottom)
	assert_true(back is Button and back.text.begins_with("Back"), "quit -> back")
	var views: Array[SubViewportContainer] = demo._split.get_views()
	assert_eq([views[0].visible, views[1].visible], [false, true], "P1's view is gone")
	demo._close_menu(1)
	demo.queue_free()
	await tree.process_frame


func test_player_number_on_prompts() -> void:
	var row: Node = load(ROW_SCENE).instantiate()
	assert_eq(row.player_number, 0, "default: single player")
	assert_eq(row.local_player, -1, "single player index")
	row.player_number = 1
	assert_eq(row.local_player, 0, "player 1 = GaisLocalPlayers index 0")
	row.local_player = 2
	assert_eq(row.player_number, 3)
	row.free()


func test_opening_menu_saves_nothing_and_reset_erases() -> void:
	var lp: Node = _autoload()
	if lp == null or lp.get_player_count() > 0:
		skip("GaisLocalPlayers autoload missing or players already joined")
		return
	# Project defaults of the test action (what "reset" goes back to)
	var setting: String = "input/" + String(JUMP)
	ProjectSettings.set_setting(setting, {"deadzone": 0.2, "events": InputMap.action_get_events(JUMP)})
	lp.join(KB)
	var row: GaisMultiInputComboPrompt = load(ROW_SCENE).instantiate()
	row.action_name = JUMP
	row.local_player = 0
	row.min_inputs_to_show = 3
	tree.root.add_child(row)
	await tree.process_frame
	assert_eq(row._active_buttons.size(), 3, "empty slots are shown")
	assert_false(lp.has_own_events(0, JUMP), "opening the menu saves nothing")
	row._on_slot_remap_requested(key(KEY_K, false), false, 2)
	assert_true(lp.has_own_events(0, JUMP), "binding an empty slot works")
	row._on_reset_all_requested()
	assert_false(lp.has_own_events(0, JUMP), "reset deletes the entry instead of saving the defaults")
	row.free()
	ProjectSettings.set_setting(setting, null)
