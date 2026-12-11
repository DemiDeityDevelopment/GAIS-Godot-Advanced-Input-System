extends GaisTestCase

## Split screen demo (pause menus, columns, focus links, mouse, joining, disconnects).
## The file name stays (renaming would leave the old file on existing copies).

var demo: Control
var lp: Node


func before_each() -> void:
	lp = tree.root.get_node("GaisLocalPlayers")
	for p: int in lp.get_player_indices():
		lp.leave(p)
	tree.root.size = Vector2i(1280, 720)
	demo = load("res://addons/gais_godot_advanced_input_system/demo/split_screen_demo.gd").new()
	tree.root.add_child(demo)
	demo.set_deferred(&"size", Vector2(1280, 720))
	await tree.process_frame


func after_each() -> void:
	demo.queue_free()
	for p: int in lp.get_player_indices():
		lp.leave(p)
	await tree.process_frame


## Left click in the middle of a control (positions through the player's SubViewportContainer)
func _click(control: Control) -> void:
	var inside: Vector2 = control.get_global_transform_with_canvas() * (control.size / 2.0)
	var container: SubViewportContainer = control.get_viewport().get_parent()
	var screen: Vector2 = container.get_global_transform_with_canvas() * inside
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		event.pressed = pressed
		event.position = screen
		event.global_position = screen
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await tree.process_frame
		await tree.process_frame


func _open(player: int) -> void:
	demo._open_menu(player)
	for i: int in 6:
		await tree.process_frame


## The menu's Back button, scrolled into view (the menu is taller than the view)
func _back_button(player: int) -> Button:
	var back: Button = demo._menu_columns[player].back()
	var scroll: Node = back.get_parent()
	while not scroll is ScrollContainer:
		scroll = scroll.get_parent()
	scroll.ensure_control_visible(back)
	return back


func test_keyboard_player_clicks_own_menu() -> void:
	var keyboard: int = lp.join(GaisLocalPlayer.KEYBOARD)
	lp.join(3)  # second player -> virtual focus is active
	await _open(keyboard)
	var back: Button = _back_button(keyboard)
	await tree.process_frame
	var pressed := [false]
	back.pressed.connect(func() -> void: pressed[0] = true)
	await _click(back)
	assert_true(pressed[0], "left click presses the button of the keyboard player")


func test_click_into_controller_menu_is_blocked() -> void:
	lp.join(GaisLocalPlayer.KEYBOARD)
	var pad: int = lp.join(3)
	await _open(pad)
	var back: Button = _back_button(pad)
	await tree.process_frame
	var pressed := [false]
	back.pressed.connect(func() -> void: pressed[0] = true)
	await _click(back)
	assert_false(pressed[0], "the mouse can't press buttons in a controller player's menu")


func test_menu_has_all_three_combos() -> void:
	var keyboard: int = lp.join(GaisLocalPlayer.KEYBOARD)
	await _open(keyboard)
	var rows: Array = demo._menu_columns[keyboard].filter(func(item: Node) -> bool: return item is GaisComboEditPrompt)
	assert_eq(rows.size(), 3, "combo_attack, combo_magic, combo_block")



func test_joining_stays_on_while_a_menu_is_open() -> void:
	var keyboard: int = lp.join(GaisLocalPlayer.KEYBOARD)
	lp.join(3)
	await _open(keyboard)
	assert_true(lp.is_joining(), "other players can still join")
	assert_ne(lp.join(4), GaisLocalPlayers.NO_PLAYER, "a third player joins while P1's menu is open")


