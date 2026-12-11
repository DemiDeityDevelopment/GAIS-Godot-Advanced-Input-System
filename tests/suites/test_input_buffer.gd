extends GaisTestCase

## GaisInputBuffer: buffering, consuming, held keys, window, settings.

var buffer: Node
var _saved: Dictionary = {}


func before_each() -> void:
	buffer = tree.root.get_node("GaisInputBuffer")
	for setting: String in [GaisSettings.BUFFER_ENABLED, GaisSettings.BUFFER_TIME, GaisSettings.BUFFER_ACTIONS]:
		_saved[setting] = GaisSettings.get_value(setting)
	GaisSettings.set_value(GaisSettings.BUFFER_ENABLED, true)
	GaisSettings.set_value(GaisSettings.BUFFER_TIME, 0.15)
	GaisSettings.set_value(GaisSettings.BUFFER_ACTIONS, PackedStringArray())
	buffer.clear_all()
	buffer._held.clear()


func after_each() -> void:
	for setting: String in _saved:
		GaisSettings.set_value(setting, _saved[setting])
	buffer.clear()
	buffer._held.clear()


func test_press_is_buffered_and_consumed_once() -> void:
	buffer.handle_event(key(KEY_W))
	assert_true(buffer.is_buffered(&"up"))
	assert_true(buffer.consume(&"up"))
	assert_false(buffer.consume(&"up"), "consumed only once")


func test_press_expires_after_window() -> void:
	buffer.handle_event(key(KEY_W))
	buffer._pressed_ms[buffer.GLOBAL][&"up"] -= 500
	assert_false(buffer.is_buffered(&"up"), "older than 0.15 s")
	assert_true(buffer.is_buffered(&"up", 1.0), "own window")


func test_held_key_counts_once() -> void:
	buffer.handle_event(key(KEY_W))
	buffer.consume(&"up")
	buffer.handle_event(key(KEY_W))
	assert_false(buffer.is_buffered(&"up"), "still held, no new press")
	buffer.handle_event(key(KEY_W, false))
	buffer.handle_event(key(KEY_W))
	assert_true(buffer.is_buffered(&"up"), "new press after release")


func test_disabled_buffers_nothing() -> void:
	GaisSettings.set_value(GaisSettings.BUFFER_ENABLED, false)
	buffer.handle_event(key(KEY_W))
	assert_false(buffer.is_buffered(&"up"))


func test_only_listed_actions() -> void:
	GaisSettings.set_value(GaisSettings.BUFFER_ACTIONS, PackedStringArray(["down"]))
	buffer.handle_event(key(KEY_W))
	buffer.handle_event(key(KEY_S))
	assert_false(buffer.is_buffered(&"up"))
	assert_true(buffer.is_buffered(&"down"))


func test_manual_press_and_signal() -> void:
	var got: Array = []
	var on_buffered := func(action: StringName) -> void: got.append(action)
	buffer.action_buffered.connect(on_buffered)
	buffer.buffer_press(&"jump")
	buffer.action_buffered.disconnect(on_buffered)
	assert_eq(got, [&"jump"])
	assert_true(buffer.get_age(&"jump") < 0.1)
	assert_eq(buffer.get_age(&"never"), INF)


func test_buffer_per_local_player() -> void:
	var lp: Node = tree.root.get_node_or_null(^"GaisLocalPlayers")
	if lp == null or lp.get_player_count() > 0:
		skip("GaisLocalPlayers autoload missing or players already joined")
		return
	lp.join(GaisLocalPlayer.KEYBOARD)
	lp.join(0)
	lp.handle_event(joy_button(JOY_BUTTON_A, true, 0))
	lp.handle_event(joy_button(JOY_BUTTON_A, false, 0))
	var p2_buffered: bool = buffer.is_buffered(&"ui_accept", -1.0, 1)
	var p1_buffered: bool = buffer.is_buffered(&"ui_accept", -1.0, 0)
	var consumed: bool = buffer.consume(&"ui_accept", -1.0, 1)
	var consumed_twice: bool = buffer.consume(&"ui_accept", -1.0, 1)
	lp.leave_all()
	if not InputMap.action_has_event(&"ui_accept", joy_button(JOY_BUTTON_A, false, -1)):
		skip("ui_accept has no joypad A in this project")
		return
	assert_true(p2_buffered, "P2's press is in P2's buffer")
	assert_false(p1_buffered, "not in P1's buffer")
	assert_true(consumed and not consumed_twice, "consumed once")
