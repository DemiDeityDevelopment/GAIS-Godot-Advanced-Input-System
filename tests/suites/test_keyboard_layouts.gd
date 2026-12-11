extends GaisTestCase

## Virtual keyboard layouts: same shape as QWERTY, real characters on QWERTZ/AZERTY.


func test_layouts_have_the_same_shape() -> void:
	for layout: Dictionary in [GaisVisualKeyboardMain.MAIN_LAYOUT_QWERTZ, GaisVisualKeyboardMain.MAIN_LAYOUT_AZERTY]:
		for row: int in GaisVisualKeyboardMain.MAIN_LAYOUT_QWERTY:
			var us: Array = GaisVisualKeyboardMain.MAIN_LAYOUT_QWERTY[row]
			assert_eq(layout[row].size(), us.size(), "row %d length" % row)
			for i: int in us.size():
				# Special keys (Shift, Enter, F1, ...) stay at the same place
				if (int(us[i]) & KEY_SPECIAL) != 0 or us[i] == KEY_NONE:
					assert_eq(layout[row][i], us[i], "row %d key %d" % [row, i])


func test_qwertz_characters() -> void:
	var de: Dictionary = GaisVisualKeyboardMain.MAIN_LAYOUT_QWERTZ
	assert_eq(OS.get_keycode_string(de[0][11]), "ß")
	assert_eq(OS.get_keycode_string(de[1][11]), "Ü")
	assert_eq(OS.get_keycode_string(de[2][10]), "Ö")
	assert_eq(OS.get_keycode_string(de[2][11]), "Ä")
	assert_eq(de[2][12], KEY_NUMBERSIGN)
	assert_eq(de[3][11], KEY_MINUS)
	assert_eq(de[1][6], KEY_Z)
	assert_eq(de[3][2], KEY_Y)


func test_azerty_characters() -> void:
	var fr: Dictionary = GaisVisualKeyboardMain.MAIN_LAYOUT_AZERTY
	assert_eq(fr[0][1], KEY_AMPERSAND)
	assert_eq(OS.get_keycode_string(fr[0][2]), "É")
	assert_eq(OS.get_keycode_string(fr[2][11]), "Ù")
	assert_eq(fr[1][1], KEY_A)
	assert_eq(fr[2][10], KEY_M)


func test_readable_name_of_umlaut_key() -> void:
	var dm: Node = tree.root.get_node("GaisDeviceManager")
	var event := InputEventKey.new()
	event.keycode = 220 as Key
	assert_eq(dm.get_readable_name(event, GaisDeviceThemeMapping.DeviceType.KEYBOARD_MOUSE), "Ü")
