extends Node

## Remembers action presses for a short time (input buffering).
## Example: the player presses jump a few frames before landing. Instead of
## Input.is_action_just_pressed("jump") the game asks:
##     if is_on_floor() and GaisInputBuffer.consume(&"jump"):
##         jump()
## Local multiplayer: every joined player (GaisLocalPlayers) has an own buffer, filled from the
## player's device and bindings:
##     if is_on_floor() and GaisInputBuffer.consume(&"jump", -1.0, player):
## Settings: Project Settings -> Gais -> Input Buffer (enabled, buffer_time, buffered_actions).

## No player: the single player buffer (InputMap, every device)
const GLOBAL: int = -1

## An action was pressed and is now buffered (single player buffer)
signal action_buffered(action: StringName)
## An action was pressed by a local player and is now in that player's buffer
signal player_action_buffered(player: int, action: StringName)

## Player (GLOBAL = single player) -> {action: Time.get_ticks_msec() of the last press}
var _pressed_ms: Dictionary[int, Dictionary] = {}
## Actions currently held (a held stick/key counts only once), single player buffer
var _held: Dictionary[StringName, bool] = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Listen to the root window BEFORE the scene tree gets the event: a game node that
	# marks it as handled in _input() can't hide it from the buffer
	GaisFrames.listen_to_window_input(self, handle_event)
	# GaisLocalPlayers is added after this autoload -> connect when all autoloads exist
	_connect_local_players.call_deferred()
	action_buffered.connect(func(action: StringName) -> void: _debug("Buffered %s" % action))
	player_action_buffered.connect(func(player: int, action: StringName) -> void:
		_debug("Buffered %s (P%d)" % [action, player + 1]))


## Prints only with Gais -> Input Buffer -> Debug Prints
func _debug(message: String) -> void:
	GaisSettings.debug_print(GaisSettings.DEBUG_INPUT_BUFFER, "GaisInputBuffer", message)


func _input(event: InputEvent) -> void:
	handle_event(event)


## Called for every input event (root window); public so tests or custom input sources can feed events
func handle_event(event: InputEvent) -> void:
	if event.is_echo() or event is InputEventMouseMotion or event is InputEventScreenDrag:
		return
	if not GaisSettings.get_bool(GaisSettings.BUFFER_ENABLED):
		return
	for action: StringName in _watched_actions():
		if not InputMap.event_is_action(event, action):
			continue
		if event.is_action_pressed(action):
			if not _held.get(action, false):
				_held[action] = true
				buffer_press(action)
		elif event.is_action_released(action):
			_held.erase(action)


## Buffer a press by hand (e.g. from an on-screen button). player: local player index,
## GLOBAL = single player buffer.
func buffer_press(action: StringName, player: int = GLOBAL) -> void:
	# Actions of a switched-off input context (GaisInput) are not buffered
	var gais_input: Node = get_node_or_null(^"/root/GaisInput") if is_inside_tree() else null
	if gais_input != null and not gais_input.is_action_enabled(action, player):
		return
	_pressed_ms.get_or_add(player, {})[action] = Time.get_ticks_msec()
	if player == GLOBAL:
		action_buffered.emit(action)
	else:
		player_action_buffered.emit(player, action)


## Was the action pressed within the window? (window < 0: Gais -> Input Buffer -> Buffer Time)
func is_buffered(action: StringName, window: float = -1.0, player: int = GLOBAL) -> bool:
	var age: float = get_age(action, player)
	if is_inf(age):
		return false
	if window < 0.0:
		window = GaisSettings.get_float(GaisSettings.BUFFER_TIME)
	return age <= window


## Like is_buffered(), but removes the press, so it is used only once
func consume(action: StringName, window: float = -1.0, player: int = GLOBAL) -> bool:
	if is_buffered(action, window, player):
		_pressed_ms[player].erase(action)
		_debug("Consumed %s%s" % [action, "" if player == GLOBAL else " (P%d)" % (player + 1)])
		return true
	return false


## Seconds since the last buffered press of the action (INF if there is none)
func get_age(action: StringName, player: int = GLOBAL) -> float:
	var presses: Dictionary = _pressed_ms.get(player, {})
	if not presses.has(action):
		return INF
	return (Time.get_ticks_msec() - int(presses[action])) / 1000.0


## Forget buffered presses: all actions or one, of one buffer (player, GLOBAL = single player)
func clear(action: StringName = &"", player: int = GLOBAL) -> void:
	if not _pressed_ms.has(player):
		return
	if action == &"":
		_pressed_ms.erase(player)
	else:
		_pressed_ms[player].erase(action)


## Forget the buffers of all players and the single player buffer
func clear_all() -> void:
	_pressed_ms.clear()


func _connect_local_players() -> void:
	var local_players: Node = get_node_or_null(^"/root/GaisLocalPlayers")
	if local_players == null:
		return
	if not local_players.player_action_pressed.is_connected(_on_player_action_pressed):
		local_players.player_action_pressed.connect(_on_player_action_pressed)
		local_players.player_left.connect(func(player: int, _device: int) -> void: clear(&"", player))


func _on_player_action_pressed(player: int, action: StringName) -> void:
	if not GaisSettings.get_bool(GaisSettings.BUFFER_ENABLED):
		return
	var watched: Array[StringName] = GaisSettings.get_actions(GaisSettings.BUFFER_ACTIONS)
	if watched.is_empty() or action in watched:
		buffer_press(action, player)


func _watched_actions() -> Array[StringName]:
	var actions: Array[StringName] = GaisSettings.get_actions(GaisSettings.BUFFER_ACTIONS)
	if actions.is_empty():
		actions = InputMap.get_actions()
	return actions
