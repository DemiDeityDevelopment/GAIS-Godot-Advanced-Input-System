@tool
class_name GaisInputText
extends RefCounted

## Turns [input=action] tags in a text into BBCode images of the action's current binding,
## e.g. "Press [input=jump] to jump" -> "Press [img=0x32]res://.../keyboard_space.png[/img] to jump".
## Used by GaisInputTextPrompt; call to_bbcode() yourself if you fill a RichTextLabel in code.
##
## Tag options (in any order after the action):
##   [input=jump player=2]  icon of local player 2 (default: single player / active device)
##   [input=jump style=1]   icon style index of the theme (e.g. outline)
##   [input=jump index=2]   the 2nd binding of the device type instead of the 1st
##   [input=jump text]      the readable name instead of the icon
##   [input=jump pressed=1] this style while the action is held (-1 = never switch)
## Without an icon (or with "text") the readable name is shown in brackets, e.g. [Space].

const NO_PLAYER: int = -1

static var _regex: RegEx = null


## text: source text (translate it before, e.g. with GaisTranslation.translate() or tr()). player: default local player index
## (NO_PLAYER = single player). icon_height: image height in pixels (0 = original size).
## pressed_style: style used while the action is held (-1 = keep style).
static func to_bbcode(text: String, player: int = NO_PLAYER, icon_height: int = 0, style: int = 0, pressed_style: int = -1) -> String:
	if not text.contains("[input="):
		return text
	if _regex == null:
		_regex = RegEx.create_from_string("\\[input=([^\\]\\s]+)([^\\]]*)\\]")
	var result: String = ""
	var last: int = 0
	for found: RegExMatch in _regex.search_all(text):
		result += text.substr(last, found.get_start() - last)
		result += _tag_to_bbcode(StringName(found.get_string(1)), _parse_options(found.get_string(2)), player, icon_height, style, pressed_style)
		last = found.get_end()
	return result + text.substr(last)


## Action names used in a text (to know which bindings matter)
static func get_actions(text: String) -> Array[StringName]:
	var result: Array[StringName] = []
	if _regex == null:
		_regex = RegEx.create_from_string("\\[input=([^\\]\\s]+)([^\\]]*)\\]")
	for found: RegExMatch in _regex.search_all(text):
		var action := StringName(found.get_string(1))
		if not result.has(action):
			result.append(action)
	return result


static func _parse_options(options_text: String) -> Dictionary:
	var options: Dictionary = {}
	for part: String in options_text.strip_edges().split(" ", false):
		var pair: PackedStringArray = part.split("=", true, 1)
		options[pair[0]] = pair[1] if pair.size() > 1 else "true"
	return options


static func _tag_to_bbcode(action: StringName, options: Dictionary, player: int, icon_height: int, style: int, pressed_style: int = -1) -> String:
	if options.has("player"):
		player = int(options.player) - 1  # tags count players from 1 like player_number
	if options.has("style"):
		style = int(options.style)
	if options.has("pressed"):
		pressed_style = int(options.pressed)
	if pressed_style >= 0 and is_action_held(action, player):
		style = pressed_style
	var event: InputEvent = find_event(action, player, maxi(1, int(options.get("index", "1"))) - 1)
	if event == null:
		return "[%s]" % GaisTranslation.translate(String(action))
	var device_type: int = _device_type(player)
	var device_manager: Node = _autoload(&"GaisDeviceManager")
	var readable: String = event.as_text().get_slice(" (", 0)
	var path: String = ""
	if device_manager != null:
		readable = device_manager.get_readable_name(event, device_type)
		path = device_manager.get_icon_path(event, style, true, device_type)
	readable = GaisTranslation.translate(readable)
	if options.has("text") or path == "" or not ResourceLoader.exists(path):
		return "[%s]" % readable
	var size: String = "=0x%d" % icon_height if icon_height > 0 else ""
	return "[img%s]%s[/img]" % [size, path]


## True while the action is held by the player (NO_PLAYER = single player via Input)
static func is_action_held(action: StringName, player: int = NO_PLAYER) -> bool:
	if not InputMap.has_action(action):
		return false
	if player >= 0:
		var local_players: Node = _autoload(&"GaisLocalPlayers")
		return local_players != null and local_players.has_player(player) and local_players.is_action_pressed(player, action)
	return Input.is_action_pressed(action)


## True if any [input=...] tag of the text uses the pressed= option
static func uses_pressed_option(text: String) -> bool:
	return text.contains(" pressed=")


## The binding shown for the action: the nth event of the device type the player (or the single
## player) is using. Keyboard/mouse while VR is active (VR sends no InputEvents).
static func find_event(action: StringName, player: int = NO_PLAYER, index: int = 0) -> InputEvent:
	var events: Array[InputEvent] = GaisActionBindings.get_events(action, player)
	var wants_joypad: bool = _uses_joypad(player)
	var matching: Array[InputEvent] = []
	for event: InputEvent in events:
		if event != null and not GaisActionBindings.is_unbound(event) and GaisActionBindings.is_joypad_event(event) == wants_joypad:
			matching.append(event)
	if index < matching.size():
		return matching[index]
	return null


static func _uses_joypad(player: int) -> bool:
	if player >= 0:
		var local_players: Node = _autoload(&"GaisLocalPlayers")
		if local_players != null and local_players.has_player(player):
			return not local_players.get_player(player).is_keyboard()
	var device_manager: Node = _autoload(&"GaisDeviceManager")
	return device_manager != null and device_manager.is_joypad_active()


static func _device_type(player: int) -> int:
	if player >= 0:
		var local_players: Node = _autoload(&"GaisLocalPlayers")
		if local_players != null and local_players.has_player(player):
			return local_players.get_device_type(player)
	var device_manager: Node = _autoload(&"GaisDeviceManager")
	if device_manager == null:
		return GaisDeviceThemeMapping.DeviceType.NONE
	if device_manager.is_vr_active():
		return GaisDeviceThemeMapping.DeviceType.KEYBOARD_MOUSE
	return device_manager.current_active_device


static func _autoload(autoload_name: StringName) -> Node:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return null
	return tree.root.get_node_or_null(NodePath(String(autoload_name)))
