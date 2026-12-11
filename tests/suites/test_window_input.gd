extends GaisTestCase

## The autoloads listen to the root window before the scene tree, so a game node that
## marks an event as handled in _input() can't hide it from them.

const ACTION: StringName = &"gais_wi_jump"


class Swallower extends Node:
	func _input(_event: InputEvent) -> void:
		get_viewport().set_input_as_handled()


func test_handled_events_still_reach_the_autoloads() -> void:
	var dm: Node = tree.root.get_node_or_null(^"GaisDeviceManager")
	var buffer: Node = tree.root.get_node_or_null(^"GaisInputBuffer")
	if dm == null or buffer == null:
		skip("GaisDeviceManager/GaisInputBuffer autoload missing")
		return
	InputMap.add_action(ACTION)
	InputMap.action_add_event(ACTION, key(KEY_F9, false))
	var swallower := Swallower.new()
	tree.root.add_child(swallower)
	var was_keyboard: bool = dm.is_using_keyboard
	dm.is_using_keyboard = false
	Input.parse_input_event(key(KEY_F9))
	await tree.process_frame
	var switched: bool = dm.is_using_keyboard
	var buffered: bool = buffer.is_buffered(ACTION)
	Input.parse_input_event(key(KEY_F9, false))
	await tree.process_frame
	swallower.free()
	buffer.consume(ACTION)
	InputMap.erase_action(ACTION)
	dm.is_using_keyboard = was_keyboard
	assert_true(switched, "GaisDeviceManager saw the key")
	assert_true(buffered, "GaisInputBuffer saw the key")


func test_native_sub_windows_are_heard_too() -> void:
	var dm: Node = tree.root.get_node_or_null(^"GaisDeviceManager")
	if dm == null:
		skip("GaisDeviceManager autoload missing")
		return
	var embedding: bool = tree.root.gui_embed_subwindows
	tree.root.gui_embed_subwindows = false
	var window := Window.new()
	window.size = Vector2i(64, 64)
	tree.root.add_child(window)
	var native: bool = not window.is_embedded()
	var connected: bool = window.window_input.is_connected(dm.handle_event)
	window.free()
	tree.root.gui_embed_subwindows = embedding
	var embedded_window := Window.new()
	tree.root.add_child(embedded_window)
	var embedded_connected: bool = embedded_window.window_input.is_connected(dm.handle_event)
	var is_embedded: bool = embedded_window.is_embedded()
	embedded_window.free()
	if not native:
		skip("no native windows here")
		return
	assert_true(connected, "native window is heard")
	if is_embedded:
		assert_false(embedded_connected, "embedded window comes through the root (no double events)")
