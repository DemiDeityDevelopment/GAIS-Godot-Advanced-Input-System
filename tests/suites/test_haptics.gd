extends GaisTestCase

## Vibration API (no controller is needed: the tests check the safe paths and the patterns).

var dm: Node


func before_each() -> void:
	dm = tree.root.get_node("GaisDeviceManager")


func test_pattern_duration() -> void:
	var pattern := GaisHapticPattern.new()
	pattern.steps.append(GaisHapticStep.new(1.0, 0.5, 0.2, 0.1))
	pattern.steps.append(GaisHapticStep.new(0.3, 0.3, 0.1))
	pattern.repeat = 2
	assert_true(is_equal_approx(pattern.get_duration(), 0.8), "got %f" % pattern.get_duration())
	assert_true(is_equal_approx(GaisHapticPattern.pulse(1, 1, 0.25).get_duration(), 0.25))


func test_device_choice() -> void:
	assert_eq(dm._vibration_device(3), 3, "explicit device wins")
	if not dm.is_joypad_active():
		assert_eq(dm._vibration_device(-1), -1, "no vibration while keyboard/mouse is active")


func test_calls_without_controller_are_safe() -> void:
	dm.vibrate(1.0, 1.0, 0.1)
	dm.stop_vibration()
	dm.vibrate_vr(GaisVRIconTheme.Hand.LEFT, 1.0, 0.1)
	assert_true(true)


func test_new_pattern_replaces_running_one() -> void:
	var long_pattern := GaisHapticPattern.pulse(0.5, 0.5, 0.3)
	dm.play_haptic(long_pattern, 3)
	var run_after_first: int = dm._haptic_runs.get(3, 0)
	assert_true(run_after_first > 0, "pattern started on controller 3")
	dm.stop_vibration(3)
	assert_true(dm._haptic_runs.get(3, 0) > run_after_first, "stop cancels the running pattern")
	await tree.create_timer(0.35).timeout


func test_patterns_of_two_controllers_run_side_by_side() -> void:
	var pattern := GaisHapticPattern.pulse(0.5, 0.5, 0.3)
	dm.play_haptic(pattern, 4)
	var run_p1: int = dm._haptic_runs.get(4, 0)
	dm.play_haptic(pattern, 5)
	assert_eq(dm._haptic_runs.get(4, 0), run_p1, "controller 5 does not stop controller 4")
	dm.stop_vibration(4)
	dm.stop_vibration(5)
	await tree.create_timer(0.35).timeout