func test_reset_all_button_restores_defaults() -> void:
	var keyboard: int = lp.join(GaisLocalPlayer.KEYBOARD)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_F9
	lp.set_action_events(keyboard, &"up", [key] as Array[InputEvent])
	var cm: Node = tree.root.get_node("GaisComboManager")
	var default_sequence: Array = cm.get_default_sequence(&"combo_magic")
	cm.set_sequence(&"combo_magic", [&"left", &"left"] as Array[StringName], true, keyboard)
	# Open the menu after the changes, so the rows show them before the reset
	await _open(keyboard)
	var reset: Button = demo._menu_columns[keyboard].filter(
		func(item: Node) -> bool: return item is Button and item.text == "Reset all bindings")[0]
	reset.pressed.emit()
	assert_false(lp.get_action_events(keyboard, &"up").any(
		func(e: InputEvent) -> bool: return e is InputEventKey and e.physical_keycode == KEY_F9), "key binding back to default")
	assert_eq(Array(cm.get_sequence(&"combo_magic", keyboard)), Array(default_sequence), "combo back to default")
	var prompt: Node = _find_combo_prompt(demo, &"combo_magic", keyboard)
	assert_true(prompt != null, "combo_magic prompt found")
	if prompt != null:
		var shown: Array = []
		for btn: Node in prompt._active_dropdowns:
			if is_instance_valid(btn) and not btn.is_queued_for_deletion():
				shown.append(btn._current_action)
		assert_eq(shown.filter(func(a: StringName) -> bool: return a != &""), Array(default_sequence), "step buttons show the default again")


func _find_combo_prompt(root: Node, combo: StringName, player: int) -> Node:
	for node: Node in root.find_children("*", "", true, false):
		if node is GaisComboEditPrompt and node.combo_action_name == combo and node.local_player == player:
			return node
	return null


func test_only_the_pausing_player_stands_still() -> void:
	var keyboard: int = lp.join(GaisLocalPlayer.KEYBOARD)
	var pad: int = lp.join(3)
	await _open(keyboard)
	assert_true(demo.is_paused(keyboard), "P1 paused")
	assert_false(demo.is_paused(pad), "P2 not paused")
	var p1_start: Vector2 = demo._bodies[keyboard].position
	var p2_start: Vector2 = demo._bodies[pad].position
	lp.handle_event(key(KEY_D, true))
	lp.handle_event(joy_button(JOY_BUTTON_DPAD_RIGHT, true, 3))
	for i: int in 5:
		await tree.process_frame
	demo._process(0.1)
	lp.handle_event(key(KEY_D, false))
	lp.handle_event(joy_button(JOY_BUTTON_DPAD_RIGHT, false, 3))
	assert_eq(demo._bodies[keyboard].position, p1_start, "P1 stands still while their menu is open")
	assert_true(demo._bodies[pad].position.x > p2_start.x, "P2 keeps moving")


func test_menu_has_move_and_combo_columns() -> void:
	var keyboard: int = lp.join(GaisLocalPlayer.KEYBOARD)
	await _open(keyboard)
	var column: Array = demo._menu_columns[keyboard]
	var move_rows: Array = column.filter(func(item: Node) -> bool: return item is GaisMultiInputComboPrompt)
	var combo_rows: Array = column.filter(func(item: Node) -> bool: return item is GaisComboEditPrompt)
	var reset: Button = column.filter(func(item: Node) -> bool: return item is Button and item.text == "Reset all bindings")[0]
	assert_eq(move_rows.size(), 4, "4 move rows")
	var move_col: Control = move_rows[0].get_parent().get_parent()
	var combo_col: Control = combo_rows[0].get_parent().get_parent()
	assert_true(move_col.get_parent() is HFlowContainer and move_col.get_parent() == combo_col.get_parent(), "two columns side by side")
	assert_ne(move_col, combo_col, "moves and combos in different columns")
	assert_eq(reset.get_parent(), combo_col, "reset button below the combos")
	assert_true(combo_col.global_position.x > move_col.global_position.x, "combos right of the moves")


