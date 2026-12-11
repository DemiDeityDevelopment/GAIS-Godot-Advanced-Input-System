extends GaisTestCase

## GaisLocalPlayers (local multiplayer): joining, leaving, devices and actions per player.
## Uses its own GaisLocalPlayers instance, so the autoload and the game are not touched.

const SCRIPT_PATH: String = "res://addons/gais_godot_advanced_input_system/core/local_players.gd"
const KB: int = GaisLocalPlayer.KEYBOARD
const JUMP: StringName = &"gais_mp_jump"
const LEFT: StringName = &"gais_mp_left"
const RIGHT: StringName = &"gais_mp_right"
const UP: StringName = &"gais_mp_up"
const DOWN: StringName = &"gais_mp_down"
const SETTINGS: Array[String] = [
	GaisSettings.PLAYERS_MAX, GaisSettings.PLAYERS_JOIN_ACTION, GaisSettings.PLAYERS_LEAVE_ACTION,
	GaisSettings.PLAYERS_KEYBOARD_CAN_JOIN, GaisSettings.PLAYERS_PROFILE_PREFIX,
]

var pm: Node
var _saved: Dictionary = {}


func before_each() -> void:
	for setting: String in SETTINGS:
		_saved[setting] = GaisSettings.get_value(setting)
	GaisSettings.set_value(GaisSettings.PLAYERS_MAX, 4)
	GaisSettings.set_value(GaisSettings.PLAYERS_JOIN_ACTION, String(JUMP))
	GaisSettings.set_value(GaisSettings.PLAYERS_LEAVE_ACTION, "")
	GaisSettings.set_value(GaisSettings.PLAYERS_KEYBOARD_CAN_JOIN, true)
	GaisSettings.set_value(GaisSettings.PLAYERS_PROFILE_PREFIX, "")
	_add_action(JUMP, [key(KEY_SPACE, false), key(KEY_ENTER, false), joy_button(JOY_BUTTON_A, false, -1)])
	_add_action(LEFT, [key(KEY_A, false), joy_motion(JOY_AXIS_LEFT_X, -1.0, -1)])
	_add_action(RIGHT, [key(KEY_D, false), joy_motion(JOY_AXIS_LEFT_X, 1.0, -1)])
	_add_action(UP, [joy_motion(JOY_AXIS_LEFT_Y, -1.0, -1)])
	_add_action(DOWN, [joy_motion(JOY_AXIS_LEFT_Y, 1.0, -1)])
	pm = load(SCRIPT_PATH).new()


func after_each() -> void:
	pm.free()
	for action: StringName in [JUMP, LEFT, RIGHT, UP, DOWN]:
		if InputMap.has_action(action):
			InputMap.erase_action(action)
	for setting: String in _saved:
		GaisSettings.set_value(setting, _saved[setting])


func _add_action(action: StringName, events: Array) -> void:
	InputMap.add_action(action, 0.2)
	for event: InputEvent in events:
		InputMap.action_add_event(action, event)


func test_join_keyboard_and_controllers() -> void:
	assert_eq(pm.join(KB), 0, "keyboard = player 1")
	assert_eq(pm.join(0), 1, "joypad 0 = player 2")
	assert_eq(pm.join(3), 2, "joypad 3 = player 3")
	assert_eq(pm.join(0), -1, "a device joins only once")
	assert_eq(pm.get_player_count(), 3)
	assert_eq(pm.get_player_for_device(3), 2)
	assert_eq(pm.get_player_device(1), 0)
	assert_true(pm.get_player(0).is_keyboard())
	assert_eq(pm.get_player(2).get_number(), 3)


func test_max_players() -> void:
	GaisSettings.set_value(GaisSettings.PLAYERS_MAX, 2)
	pm.join(0)
	pm.join(1)
	assert_eq(pm.join(2), -1, "no free slot")
	assert_eq(pm.get_player_count(), 2)


