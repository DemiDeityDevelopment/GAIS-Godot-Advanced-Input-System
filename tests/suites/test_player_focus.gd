extends GaisTestCase

## GaisLocalPlayerFocus: own menu focus per local player (virtual focus + highlight).

const KB: int = GaisLocalPlayer.KEYBOARD

var lp: Node
var root: Control
var buttons: Array[Button] = []
var _saved_prefix: Variant


func before_each() -> void:
	lp = tree.root.get_node_or_null(^"GaisLocalPlayers")
	_saved_prefix = GaisSettings.get_value(GaisSettings.PLAYERS_PROFILE_PREFIX)
	GaisSettings.set_value(GaisSettings.PLAYERS_PROFILE_PREFIX, "")
	root = VBoxContainer.new()
	tree.root.add_child(root)
	buttons.clear()
	for i: int in 3:
		var button := Button.new()
		button.text = "B%d" % i
		root.add_child(button)
		buttons.append(button)
	GaisLocalPlayerFocus.link_column(buttons)


func after_each() -> void:
	root.free()
	if lp:
		lp.leave_all()
	GaisSettings.set_value(GaisSettings.PLAYERS_PROFILE_PREFIX, _saved_prefix)


func _cursor(player: int, menu: Control = null) -> GaisLocalPlayerFocus:
	var cursor := GaisLocalPlayerFocus.new()
	cursor.player = player
	cursor.menu_root = menu if menu else root
	cursor.start_control = buttons[0] if buttons.size() > 0 else null
	root.add_child(cursor)
	return cursor


## Press and release on one device, then let the cursor read it
func _tap(cursor: GaisLocalPlayerFocus, pressed: InputEvent, released: InputEvent) -> void:
	lp.handle_event(pressed)
	cursor._process(0.0)
	lp.handle_event(released)
	await tree.process_frame


func _ready_or_skip() -> bool:
	if lp == null or lp.get_player_count() > 0:
		skip("GaisLocalPlayers autoload missing or players already joined")
		return false
	lp.join(KB)
	lp.join(0)
	return true


func test_link_column_is_closed() -> void:
	assert_eq(buttons[0].get_node(buttons[0].focus_neighbor_top), buttons[2], "first -> last")
	assert_eq(buttons[2].get_node(buttons[2].focus_neighbor_bottom), buttons[0], "last -> first")
	assert_eq(buttons[1].get_node(buttons[1].focus_neighbor_left), buttons[1], "left stays")


func test_virtual_focus_with_two_players() -> void:
	if not _ready_or_skip():
		return
	var cursor: GaisLocalPlayerFocus = _cursor(1)
	await tree.process_frame
	await tree.process_frame
	assert_true(cursor.is_virtual())
	assert_eq(cursor.get_focused(), buttons[0])
	var owner_control: Control = root.get_viewport().gui_get_focus_owner()
	assert_true(owner_control != null and owner_control.has_meta(GaisLocalPlayerFocus.DUMMY_META), "real focus on the dummy")
	var frame: Control = buttons[0].get_node_or_null(NodePath(GaisLocalPlayerFocus.HIGHLIGHT_NAME % 1))
	assert_true(frame != null, "highlight frame")
	assert_true(frame != null and frame.z_index > 0, "frame drawn in front of neighbors")


func test_only_own_device_moves() -> void:
	if not _ready_or_skip():
		return
	var cursor: GaisLocalPlayerFocus = _cursor(1)
	await tree.process_frame
	await _tap(cursor, joy_button(JOY_BUTTON_DPAD_DOWN, true, 0), joy_button(JOY_BUTTON_DPAD_DOWN, false, 0))
	assert_eq(cursor.get_focused(), buttons[1], "P2's D-pad moves P2's focus")
	await _tap(cursor, key(KEY_DOWN), key(KEY_DOWN, false))
	assert_eq(cursor.get_focused(), buttons[1], "P1's keyboard does not")
	await _tap(cursor, joy_button(JOY_BUTTON_DPAD_DOWN, true, 0), joy_button(JOY_BUTTON_DPAD_DOWN, false, 0))
	await _tap(cursor, joy_button(JOY_BUTTON_DPAD_DOWN, true, 0), joy_button(JOY_BUTTON_DPAD_DOWN, false, 0))
	assert_eq(cursor.get_focused(), buttons[0], "closed loop: last -> first")