func test_mouse_option_list_is_only_for_its_player() -> void:
	var keyboard: int = lp.join(GaisLocalPlayer.KEYBOARD)
	lp.join(3)
	await _open(keyboard)
	var menu: CanvasLayer = demo._menus[keyboard]
	var option: OptionButton = menu.find_children("*", "GaisComboStepOptionButton", true, false)[0]
	var scroll: ScrollContainer = menu.find_children("*", "ScrollContainer", true, false)[0]
	scroll.ensure_control_visible(option)
	await tree.process_frame
	var cursor: GaisLocalPlayerFocus = menu.get_node("Focus")
	await _click(option)
	assert_true(cursor.is_list_open(), "click opens the player's own list")
	assert_false(option.get_popup().visible, "not the real popup (other devices could use it)")
	var index: int = cursor._list_index
	lp.handle_event(joy_button(JOY_BUTTON_DPAD_DOWN, true, 3))
	for i: int in 3:
		await tree.process_frame
	lp.handle_event(joy_button(JOY_BUTTON_DPAD_DOWN, false, 3))
	assert_eq(cursor._list_index, index, "P2's controller doesn't move P1's list")
	var pick: int = (index + 1) % cursor._list_items.size()
	var item: int = cursor._list_items[pick]
	await _click(cursor._list_rows[pick])
	assert_false(cursor.is_list_open(), "list closed after the pick")
	assert_eq(option.selected, item, "clicked item selected")


func test_controller_that_did_not_join_cannot_use_the_menu() -> void:
	var keyboard: int = lp.join(GaisLocalPlayer.KEYBOARD)
	await _open(keyboard)
	var cursor: GaisLocalPlayerFocus = demo._menus[keyboard].get_node("Focus")
	assert_true(cursor.is_virtual(), "own focus also with one player")
	var start: Control = cursor.get_focused()
	for pressed: bool in [true, false]:
		Input.parse_input_event(joy_button(JOY_BUTTON_DPAD_DOWN, pressed, 5))
		Input.flush_buffered_events()
		await tree.process_frame
		await tree.process_frame
	assert_eq(cursor.get_focused(), start, "a controller without player doesn't move P1's focus")
	var focus_owner: Control = cursor.get_viewport().gui_get_focus_owner()
	assert_true(focus_owner == null or focus_owner.has_meta(GaisLocalPlayerFocus.DUMMY_META), "real focus stays on the dummy")


func test_real_popup_closes_when_a_second_player_joins() -> void:
	var keyboard: int = lp.join(GaisLocalPlayer.KEYBOARD)
	var menu := VBoxContainer.new()
	menu.size = Vector2(300, 200)
	var option := OptionButton.new()
	option.add_item("a")
	option.add_item("b")
	menu.add_child(option)
	demo.add_child(menu)
	var cursor := GaisLocalPlayerFocus.new()
	cursor.player = keyboard
	cursor.menu_root = menu
	demo.add_child(cursor)
	await tree.process_frame
	assert_false(cursor.is_virtual(), "one player: normal focus")
	option.show_popup()
	await tree.process_frame
	assert_true(option.get_popup().visible, "real popup open")
	option.get_popup().set_focused_item(1)
	lp.join(3)
	for i: int in 3:
		await tree.process_frame
	assert_true(cursor.is_virtual(), "second player -> own focus")
	assert_false(option.get_popup().visible, "real popup closed (it would take input from every device)")
	assert_true(cursor.is_list_open(), "the own list opens instead")
	assert_eq(cursor.get_focused(), option, "focus stays on the option button")
	assert_eq(cursor._list_items[cursor._list_index], 1, "the item highlighted in the popup stays highlighted")


func test_reopened_menu_marks_no_duplicates() -> void:
	var keyboard: int = lp.join(GaisLocalPlayer.KEYBOARD)
	await _open(keyboard)
	demo._close_menu(keyboard)
	await _open(keyboard)  # the old menu is only queued for deletion in this frame
	var marked: Array = demo._menus[keyboard].find_children("*", "GaisPromptKeyButton", true, false).filter(
		func(button: Node) -> bool: return button.is_visible_in_tree() and GaisDuplicateMarker.is_marked(button))
	assert_eq(marked.size(), 0, "W/A/S/D are not counted twice because of the closed menu")