func test_keyboard_can_join_off() -> void:
	GaisSettings.set_value(GaisSettings.PLAYERS_KEYBOARD_CAN_JOIN, false)
	assert_eq(pm.join(KB), -1)
	assert_eq(pm.join(0), 0)


func test_leave_keeps_slots_and_reuses_lowest() -> void:
	pm.join(0)
	pm.join(1)
	pm.join(2)
	assert_true(pm.leave(1))
	assert_false(pm.leave(1), "already gone")
	assert_eq(pm.get_player_indices(), [0, 2] as Array[int], "player 3 keeps slot 2")
	assert_eq(pm.join(5), 1, "new player takes the free slot")
	pm.leave_all()
	assert_eq(pm.get_player_count(), 0)


func test_signals() -> void:
	var log: Array = []
	pm.player_joined.connect(func(p: int, d: int) -> void: log.append(["join", p, d]))
	pm.player_left.connect(func(p: int, d: int) -> void: log.append(["leave", p, d]))
	pm.joining_changed.connect(func(on: bool) -> void: log.append(["joining", on]))
	pm.start_joining()
	pm.start_joining()
	pm.join(4)
	pm.leave(0)
	assert_eq(log, [["joining", true], ["join", 0, 4], ["leave", 0, 4]])


func test_join_by_action_only_while_joining() -> void:
	pm.handle_event(joy_button(JOY_BUTTON_A, true, 3))
	assert_eq(pm.get_player_count(), 0, "joining is off")
	pm.start_joining()
	pm.handle_event(joy_button(JOY_BUTTON_B, true, 3))
	assert_eq(pm.get_player_count(), 0, "other buttons don't join")
	assert_true(pm.handle_event(joy_button(JOY_BUTTON_A, true, 3)))
	assert_eq(pm.get_player_for_device(3), 0)
	assert_false(pm.is_action_pressed(0, JUMP), "the join press is not a jump")
	pm.handle_event(key(KEY_SPACE))
	assert_eq(pm.get_player_for_device(KB), 1, "keyboard joins with its own key")


func test_leave_action() -> void:
	GaisSettings.set_value(GaisSettings.PLAYERS_LEAVE_ACTION, String(LEFT))
	pm.join(0)
	pm.handle_event(joy_motion(JOY_AXIS_LEFT_X, -0.9, 0))
	assert_eq(pm.get_player_count(), 0)


func test_actions_are_per_player() -> void:
	pm.join(KB)
	pm.join(0)
	pm.handle_event(joy_button(JOY_BUTTON_A, true, 0))
	assert_true(pm.is_action_pressed(1, JUMP), "controller player jumps")
	assert_true(pm.is_action_just_pressed(1, JUMP))
	assert_false(pm.is_action_pressed(0, JUMP), "keyboard player does not")
	pm.handle_event(key(KEY_SPACE))
	assert_true(pm.is_action_pressed(0, JUMP))
	pm.handle_event(joy_button(JOY_BUTTON_A, true, 7))
	assert_eq(pm.get_player_for_device(7), -1, "unjoined devices are ignored")
	pm.handle_event(joy_button(JOY_BUTTON_A, false, 0))
	assert_false(pm.is_action_pressed(1, JUMP))
	assert_true(pm.is_action_just_released(1, JUMP))
	assert_true(pm.is_action_pressed(0, JUMP), "other player still holds")


func test_just_pressed_only_in_its_frame() -> void:
	pm.join(0)
	pm.handle_event(joy_button(JOY_BUTTON_A, true, 0))
	assert_true(pm.is_action_just_pressed(0, JUMP))
	await tree.process_frame
	assert_false(pm.is_action_just_pressed(0, JUMP), "next frame")
	assert_true(pm.is_action_pressed(0, JUMP), "still held")
	pm.handle_event(joy_button(JOY_BUTTON_A, true, 0))
	assert_false(pm.is_action_just_pressed(0, JUMP), "repeated press while held is not new")


