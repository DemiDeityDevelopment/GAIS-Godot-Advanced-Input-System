extends GaisTestCase

## Every script, scene and resource of the plugin loads without errors.

const ROOT: String = "res://addons/gais_godot_advanced_input_system/"
const SKIP_DIRS: PackedStringArray = ["kenney_input-prompts_1.5"]


func test_all_files_load() -> void:
	var files: PackedStringArray = _collect(ROOT)
	assert_true(files.size() > 20, "found %d files" % files.size())
	for path: String in files:
		var resource: Resource = load(path)
		assert_true(resource != null, "could not load " + path)
		if resource is GDScript:
			assert_true(resource.can_instantiate() or resource.is_abstract(), "script has errors: " + path)
		elif resource is PackedScene:
			assert_true(resource.can_instantiate(), "scene broken: " + path)


func test_plugin_paths_exist() -> void:
	assert_true(ResourceLoader.exists(GaisDeviceThemeMapping.DEFAULT_PATH), "GaisDeviceThemeMapping.DEFAULT_PATH")
	assert_true(ResourceLoader.exists(GaisComboLibrary.DEFAULT_PATH), "GaisComboLibrary.DEFAULT_PATH")
	for setting: String in [GaisSettings.DEVICE_MAPPING, GaisSettings.COMBO_LIBRARY]:
		assert_true(ResourceLoader.exists(str(GaisSettings.get_value(setting))), setting)


func test_legacy_autoload_detection() -> void:
	var plugin: GDScript = load(ROOT + "plugin.gd")
	var own_uid: String = ResourceUID.id_to_text(ResourceLoader.get_resource_uid(ROOT + "core/local_players.gd"))
	assert_true(plugin.is_legacy_autoload_value("*" + ROOT + "core/player_manager.gd"), "old res:// path")
	assert_true(plugin.is_legacy_autoload_value("*uid://bq8q5cxfpw5g1"), "uid of a deleted file")
	assert_true(plugin.is_legacy_autoload_value("*" + own_uid), "uid inside the plugin")
	assert_false(plugin.is_legacy_autoload_value("*res://game/player_manager.gd"), "a game's own autoload stays")


func test_plugin_files_reference_only_plugin_files() -> void:
	# The plugin is installed alone (Asset Store zip): no scene or resource may point outside its folder,
	# e.g. to the project's res://icon.svg
	for path: String in _collect(ROOT):
		if path.ends_with(".gd"):
			continue
		var text: String = FileAccess.get_file_as_string(path)
		var regex := RegEx.create_from_string("path=\"(res://[^\"]+)\"")
		for found: RegExMatch in regex.search_all(text):
			var target: String = found.get_string(1)
			assert_true(target.begins_with(ROOT), "%s points outside the plugin: %s" % [path.get_file(), target])


func _collect(dir: String) -> PackedStringArray:
	var result := PackedStringArray()
	for file: String in DirAccess.get_files_at(dir):
		if file.ends_with(".gd") or file.ends_with(".tscn") or file.ends_with(".tres"):
			result.append(dir + file)
	for sub: String in DirAccess.get_directories_at(dir):
		if not SKIP_DIRS.has(sub):
			result.append_array(_collect(dir + sub + "/"))
	return result


func test_demo_scenes_run() -> void:
	# Instantiates the demo scenes for a few frames (script errors show up in the output)
	for path: String in [ROOT + "ui/visual/keyboard_and_mouse/visual_keyboard_and_mouse.tscn", ROOT + "demo/demo.tscn", ROOT + "demo/split_screen_demo.tscn"]:
		var scene: Node = load(path).instantiate()
		tree.root.add_child(scene)
		for i: int in 3:
			await tree.process_frame
		assert_true(is_instance_valid(scene), path)
		scene.queue_free()
		await tree.process_frame