func test_two_cursors_on_one_menu() -> void:
	if not _ready_or_skip():
		return
	var p1: GaisLocalPlayerFocus = _cursor(0)
	var p2: GaisLocalPlayerFocus = _cursor(1)
	await tree.process_frame
	await _tap(p2, joy_button(JOY_BUTTON_DPAD_DOWN, true, 0), joy_button(JOY_BUTTON_DPAD_DOWN, false, 0))
	p1._process(0.0)
	assert_eq(p1.get_focused(), buttons[0])
	assert_eq(p2.get_focused(), buttons[1])
	assert_true(buttons[0].get_node_or_null(NodePath(GaisLocalPlayerFocus.HIGHLIGHT_NAME % 0)) != null, "P1 frame")
	assert_true(buttons[1].get_node_or_null(NodePath(GaisLocalPlayerFocus.HIGHLIGHT_NAME % 1)) != null, "P2 frame")


func test_accept_presses_and_cancel_signals() -> void:
	if not _ready_or_skip():
		return
	var cursor: GaisLocalPlayerFocus = _cursor(0)
	await tree.process_frame
	var pressed: Array = []
	buttons[0].pressed.connect(func() -> void: pressed.append(0))
	var cancels: Array = []
	cursor.cancel_pressed.connect(func() -> void: cancels.append(1))
	await _tap(cursor, key(KEY_ENTER), key(KEY_ENTER, false))
	assert_eq(pressed.size(), 1, "ui_accept pressed the button")
	await _tap(cursor, key(KEY_ESCAPE), key(KEY_ESCAPE, false))
	assert_eq(cancels.size(), 1, "ui_cancel -> cancel_pressed")


func test_grab_focus_moves_virtual_focus() -> void:
	if not _ready_or_skip():
		return
	var cursor: GaisLocalPlayerFocus = _cursor(1)
	await tree.process_frame
	buttons[2].grab_focus()
	await tree.process_frame
	assert_eq(cursor.get_focused(), buttons[2], "follows code focus")
	var owner_control: Control = root.get_viewport().gui_get_focus_owner()
	assert_true(owner_control != null and owner_control.has_meta(GaisLocalPlayerFocus.DUMMY_META), "real focus back on the dummy")


func test_single_player_uses_real_focus() -> void:
	if lp == null or lp.get_player_count() > 0:
		skip("GaisLocalPlayers autoload missing or players already joined")
		return
	lp.join(KB)
	var cursor: GaisLocalPlayerFocus = _cursor(0)
	await tree.process_frame
	assert_false(cursor.is_virtual(), "one player: normal focus")
	lp.join(0)
	cursor._process(0.0)
	assert_true(cursor.is_virtual(), "second player joined")
	buttons[1].grab_focus()
	await tree.process_frame
	lp.leave(1)
	cursor._process(0.0)
	assert_false(cursor.is_virtual())
	assert_eq(root.get_viewport().gui_get_focus_owner(), buttons[1], "real focus where the player was")
	assert_true(buttons[1].get_node_or_null(NodePath(GaisLocalPlayerFocus.HIGHLIGHT_NAME % 0)) == null, "frame removed")