func test_two_inputs_on_one_action() -> void:
	pm.join(KB)
	pm.handle_event(key(KEY_SPACE))
	pm.handle_event(key(KEY_ENTER))
	pm.handle_event(key(KEY_SPACE, false))
	assert_true(pm.is_action_pressed(0, JUMP), "Enter still held")
	pm.handle_event(key(KEY_ENTER, false))
	assert_false(pm.is_action_pressed(0, JUMP))


func test_stick_strength_axis_and_vector() -> void:
	pm.join(0)
	pm.handle_event(joy_motion(JOY_AXIS_LEFT_X, -1.0, 0))
	assert_eq(pm.get_action_strength(0, LEFT), 1.0)
	assert_eq(pm.get_axis(0, LEFT, RIGHT), -1.0)
	pm.handle_event(joy_motion(JOY_AXIS_LEFT_X, 0.1, 0))
	assert_eq(pm.get_axis(0, LEFT, RIGHT), 0.0, "inside the deadzone")
	pm.handle_event(joy_motion(JOY_AXIS_LEFT_X, 0.6, 0))
	assert_true(is_equal_approx(pm.get_action_strength(0, RIGHT), 0.5), "rescaled from deadzone 0.2")
	assert_true(is_equal_approx(pm.get_action_raw_strength(0, RIGHT), 0.6), "raw strength")
	assert_true(pm.get_vector(0, LEFT, RIGHT, UP, DOWN).is_equal_approx(Vector2(0.5, 0.0)), "vector")
	pm.handle_event(joy_motion(JOY_AXIS_LEFT_Y, -0.8, 0))
	var vector: Vector2 = pm.get_vector(0, LEFT, RIGHT, UP, DOWN)
	assert_true(vector.x > 0.0 and vector.y < 0.0 and vector.length() <= 1.0, "diagonal %s" % vector)


func test_disconnect_and_reconnect() -> void:
	pm.join(0)
	var log: Array = []
	pm.player_device_lost.connect(func(p: int, d: int) -> void: log.append(["lost", p, d]))
	pm.player_device_restored.connect(func(p: int, d: int) -> void: log.append(["back", p, d]))
	pm.handle_event(joy_button(JOY_BUTTON_A, true, 0))
	pm.get_player(0).connected = true
	pm._on_joy_connection_changed(0, false)
	assert_false(pm.get_player(0).connected)
	assert_false(pm.is_action_pressed(0, JUMP), "held inputs are released")
	assert_eq(pm.get_player_count(), 1, "slot is kept")
	pm._on_joy_connection_changed(0, true)
	pm._on_joy_connection_changed(9, false)
	assert_eq(log, [["lost", 0, 0], ["back", 0, 0]])


func test_set_player_device() -> void:
	pm.join(0)
	pm.join(1)
	assert_false(pm.set_player_device(0, 1), "device belongs to another player")
	assert_true(pm.set_player_device(0, 6))
	assert_eq(pm.get_player_for_device(6), 0)
	assert_eq(pm.get_player_for_device(0), -1)


func test_event_helpers() -> void:
	assert_eq(pm.get_event_device(key(KEY_A)), KB)
	var mouse := InputEventMouseButton.new()
	assert_eq(pm.get_event_device(mouse), KB)
	assert_eq(pm.get_event_device(joy_button(JOY_BUTTON_A, true, 2)), 2)
	assert_eq(pm.get_event_device(InputEventScreenTouch.new()), -100)
	pm.join(2)
	assert_true(pm.is_event_for_player(joy_button(JOY_BUTTON_X, true, 2), 0))
	assert_false(pm.is_event_for_player(key(KEY_A), 0))
	assert_eq(pm.get_player_for_event(joy_motion(JOY_AXIS_LEFT_X, 1.0, 2)), 0)
	assert_eq(pm.get_device_type(0) != GaisDeviceThemeMapping.DeviceType.KEYBOARD_MOUSE, true)
	assert_eq(pm.get_device_type(5), GaisDeviceThemeMapping.DeviceType.NONE)