func test_keyboard_player_clicks_while_controller_menu_is_open() -> void:
	var keyboard: int = lp.join(GaisLocalPlayer.KEYBOARD)
	var pad: int = lp.join(3)
	await _open(keyboard)
	await _open(pad)
	var reset: Button = demo._menu_columns[keyboard].filter(
		func(item: Node) -> bool: return item is Button and item.text == "Reset all bindings")[0]
	var scroll: Node = reset.get_parent()
	while not scroll is ScrollContainer:
		scroll = scroll.get_parent()
	scroll.ensure_control_visible(reset)
	await tree.process_frame
	var pressed := [false]
	reset.pressed.connect(func() -> void: pressed[0] = true)
	await _click(reset)
	assert_true(pressed[0], "the other menu's focus dummy does not steal the click (one focus per window)")


func test_open_list_follows_option_when_views_change() -> void:
	var keyboard: int = lp.join(GaisLocalPlayer.KEYBOARD)
	var pad: int = lp.join(3)
	await _open(keyboard)
	var menu: CanvasLayer = demo._menus[keyboard]
	var cursor: GaisLocalPlayerFocus = menu.get_node("Focus")
	var option: OptionButton = menu.find_children("*", "GaisComboStepOptionButton", true, false)[0]
	cursor.focus(option)
	cursor._activate()
	for i: int in 3:
		await tree.process_frame
	var before: Rect2 = option.get_global_rect()
	lp.leave(pad)  # P1's view gets bigger, the menu lays out again
	for i: int in 6:
		await tree.process_frame
	var after: Rect2 = option.get_global_rect()
	assert_ne(after.position, before.position, "the option button moved")
	assert_true(cursor.is_list_open(), "list still open")
	var area: Rect2 = option.get_viewport_rect()
	var expected_x: float = clampf(after.position.x, area.position.x, maxf(area.position.x, area.end.x - cursor._list.size.x))
	assert_true(absf(cursor._list.global_position.x - expected_x) < 1.0, "list moved along (x)")
	var below: bool = absf(cursor._list.global_position.y - (after.end.y + 2.0)) < 1.0
	var above: bool = absf(cursor._list.global_position.y + cursor._list.size.y - (after.position.y - 2.0)) < 1.0
	assert_true(below or above, "list directly below or above the option button")


func _neighbor(control: Control, side: Side) -> Control:
	return control.get_node_or_null(control.get_focus_neighbor(side)) as Control


func test_menu_columns_and_side_neighbors() -> void:
	var keyboard: int = lp.join(GaisLocalPlayer.KEYBOARD)
	await _open(keyboard)
	var grid: Array = demo._menu_grid[keyboard]
	assert_true(grid[0][0] is GaisInputPromptList and grid[1][0] is GaisComboEditList, "the demo links whole lists")
	var moves: Array = grid[0][0].get_rows()
	var combos: Array = grid[1][0].get_rows() + [grid[1][1]]
	var options: Array = grid[2].filter(func(item: Control) -> bool: return item.visible)
	assert_eq(moves.size(), 4, "column 1: 4 move rows")
	assert_eq(combos.size(), 4, "column 2: 3 combos + reset")
	assert_true(options[0] is CheckButton and options.back().text.begins_with("Back"), "column 3: invert ... back")
	assert_true(options[0].get_parent() != combos[3].get_parent(), "options in an own column")
	var move_main: Control = moves[0].main_button
	var combo_main: Control = combos[0].main_button
	assert_eq(_neighbor(move_main, SIDE_RIGHT), combo_main, "move row -> right -> combo row")
	assert_eq(_neighbor(move_main, SIDE_LEFT), options[0], "move row -> left -> options (loop)")
	var keys: Array = moves[0]._active_buttons
	assert_eq(_neighbor(keys.back(), SIDE_RIGHT), combo_main, "last key slot -> right -> combo row")
	assert_eq(_neighbor(keys[0], SIDE_LEFT), options[0], "first key slot -> left -> options")
	var steps: Array = combos[0]._active_dropdowns
	assert_eq(_neighbor(steps[0], SIDE_LEFT), move_main, "first combo step -> left -> move row")
	assert_eq(_neighbor(steps.back(), SIDE_RIGHT), options[0], "last combo step -> right -> options")
	assert_eq(_neighbor(steps[0], SIDE_RIGHT), steps[1], "inside the row left/right still moves step by step")
	assert_eq(_neighbor(combos[3], SIDE_RIGHT), options[3], "reset -> right -> same height in options")
	assert_eq(_neighbor(combos[3], SIDE_LEFT), moves[3].main_button, "reset -> left -> last move row")
	assert_eq(_neighbor(options.back(), SIDE_LEFT), combos[3], "back -> left -> last combo entry (shorter column)")
	assert_eq(_neighbor(options.back(), SIDE_RIGHT), moves[3].main_button, "back -> right -> move column (loop)")
	assert_eq(_neighbor(options[0], SIDE_TOP), options.back(), "options column is a closed loop")


