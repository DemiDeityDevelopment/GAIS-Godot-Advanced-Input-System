extends GaisTestCase

## Godot 4.8 joypad features (touchpad, motion sensors, LED light). No controller is
## connected in the tests: they check the safe paths and the math.


func test_touch_points_without_controller() -> void:
	assert_eq(GaisVisualGamepadData.touch_points(-1), [] as Array[Dictionary])
	assert_eq(GaisVisualGamepadData.touch_points(0), [] as Array[Dictionary], "no joypad 0 -> no fingers")


func test_roll_from_gravity() -> void:
	assert_eq(GaisVisualGamepadData.roll_from_gravity(Vector3.ZERO), 0.0, "sensors off -> level")
	assert_true(absf(GaisVisualGamepadData.roll_from_gravity(Vector3(0, -9.8, 0))) < 0.001, "held level")
	assert_true(absf(GaisVisualGamepadData.roll_from_gravity(Vector3(-9.8, 0, 0)) - PI / 2.0) < 0.001, "on its side")


func test_visual_gamepad_motion_without_controller() -> void:
	var pad := GaisVisualGamepad.new()
	pad.show_motion = true
	tree.root.add_child(pad)
	pad._process(0.0)
	assert_eq(pad._motion_device, -1, "nothing switched on without a controller")
	assert_eq(pad._motion_tilt(-1), 0.0)
	pad.queue_free()


func test_controller_light_without_controller() -> void:
	var dm: Node = tree.root.get_node("GaisDeviceManager")
	assert_false(dm.set_controller_light(Color.RED, 0), "no joypad -> no light")
	var lp: Node = tree.root.get_node("GaisLocalPlayers")
	lp.refresh_controller_light(7)  # unknown player: no error
	assert_true(GaisSettings.get_bool(GaisSettings.PLAYERS_CONTROLLER_LIGHT), "default on")
