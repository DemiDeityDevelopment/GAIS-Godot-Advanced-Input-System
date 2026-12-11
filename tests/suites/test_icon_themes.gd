extends GaisTestCase

## Device mapping and icon themes: completeness, known mapping bugs, icon files.

const DeviceType = GaisDeviceThemeMapping.DeviceType

var mapping: GaisDeviceThemeMapping


func before_each() -> void:
	mapping = load(GaisDeviceThemeMapping.DEFAULT_PATH) as GaisDeviceThemeMapping


func test_every_device_has_a_theme() -> void:
	for type: int in DeviceType.values():
		if type == DeviceType.NONE:
			continue
		var theme: GaisInputIconTheme = mapping.themes.get(type)
		assert_true(theme != null, "no theme for %s" % DeviceType.find_key(type))
		if theme == null:
			continue
		if type == DeviceType.KEYBOARD_MOUSE:
			assert_true(theme is GaisKeyboardIconTheme, "keyboard theme type")
		elif GaisDeviceThemeMapping.is_vr_device(type):
			assert_true(theme is GaisVRIconTheme, "%s must be a GaisVRIconTheme" % DeviceType.find_key(type))
		else:
			assert_true(theme is GaisControllerIconTheme, "%s must be a GaisControllerIconTheme" % DeviceType.find_key(type))


func test_stick_directions_negative_first() -> void:
	# Regression: axes[k][0] must be the negative direction (left / up on joypads)
	for type: int in mapping.themes:
		var theme := mapping.themes[type] as GaisControllerIconTheme
		if theme == null:
			continue
		for axis: int in [JOY_AXIS_LEFT_X, JOY_AXIS_RIGHT_X]:
			# Themes without direction icons use the same icon twice (e.g. Generic)
			if theme.axes.has(axis) and theme.axes[axis][0] != "" and theme.axes[axis][0] != theme.axes[axis][1]:
				assert_true("left" in theme.axes[axis][0], "%s axis %d negative should be left: %s" % [DeviceType.find_key(type), axis, theme.axes[axis]])
		for axis: int in [JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_Y]:
			if theme.axes.has(axis) and theme.axes[axis][0] != "" and theme.axes[axis][0] != theme.axes[axis][1]:
				assert_true("up" in theme.axes[axis][0], "%s axis %d negative should be up: %s" % [DeviceType.find_key(type), axis, theme.axes[axis]])


func test_xbox_face_buttons() -> void:
	var xbox := mapping.themes[DeviceType.XBOX] as GaisControllerIconTheme
	assert_true(xbox.buttons[JOY_BUTTON_A].ends_with("_a"), "A: " + xbox.buttons[JOY_BUTTON_A])
	assert_true(xbox.buttons[JOY_BUTTON_B].ends_with("_b"), "B: " + xbox.buttons[JOY_BUTTON_B])
	assert_true(xbox.buttons[JOY_BUTTON_X].ends_with("_x"), "X: " + xbox.buttons[JOY_BUTTON_X])
	assert_true(xbox.buttons[JOY_BUTTON_Y].ends_with("_y"), "Y: " + xbox.buttons[JOY_BUTTON_Y])


func test_xbox_paths() -> void:
	var xbox := mapping.themes[DeviceType.XBOX] as GaisControllerIconTheme
	var path: String = xbox.get_button_path(JOY_BUTTON_A, 0)
	assert_true(path.begins_with(xbox.folder_path), "path in theme folder: " + path)
	assert_true(path.ends_with("xbox_button_a.svg"), path)
	assert_true(xbox.get_axis_path(JOY_AXIS_LEFT_X, -1.0, 0).ends_with("left.svg"), "left stick left")
	assert_true(xbox.get_axis_path(JOY_AXIS_LEFT_X, 1.0, 0).ends_with("right.svg"), "left stick right")


func test_keyboard_paths_and_names() -> void:
	var keyboard := mapping.themes[DeviceType.KEYBOARD_MOUSE] as GaisKeyboardIconTheme
	var path: String = keyboard.get_key_path(KEY_W, 0)
	assert_true(path.ends_with(".svg") and "w" in path.get_file(), "W path: " + path)
	assert_ne(keyboard.get_mouse_button_path(MOUSE_BUTTON_LEFT, 0), "", "left mouse button has an icon")