func test_option_button_own_list() -> void:
	if not _ready_or_skip():
		return
	var option := OptionButton.new()
	for item: String in ["a", "b", "c"]:
		option.add_item(item)
	root.add_child(option)
	var cursor: GaisLocalPlayerFocus = _cursor(1)
	await tree.process_frame
	cursor.focus(option)
	var picked: Array = []
	option.item_selected.connect(func(i: int) -> void: picked.append(i))
	# A opens the player's own list (not the real popup, which every device could use)
	await _tap(cursor, joy_button(JOY_BUTTON_A, true, 0), joy_button(JOY_BUTTON_A, false, 0))
	assert_true(cursor.is_list_open(), "A opens the list")
	assert_false(option.get_popup().visible, "real popup stays closed")
	var list: Control = root.get_node_or_null(NodePath(GaisLocalPlayerFocus.LIST_NAME % 1))
	assert_true(list != null and list.visible, "list is shown in the menu")
	# Keyboard (player 1) does not move player 2's list
	await _tap(cursor, key(KEY_DOWN, true), key(KEY_DOWN, false))
	await _tap(cursor, joy_button(JOY_BUTTON_DPAD_DOWN, true, 0), joy_button(JOY_BUTTON_DPAD_DOWN, false, 0))
	await _tap(cursor, joy_button(JOY_BUTTON_DPAD_DOWN, true, 0), joy_button(JOY_BUTTON_DPAD_DOWN, false, 0))
	assert_eq(option.selected, 0, "nothing selected while moving")
	await _tap(cursor, joy_button(JOY_BUTTON_A, true, 0), joy_button(JOY_BUTTON_A, false, 0))
	assert_eq(option.selected, 2)
	assert_eq(picked, [2])
	assert_false(cursor.is_list_open(), "picking closes the list")
	assert_true(root.get_node_or_null(NodePath(GaisLocalPlayerFocus.LIST_NAME % 1)) == null, "list removed")
	# Cancel closes without a change (Godot's default ui_cancel, also in 4.8, has no joypad button -> add B)
	var cancel_b: InputEvent = joy_button(JOY_BUTTON_B, false, -1)
	InputMap.action_add_event(&"ui_cancel", cancel_b)
	await _tap(cursor, joy_button(JOY_BUTTON_A, true, 0), joy_button(JOY_BUTTON_A, false, 0))
	await _tap(cursor, joy_button(JOY_BUTTON_DPAD_UP, true, 0), joy_button(JOY_BUTTON_DPAD_UP, false, 0))
	await _tap(cursor, joy_button(JOY_BUTTON_B, true, 0), joy_button(JOY_BUTTON_B, false, 0))
	assert_false(cursor.is_list_open(), "cancel closes the list")
	assert_eq(option.selected, 2, "cancel keeps the selection")
	InputMap.action_erase_event(&"ui_cancel", cancel_b)


func test_busy_control_blocks_navigation() -> void:
	if not _ready_or_skip():
		return
	var script := GDScript.new()
	script.source_code = "extends Button\nvar _is_listening: bool = true\n"
	script.reload()
	var listening: Button = Button.new()
	listening.set_script(script)
	root.add_child(listening)
	var cursor: GaisLocalPlayerFocus = _cursor(1)
	await tree.process_frame
	cursor.focus(listening)
	listening.focus_neighbor_bottom = listening.get_path_to(buttons[0])
	await _tap(cursor, joy_button(JOY_BUTTON_DPAD_DOWN, true, 0), joy_button(JOY_BUTTON_DPAD_DOWN, false, 0))
	assert_eq(cursor.get_focused(), listening, "no move while listening")
	listening.set("_is_listening", false)
	await tree.process_frame
	await _tap(cursor, joy_button(JOY_BUTTON_DPAD_DOWN, true, 0), joy_button(JOY_BUTTON_DPAD_DOWN, false, 0))
	assert_eq(cursor.get_focused(), buttons[0], "then it moves")


func test_freeing_the_menu_with_open_list_does_not_crash() -> void:
	if not _ready_or_skip():
		return
	var option := OptionButton.new()
	for item: String in ["a", "b"]:
		option.add_item(item)
	root.add_child(option)
	var cursor: GaisLocalPlayerFocus = _cursor(1)
	await tree.process_frame
	cursor.focus(option)
	await _tap(cursor, joy_button(JOY_BUTTON_A, true, 0), joy_button(JOY_BUTTON_A, false, 0))
	assert_true(cursor.is_list_open(), "list open")
	root.free()  # used to crash Godot (children removed while the parent was being freed)
	root = VBoxContainer.new()  # after_each frees it
	tree.root.add_child(root)
	await tree.process_frame
	assert_true(true, "no crash")
