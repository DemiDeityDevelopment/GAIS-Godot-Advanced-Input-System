@tool
class_name GaisActionBindings
extends RefCounted

## Binding and save logic of the rebinding menus, without any UI: read the events of an
## action (single player = InputMap, local player = GaisLocalPlayers), store changed events,
## reset to the project defaults and compare events. GaisMultiInputComboPrompt only shows
## the slots and calls these functions.

const SETTING_INPUT_PREFIX: String = "input/"
const NO_PLAYER: int = -1
## Group of the SingleInputPrompts that are refreshed after an InputMap change
const GRP_SINGLE_PROMPTS: StringName = &"single_input_prompts"


# ==============================================================================
# --- EVENTS ---
# ==============================================================================

static func is_joypad_event(event: InputEvent) -> bool:
	return event is InputEventJoypadButton or event is InputEventJoypadMotion


## An empty slot (no key / no button)
static func create_empty(is_joypad: bool) -> InputEvent:
	if is_joypad:
		var button := InputEventJoypadButton.new()
		button.button_index = JOY_BUTTON_INVALID
		return button
	var key := InputEventKey.new()
	key.physical_keycode = KEY_NONE
	return key


static func is_unbound(event: InputEvent) -> bool:
	if event is InputEventKey:
		return event.physical_keycode == KEY_NONE and event.keycode == KEY_NONE
	if event is InputEventJoypadButton:
		return event.button_index == JOY_BUTTON_INVALID
	return false


## Same text for the same input (key, button, axis direction + modifiers), used for duplicates
static func event_hash(event: InputEvent) -> String:
	var hash_str: String = "unknown"
	var mods: String = ""
	if event is InputEventWithModifiers:
		if event.shift_pressed: mods += "S"
		if event.ctrl_pressed: mods += "C"
		if event.alt_pressed: mods += "A"
		if event.meta_pressed: mods += "M"
	if event is InputEventKey:
		var key: int = event.physical_keycode
		if key == 0:
			key = event.keycode
		hash_str = "key_" + str(key)
	elif event is InputEventMouseButton:
		hash_str = "mouse_" + str(event.button_index)
	elif event is InputEventJoypadButton:
		hash_str = "joy_btn_" + str(event.button_index)
	elif event is InputEventJoypadMotion:
		hash_str = "joy_axis_" + str(event.axis) + "_" + str(1 if event.axis_value > 0 else -1)
	if mods != "":
		hash_str += "_" + mods
	return hash_str


## Only the events of one device type (controller or keyboard/mouse)
static func filter_device(events: Array[InputEvent], wants_joypad: bool) -> Array[InputEvent]:
	var result: Array[InputEvent] = []
	for event: InputEvent in events:
		if is_joypad_event(event) == wants_joypad:
			result.append(event)
	return result


# ==============================================================================
# --- READ ---
# ==============================================================================

## The action's events: of the local player (own bindings) or of the InputMap (NO_PLAYER)
static func get_events(action: StringName, player: int = NO_PLAYER) -> Array[InputEvent]:
	var players: Node = _local_players(player)
	if players != null:
		return players.get_action_events(player, action)
	var result: Array[InputEvent] = []
	if InputMap.has_action(action):
		result = InputMap.action_get_events(action)
	return result


## The defaults from Project Settings -> Input Map (copies), optionally of one device type
static func get_project_defaults(action: StringName, wants_joypad: Variant = null) -> Array[InputEvent]:
	var result: Array[InputEvent] = []
	var setting: Variant = ProjectSettings.get_setting(SETTING_INPUT_PREFIX + String(action))
	if not (setting is Dictionary and setting.has("events")):
		return result
	for event: Variant in setting["events"]:
		if event is InputEvent and (wants_joypad == null or is_joypad_event(event) == wants_joypad):
			result.append(event.duplicate())
	return result


## true if the bound events (empty slots ignored) are exactly the project's defaults
static func matches_project_defaults(action: StringName, events: Array[InputEvent]) -> bool:
	return _bound_hashes(events) == _bound_hashes(get_project_defaults(action))


# ==============================================================================
# --- WRITE ---
# ==============================================================================

## Stores the action's new events. Back to the project defaults (e.g. after a reset) ->
## the saved entry is deleted instead of saving a copy of the defaults, so later changes
## of the defaults reach the player. save: write to the save profile.
static func store(action: StringName, events: Array[InputEvent], player: int = NO_PLAYER, save: bool = true) -> void:
	if action == &"":
		return
	var is_default: bool = matches_project_defaults(action, events)
	var players: Node = _local_players(player)
	if players != null:
		if is_default:
			players.reset_action(player, action, save)
		else:
			players.set_action_events(player, action, events, save)
		return
	apply_to_inputmap(action, events)
	if not save:
		return
	if is_default:
		GaisPlayerInputSaveData.get_instance().erase_action(action)
	else:
		GaisPlayerInputSaveData.get_instance().save_action(String(action), InputMap.action_get_events(action))


## Back to the project defaults; the saved entry is deleted
static func reset(action: StringName, player: int = NO_PLAYER, save: bool = true) -> void:
	var players: Node = _local_players(player)
	if players != null:
		players.reset_action(player, action, save)
		return
	apply_to_inputmap(action, get_project_defaults(action))
	if save:
		GaisPlayerInputSaveData.get_instance().erase_action(action)


## Replaces the action's InputMap events and refreshes everything that shows or reads them
static func apply_to_inputmap(action: StringName, events: Array[InputEvent]) -> void:
	if not InputMap.has_action(action):
		return
	InputMap.action_erase_events(action)
	for event: InputEvent in events:
		InputMap.action_add_event(action, event)
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return
	tree.call_group(GRP_SINGLE_PROMPTS, &"update_visual")
	# Players without own bindings use the InputMap -> let GaisLocalPlayers pick it up now
	var players: Node = tree.root.get_node_or_null(^"GaisLocalPlayers")
	if players != null:
		players.refresh_bindings()


# ==============================================================================
# --- HELPERS ---
# ==============================================================================

static func _bound_hashes(events: Array[InputEvent]) -> Array[String]:
	var result: Array[String] = []
	for event: InputEvent in events:
		if event != null and not is_unbound(event):
			result.append(event_hash(event))
	result.sort()
	return result


## GaisLocalPlayers autoload, only if player is a joined local player
static func _local_players(player: int) -> Node:
	if player < 0:
		return null
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return null
	var node: Node = tree.root.get_node_or_null(^"GaisLocalPlayers")
	return node if node != null and node.has_player(player) else null
