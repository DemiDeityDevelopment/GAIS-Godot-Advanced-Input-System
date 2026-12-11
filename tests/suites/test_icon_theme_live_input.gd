extends GaisTestCase

## GaisIconThemeLiveInput: raw input -> rows of the icon theme editor.


func test_joypad_button_and_axis_rows() -> void:
	var hits: Array[Dictionary] = GaisIconThemeLiveInput.hits_for_event(joy_button(JOY_BUTTON_B, true, 2))
	assert_eq(hits.size(), 1)
	assert_eq(hits[0]["id"], "buttons:1:-1")
	assert_true(hits[0]["active"])
	assert_eq(hits[0]["device"], 2)
	hits = GaisIconThemeLiveInput.hits_for_event(joy_motion(JOY_AXIS_LEFT_X, -0.9))
	assert_eq(hits.size(), 2, "one row per direction")
	assert_true(hits[0]["active"] and not hits[1]["active"], "left = negative row")
	hits = GaisIconThemeLiveInput.hits_for_event(joy_motion(JOY_AXIS_TRIGGER_RIGHT, 0.5))
	assert_eq(hits[0]["id"], "triggers:%d:-1" % JOY_AXIS_TRIGGER_RIGHT)


func test_vr_vector_rows() -> void:
	var hits: Array[Dictionary] = GaisIconThemeLiveInput.hits_for_xr_vector("primary", "left", Vector2(0.0, 0.9))
	assert_eq(hits.size(), 4)
	assert_true(hits[3]["active"], "up = positive y row")
	assert_eq(hits[3]["id"], "left_axes:primary_y:1")