func test_vibrate_is_safe() -> void:
	pm.join(KB)
	pm.join(0)
	pm.vibrate(0, 1.0, 1.0, 0.1)
	pm.vibrate(1, 1.0, 1.0, 0.1)
	pm.vibrate(5, 1.0, 1.0, 0.1)
	pm.play_haptic(1, GaisHapticPattern.pulse(0.5, 0.5, 0.05))
	assert_true(true)


func test_admin_is_first_joined_player() -> void:
	var lp: Node = tree.root.get_node_or_null(^"GaisLocalPlayers")
	if lp == null or lp.get_player_count() > 0:
		skip("GaisLocalPlayers autoload missing or players already joined")
		return
	var saved_prefix: Variant = GaisSettings.get_value(GaisSettings.PLAYERS_PROFILE_PREFIX)
	GaisSettings.set_value(GaisSettings.PLAYERS_PROFILE_PREFIX, "")
	var changes: Array = []
	var on_change := func(player: int) -> void: changes.append(player)
	lp.admin_changed.connect(on_change)
	assert_eq(lp.get_admin_player(), lp.NO_PLAYER, "nobody joined")
	lp.join(GaisLocalPlayer.KEYBOARD)
	lp.join(3)
	lp.join(4)
	assert_true(lp.is_admin(0), "first player is admin")
	assert_false(lp.is_admin(1))
	lp.leave(0)
	assert_eq(lp.get_admin_player(), 1, "next in join order becomes admin")
	assert_true(lp.has_player(1) and not lp.has_player(0), "P2 keeps slot 2")
	# Rejoining takes the free slot 1, but joined last -> not admin
	lp.join(GaisLocalPlayer.KEYBOARD)
	assert_eq(lp.get_admin_player(), 1, "a new player is not admin")
	lp.leave_all()
	assert_eq(changes, [0, 1, 2, lp.NO_PLAYER], "admin_changed (leave_all goes slot by slot)")
	lp.admin_changed.disconnect(on_change)
	GaisSettings.set_value(GaisSettings.PLAYERS_PROFILE_PREFIX, saved_prefix)


func test_virtual_press_is_seen_in_physics_process() -> void:
	pm.join(KB)
	pm.press_action(0, JUMP)
	assert_true(pm.is_action_just_pressed(0, JUMP), "just pressed in this process frame")
	await tree.physics_frame
	assert_true(Engine.is_in_physics_frame())
	assert_true(pm.is_action_pressed(0, JUMP), "still pressed in the next physics step")
	assert_true(pm.is_action_just_pressed(0, JUMP), "just pressed in the next physics step")
	await tree.process_frame
	await tree.process_frame
	await tree.physics_frame
	await tree.process_frame
	assert_false(pm.is_action_pressed(0, JUMP), "released after process and physics saw it")


func test_event_frames_follow_godot() -> void:
	var frames: Array = GaisFrames.event_frames()
	assert_eq(frames[0], Engine.get_process_frames())
	assert_eq(frames[1], Engine.get_physics_frames() + 1, "outside physics: belongs to the next step")
	await tree.physics_frame
	assert_eq(GaisFrames.event_frames()[1], Engine.get_physics_frames(), "inside physics: this step")


func test_global_combo_press_is_seen_in_physics_process() -> void:
	InputMap.add_action(&"gais_frames_combo")
	Input.action_press(&"gais_frames_combo")
	GaisFrames.call_when_seen(func() -> void: Input.action_release(&"gais_frames_combo"))
	await tree.physics_frame
	var pressed: bool = Input.is_action_pressed(&"gais_frames_combo")
	var just: bool = Input.is_action_just_pressed(&"gais_frames_combo")
	for i: int in 3:
		await tree.process_frame
	await tree.physics_frame
	await tree.process_frame
	var released: bool = not Input.is_action_pressed(&"gais_frames_combo")
	InputMap.erase_action(&"gais_frames_combo")
	assert_true(pressed, "pressed in the next physics step")
	assert_true(just, "just pressed in the next physics step")
	assert_true(released, "released afterwards")
