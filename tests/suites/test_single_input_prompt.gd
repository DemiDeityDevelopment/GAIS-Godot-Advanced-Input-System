extends GaisTestCase

## GaisSingleInputPrompt: follows profile switches.

const ACTION: StringName = &"gais_sip_jump"


func test_refreshes_on_profile_change() -> void:
	var input_loader: Node = tree.root.get_node_or_null(^"GaisInputLoader")
	if input_loader == null:
		skip("GaisInputLoader autoload missing")
		return
	InputMap.add_action(ACTION)
	InputMap.action_add_event(ACTION, key(KEY_SPACE))
	var holder := Control.new()
	var target := TextureRect.new()
	holder.add_child(target)
	var prompt := GaisSingleInputPrompt.new()
	prompt.target_control = target
	prompt.input_action = ACTION
	holder.add_child(prompt)
	tree.root.add_child(holder)
	await tree.process_frame
	assert_true(input_loader.profile_changed.is_connected(prompt._on_profile_changed), "listens to profile_changed")
	var before: InputEvent = prompt._current_displayed_event
	InputMap.action_erase_events(ACTION)
	InputMap.action_add_event(ACTION, key(KEY_ENTER))
	input_loader.profile_changed.emit("__gais_test")
	var after: InputEvent = prompt._current_displayed_event
	holder.free()
	InputMap.erase_action(ACTION)
	assert_true(before != null and after != null, "shows a binding")
	if before != null and after != null:
		assert_eq((after as InputEventKey).physical_keycode, KEY_ENTER, "new binding shown")


func test_player_number_shows_the_players_binding() -> void:
	var lp: Node = tree.root.get_node_or_null(^"GaisLocalPlayers")
	if lp == null or lp.get_player_count() > 0:
		skip("GaisLocalPlayers autoload missing or players already joined")
		return
	InputMap.add_action(ACTION)
	InputMap.action_add_event(ACTION, key(KEY_SPACE))
	InputMap.action_add_event(ACTION, joy_button(JOY_BUTTON_A, true, -1))
	lp.join(GaisLocalPlayer.KEYBOARD)
	lp.join(0)
	var holder := Control.new()
	var target := TextureRect.new()
	holder.add_child(target)
	var prompt := GaisSingleInputPrompt.new()
	prompt.target_control = target
	prompt.input_action = ACTION
	prompt.player_number = 2
	holder.add_child(prompt)
	tree.root.add_child(holder)
	await tree.process_frame
	var shown_p2: InputEvent = prompt._current_displayed_event
	prompt.player_number = 1
	prompt.update_visual()
	var shown_p1: InputEvent = prompt._current_displayed_event
	lp.handle_event(joy_button(JOY_BUTTON_A, true, 0))
	var p2_press_seen_by_p1: bool = prompt._check_if_pressed(shown_p1) if shown_p1 != null else false
	lp.handle_event(joy_button(JOY_BUTTON_A, false, 0))
	holder.free()
	lp.leave_all()
	InputMap.erase_action(ACTION)
	assert_true(shown_p2 is InputEventJoypadButton, "P2 (joypad) sees the button")
	assert_true(shown_p1 is InputEventKey, "P1 (keyboard) sees the key")
	assert_false(p2_press_seen_by_p1, "P2's button does not light P1's prompt")
