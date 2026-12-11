@tool
class_name GaisFrames
extends RefCounted

## Frame helpers that follow Godot's own rules for Input.is_action_just_pressed:
## an event counts for the current process frame and for the NEXT physics step
## (or the current one when it arrives inside _physics_process).

## Give up waiting after this many process frames (e.g. physics never ticks)
const MAX_WAIT_FRAMES: int = 30


## [process frame, physics frame] an event that arrives now belongs to
static func event_frames() -> Array:
	var physics: int = Engine.get_physics_frames()
	if not Engine.is_in_physics_frame():
		physics += 1
	return [Engine.get_process_frames(), physics]


## true in the frame stored by event_frames() (process frame in _process,
## physics frame in _physics_process)
static func is_this_frame(frames: Array) -> bool:
	if frames.size() < 2:
		return false
	if Engine.is_in_physics_frame():
		return frames[1] == Engine.get_physics_frames()
	return frames[0] == Engine.get_process_frames()


## Calls callback once a press made now was visible in at least one _process and one
## _physics_process (used to release virtual presses such as combo actions).
static func call_when_seen(callback: Callable) -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		callback.call()
		return
	# Always wait for a whole physics step after the press, also when it was made
	# inside _physics_process (nodes earlier in that step have already run)
	var process_frame: int = Engine.get_process_frames()
	var physics_frame: int = Engine.get_physics_frames() + 1
	var start: int = process_frame
	var waiter: Dictionary = {}
	waiter["check"] = func() -> void:
		var seen: bool = Engine.get_process_frames() > process_frame and Engine.get_physics_frames() >= physics_frame
		if seen or Engine.get_process_frames() - start > MAX_WAIT_FRAMES:
			waiter.clear()
			if callback.is_valid():
				callback.call()
		else:
			tree.process_frame.connect(waiter["check"], CONNECT_ONE_SHOT)
	tree.process_frame.connect(waiter["check"], CONNECT_ONE_SHOT)


## Connects callback to the window_input signal of the root window and of every native
## (not embedded) sub window. window_input fires before the event is passed to the scene
## tree, so _input() of game nodes and set_input_as_handled() can't hide events from the
## plugin. Embedded sub windows get their events through the root window, so they are not
## connected (no double events). Turns off node._input() to avoid double events.
static func listen_to_window_input(node: Node, callback: Callable) -> void:
	node.set_process_input(false)
	var tree: SceneTree = node.get_tree() if node.is_inside_tree() else Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		node.set_process_input(true)  # fallback: classic _input()
		return
	_connect_window(tree.root, callback)
	for window: Node in tree.root.find_children("*", "Window", true, false):
		_connect_native_window(window as Window, callback)
	tree.node_added.connect(func(added: Node) -> void:
		if added is Window:
			_connect_native_window(added, callback))


static func _connect_native_window(window: Window, callback: Callable) -> void:
	if window != null and not window.is_embedded():
		_connect_window(window, callback)


static func _connect_window(window: Window, callback: Callable) -> void:
	if not window.window_input.is_connected(callback):
		window.window_input.connect(callback)