func test_lists_report_their_rows() -> void:
	var keyboard: int = lp.join(GaisLocalPlayer.KEYBOARD)
	await _open(keyboard)
	var key_list: GaisInputPromptList = demo._menu_grid[keyboard][0][0]
	assert_true(key_list.is_built(), "rows built")
	assert_eq(key_list.get_rows().size(), 4, "get_rows() gives the 4 move rows")
	assert_true(key_list.get_rows().all(func(row: Node) -> bool: return row.loop_keys == false), "loop_row_buttons passed to every row")
	var buttons: Array = demo._menu_grid[keyboard][2]
	assert_true(buttons.all(func(b: Control) -> bool: return b.custom_minimum_size.y >= 40), "buttons get room (not squeezed)")


func test_disconnected_controller_opens_pause_menu() -> void:
	lp.join(GaisLocalPlayer.KEYBOARD)
	var pad: int = lp.join(3)
	lp.get_player(pad).connected = true  # headless: no real controller
	lp._on_joy_connection_changed(3, false)
	for i: int in 6:
		await tree.process_frame
	assert_true(demo.is_paused(pad), "the player's pause menu opens (their figure stops)")
	var label: Label = demo._device_labels[pad]
	assert_true(label.visible and label.text != "", "menu says the controller is disconnected")
	lp._on_joy_connection_changed(3, true)
	await tree.process_frame
	assert_false(label.visible, "note gone after reconnecting")
	assert_true(demo.is_paused(pad), "menu stays open until the player closes it")


func test_focus_frame_follows_the_mouse() -> void:
	var keyboard: int = lp.join(GaisLocalPlayer.KEYBOARD)
	lp.join(3)
	await _open(keyboard)
	var cursor: GaisLocalPlayerFocus = demo._menus[keyboard].get_node("Focus")
	var target: Button = demo._menu_columns[keyboard].filter(
		func(item: Node) -> bool: return item is Button and item.text == "Reset all bindings")[0]
	var scroll: Node = target.get_parent()
	while not scroll is ScrollContainer:
		scroll = scroll.get_parent()
	scroll.ensure_control_visible(target)
	await tree.process_frame
	assert_ne(cursor.get_focused(), target, "starts somewhere else")
	var inside: Vector2 = target.get_global_transform_with_canvas() * (target.size / 2.0)
	var container: SubViewportContainer = target.get_viewport().get_parent()
	var motion := InputEventMouseMotion.new()
	motion.position = container.get_global_transform_with_canvas() * inside
	motion.global_position = motion.position
	Input.parse_input_event(motion)
	Input.flush_buffered_events()
	await tree.process_frame
	await tree.process_frame
	assert_eq(cursor.get_focused(), target, "the frame jumps to the button under the mouse")


func test_info_text_hides_over_an_open_menu() -> void:
	var keyboard: int = lp.join(GaisLocalPlayer.KEYBOARD)
	await tree.process_frame
	assert_true(demo._info.visible, "info visible while playing")
	await _open(keyboard)
	assert_false(demo._info.visible, "info hidden: it would cover P1's menu title")
	demo._close_menu(keyboard)
	await tree.process_frame
	assert_true(demo._info.visible, "info back after closing")
