extends GaisTestCase

## Duplicate marker on rebinding slots (GaisPromptKeyButton) and the GaisDuplicateMarker helper.

const KEY_BUTTON_SCENE: String = "res://addons/gais_godot_advanced_input_system/ui/components/prompt_key_button.tscn"

var _saved: Variant


func before_each() -> void:
	_saved = GaisSettings.get_value(GaisSettings.INPUT_HIGHLIGHT_DUPLICATES)
	GaisSettings.set_value(GaisSettings.INPUT_HIGHLIGHT_DUPLICATES, true)


func after_each() -> void:
	GaisSettings.set_value(GaisSettings.INPUT_HIGHLIGHT_DUPLICATES, _saved)


func _make_button(allow_rebind: bool) -> GaisPromptKeyButton:
	var button: GaisPromptKeyButton = load(KEY_BUTTON_SCENE).instantiate()
	tree.root.add_child(button)
	button.setup(key(KEY_SPACE), false, allow_rebind, 0, 0, 1, true)
	return button


func test_marker_on_and_off() -> void:
	var control := Control.new()
	tree.root.add_child(control)
	GaisDuplicateMarker.set_marked(control, true, Color.RED)
	assert_true(GaisDuplicateMarker.is_marked(control))
	GaisDuplicateMarker.set_marked(control, true, Color.BLUE)
	assert_eq(control.get_child_count(true), 1, "marker node is reused")
	GaisDuplicateMarker.set_marked(control, false, Color.RED)
	assert_false(GaisDuplicateMarker.is_marked(control))
	control.free()


func test_rebind_slot_marked_when_duplicate() -> void:
	var button: GaisPromptKeyButton = _make_button(true)
	button.set_overlap_count(2)
	assert_true(GaisDuplicateMarker.is_marked(button), "duplicate slot is marked")
	button.set_overlap_count(1)
	assert_false(GaisDuplicateMarker.is_marked(button), "unique slot is not marked")
	button.free()


func test_setting_off_disables_marker() -> void:
	GaisSettings.set_value(GaisSettings.INPUT_HIGHLIGHT_DUPLICATES, false)
	var button: GaisPromptKeyButton = _make_button(true)
	button.set_overlap_count(3)
	assert_false(GaisDuplicateMarker.is_marked(button))
	button.free()


func test_visual_keyboard_button_never_marked() -> void:
	var button: GaisPromptKeyButton = _make_button(false)
	button.set_overlap_count(2)
	assert_false(GaisDuplicateMarker.is_marked(button))
	button.free()