func test_device_manager_icon_and_name() -> void:
	var dm: Node = tree.root.get_node("GaisDeviceManager")
	var path: String = dm.get_icon_path(joy_button(JOY_BUTTON_A), 0, true, DeviceType.XBOX)
	assert_true(path.ends_with("xbox_button_a.svg"), path)
	assert_eq(dm.get_readable_name(joy_button(JOY_BUTTON_A), DeviceType.XBOX), "Button A")
	assert_ne(dm.get_readable_name(key(KEY_SPACE), DeviceType.KEYBOARD_MOUSE), "", "space has a name")


func test_vr_family_detection() -> void:
	var dm: Node = tree.root.get_node("GaisDeviceManager")
	assert_eq(dm.get_vr_family("/interaction_profiles/valve/index_controller"), DeviceType.VALVE_INDEX)
	assert_eq(dm.get_vr_family("/interaction_profiles/oculus/touch_controller"), DeviceType.META_QUEST)
	assert_eq(dm.get_vr_family("/interaction_profiles/unknown/thing"), mapping.vr_fallback_device)


func test_vr_name_resolution() -> void:
	var inputs: Dictionary = {"trigger": "a", "grip": "b", "ax_button": "c", "primary": "d"}
	assert_eq(GaisVRIconTheme.resolve_input_name(inputs, "trigger_click"), "trigger")
	assert_eq(GaisVRIconTheme.resolve_input_name(inputs, "trigger_value"), "trigger")
	assert_eq(GaisVRIconTheme.resolve_input_name(inputs, "squeeze"), "grip")
	assert_eq(GaisVRIconTheme.resolve_input_name(inputs, "ax_touch"), "ax_button")
	assert_eq(GaisVRIconTheme.resolve_input_name(inputs, "thumbstick"), "primary")


func test_all_icon_files_exist() -> void:
	# Every name in every theme must exist as a file in every style it claims.
	# Themes whose folder is missing (e.g. Kenney pack removed) are skipped.
	var checked: int = 0
	for type: int in mapping.themes:
		var theme: GaisInputIconTheme = mapping.themes[type]
		if theme == null or not DirAccess.dir_exists_absolute(theme.folder_path):
			continue
		var files: PackedStringArray = GaisIconThemeTools.list_icon_files(theme)
		for group: Dictionary in GaisIconThemeTools.get_groups(theme):
			var dict: Dictionary = theme.get(group["dict"])
			var prefix: String = theme.get(group["prefix"])
			var style_map: Dictionary = theme.get(group["styles"])
			for entry_key in dict:
				var names: Array = Array(dict[entry_key]) if group["paired"] else [dict[entry_key]]
				var allowed: Array = style_map.get(entry_key, [])
				for sub: int in names.size():
					var icon_name: String = names[sub]
					if icon_name == "":
						continue
					var any: bool = false
					for i: int in allowed.size():
						var style_index: int = allowed[i]
						if style_index == -1 or (group["paired"] and i % 2 != sub):
							continue
						any = true
						var file_name: String = prefix + icon_name + theme.styles[style_index] + theme.data_type
						checked += 1
						assert_true(files.has(file_name), "%s: %s:%s -> %s missing" % [DeviceType.find_key(type), group["dict"], entry_key, file_name])
					assert_true(any, "%s: %s:%s '%s' has no style (generate style maps)" % [DeviceType.find_key(type), group["dict"], entry_key, icon_name])
	if checked == 0:
		skip("no icon folders found")


func test_every_entry_has_a_style() -> void:
	# Without a style map entry an icon is never shown (works without the icon files)
	for type: int in mapping.themes:
		var theme: GaisInputIconTheme = mapping.themes[type]
		if theme == null:
			continue
		for group: Dictionary in GaisIconThemeTools.get_groups(theme):
			var dict: Dictionary = theme.get(group["dict"])
			var style_map: Dictionary = theme.get(group["styles"])
			for entry_key in dict:
				var names: Array = Array(dict[entry_key]) if group["paired"] else [dict[entry_key]]
				if names.all(func(n: String) -> bool: return n == ""):
					continue
				var allowed: Array = style_map.get(entry_key, [])
				assert_true(allowed.any(func(i: int) -> bool: return i != -1),
					"%s: %s:%s %s has no style" % [DeviceType.find_key(type), group["dict"], entry_key, names])
