extends Node

## Local multiplayer (split screen / couch co-op): assigns devices to players and
## reads actions per player.
##
## Godot's InputMap does not know players: Input.is_action_pressed("jump") is true
## if ANY device presses jump. GaisLocalPlayers keeps one device per player
## (a controller or keyboard + mouse) and answers per player:
##     GaisLocalPlayers.start_joining()                  # e.g. in the lobby
##     GaisLocalPlayers.player_joined.connect(_spawn)     # (player, device)
##     var dir := GaisLocalPlayers.get_vector(player, &"left", &"right", &"up", &"down")
##     if GaisLocalPlayers.is_action_just_pressed(player, &"jump"): ...
## Players keep their slot (index) when others leave, so split screen positions stay.
## The player who joined first is the admin (get_admin_player / is_admin), e.g. for buttons
## only one player may use (quit game, settings). If the admin leaves, the next player in
## join order becomes admin and keeps their slot.
## Settings: Project Settings -> Gais -> Local Players.

## Device id of the keyboard + mouse player
const KEYBOARD: int = GaisLocalPlayer.KEYBOARD
## Returned for events that belong to no device (e.g. touch) and for failed joins
const NO_PLAYER: int = -1
const _NO_DEVICE: int = -100

signal player_joined(player: int, device: int)
signal player_left(player: int, device: int)
## The player's controller was disconnected; the slot is kept
signal player_device_lost(player: int, device: int)
## The same controller is back
signal player_device_restored(player: int, device: int)
signal joining_changed(enabled: bool)
## The player's key bindings changed (set_action_events, reset_action, set_player_profile)
signal player_bindings_changed(player: int)
## Another player became admin (NO_PLAYER = nobody has joined)
signal admin_changed(player: int)
## An action became pressed for a player (own device and bindings; also combo actions).
## GaisInputBuffer uses it for per-player buffering.
signal player_action_pressed(player: int, action: StringName)

## Slot index -> GaisLocalPlayer (missing = free slot)
var _players: Dictionary[int, GaisLocalPlayer] = {}
var _joining: bool = false
var _join_counter: int = 0
var _admin: int = NO_PLAYER
## "player:action" -> {source_key: strength}
var _strengths: Dictionary[String, Dictionary] = {}
## "player:action" -> [process_frame, physics_frame] of the last press / release
var _pressed_frames: Dictionary[String, Array] = {}
var _released_frames: Dictionary[String, Array] = {}
## Speed-up: player -> {input key ("b0", "a1", "kp87", ...) -> actions bound to it}.
## Rebuilt when bindings change, the InputMap changes size, after refresh_bindings(), and
## once per frame (so InputMap edits by game code count from the next frame on).
var _index: Dictionary[int, Dictionary] = {}
var _index_stamp: Array = []
var _bindings_version: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Listen to the root window BEFORE the scene tree gets the event: a game node that
	# marks it as handled in _input() can't hide it from the players
	GaisFrames.listen_to_window_input(self, handle_event)
	if not Input.joy_connection_changed.is_connected(_on_joy_connection_changed):
		Input.joy_connection_changed.connect(_on_joy_connection_changed)
	_connect_debug_prints()
	if GaisSettings.get_bool(GaisSettings.PLAYERS_JOIN_ON_START):
		start_joining()


## Prints only with Gais -> Local Players -> Debug Prints (checked on every event)
func _connect_debug_prints() -> void:
	var device_text := func(device: int) -> String:
		return "keyboard + mouse" if device == KEYBOARD else "joypad %d (%s)" % [device, Input.get_joy_name(device)]
	player_joined.connect(func(player: int, device: int) -> void:
		_debug("P%d joined with %s, profile '%s'" % [player + 1, device_text.call(device), get_player_profile(player)]))
	player_left.connect(func(player: int, device: int) -> void:
		_debug("P%d left (%s)" % [player + 1, device_text.call(device)]))
	player_device_lost.connect(func(player: int, device: int) -> void:
		_debug("P%d lost their controller (%s)" % [player + 1, device_text.call(device)]))
	player_device_restored.connect(func(player: int, device: int) -> void:
		_debug("P%d reconnected (%s)" % [player + 1, device_text.call(device)]))
	joining_changed.connect(func(enabled: bool) -> void: _debug("Joining %s" % ("on" if enabled else "off")))
	admin_changed.connect(func(player: int) -> void:
		_debug("Admin: %s" % ("P%d" % (player + 1) if player != NO_PLAYER else "nobody")))
	player_bindings_changed.connect(func(player: int) -> void:
		_debug("P%d bindings changed (profile '%s')" % [player + 1, get_player_profile(player)]))


func _debug(message: String) -> void:
	GaisSettings.debug_print(GaisSettings.DEBUG_LOCAL_PLAYERS, "GaisLocalPlayers", message)


func _input(event: InputEvent) -> void:
	handle_event(event)


# ==============================================================================
# --- JOINING / LEAVING ---
# ==============================================================================

## While joining is on, a device that presses the join action becomes a new player.
func start_joining() -> void:
	set_joining(true)


func stop_joining() -> void:
	set_joining(false)


func set_joining(enabled: bool) -> void:
	if _joining == enabled:
		return
	_joining = enabled
	joining_changed.emit(enabled)


func is_joining() -> bool:
	return _joining


func get_max_players() -> int:
	return maxi(1, GaisSettings.get_int(GaisSettings.PLAYERS_MAX))


## Adds a player for the device (joypad id or KEYBOARD) in the lowest free slot.
## Returns the player index, or NO_PLAYER if all slots are taken, the device has
## already joined or the keyboard may not join.
func join(device: int) -> int:
	if device == _NO_DEVICE or get_player_for_device(device) != NO_PLAYER:
		return NO_PLAYER
	if device == KEYBOARD and not GaisSettings.get_bool(GaisSettings.PLAYERS_KEYBOARD_CAN_JOIN):
		return NO_PLAYER
	for index: int in get_max_players():
		if not _players.has(index):
			var player := GaisLocalPlayer.new(index, device)
			player.connected = device == KEYBOARD or device in Input.get_connected_joypads()
			player.join_order = _join_counter
			_join_counter += 1
			_players[index] = player
			# Profile before the signal, so GaisComboManager loads the player's combos right away
			var prefix: String = str(GaisSettings.get_value(GaisSettings.PLAYERS_PROFILE_PREFIX))
			if prefix != "":
				_apply_profile(index, prefix + str(player.get_number()))
			_invalidate_index()
			refresh_controller_light(index)
			player_joined.emit(index, device)
			_update_admin()
			return index
	return NO_PLAYER


## Lights the player's controller LED (if it has one) in GaisLocalPlayer.color.
## Automatic on join / reconnect (setting gais/local_players/controller_light); call it again
## after changing the player's color.
func refresh_controller_light(player: int) -> void:
	if not _players.has(player) or not GaisSettings.get_bool(GaisSettings.PLAYERS_CONTROLLER_LIGHT):
		return
	var local_player: GaisLocalPlayer = _players[player]
	if local_player.is_keyboard() or not local_player.connected or not Input.has_joy_light(local_player.device):
		return
	Input.set_joy_light(local_player.device, local_player.color)


## Removes the player. Other players keep their index.
func leave(player: int) -> bool:
	if not _players.has(player):
		return false
	var device: int = _players[player].device
	_players.erase(player)
	_clear_player_state(player)
	_invalidate_index()
	player_left.emit(player, device)
	_update_admin()
	return true


func leave_all() -> void:
	for index: int in get_player_indices():
		leave(index)


## The player who joined first among the current players (NO_PLAYER if nobody joined)
func get_admin_player() -> int:
	var admin: int = NO_PLAYER
	var best: int = 0
	for index: int in _players:
		if admin == NO_PLAYER or _players[index].join_order < best:
			admin = index
			best = _players[index].join_order
	return admin


func is_admin(player: int) -> bool:
	return player != NO_PLAYER and player == get_admin_player()


func _update_admin() -> void:
	var admin: int = get_admin_player()
	if admin != _admin:
		_admin = admin
		admin_changed.emit(admin)


## Gives the player another device (e.g. "press a button on your new controller").
func set_player_device(player: int, device: int) -> bool:
	if not _players.has(player) or device == _NO_DEVICE:
		return false
	var other: int = get_player_for_device(device)
	if other != NO_PLAYER and other != player:
		return false
	_players[player].device = device
	_players[player].connected = device == KEYBOARD or device in Input.get_connected_joypads()
	_clear_player_state(player)
	return true


# ==============================================================================
# --- QUERIES ---
# ==============================================================================

func get_player_count() -> int:
	return _players.size()


## Indices of all joined players, sorted
func get_player_indices() -> Array[int]:
	var result: Array[int] = []
	result.assign(_players.keys())
	result.sort()
	return result


func has_player(player: int) -> bool:
	return _players.has(player)


func get_player(player: int) -> GaisLocalPlayer:
	return _players.get(player, null)


func get_players() -> Array[GaisLocalPlayer]:
	var result: Array[GaisLocalPlayer] = []
	for index: int in get_player_indices():
		result.append(_players[index])
	return result


## Device of the player, or _NO_DEVICE (-100) if the slot is free
func get_player_device(player: int) -> int:
	return _players[player].device if _players.has(player) else _NO_DEVICE


func get_player_for_device(device: int) -> int:
	for index: int in _players:
		if _players[index].device == device:
			return index
	return NO_PLAYER


## Which player an InputEvent belongs to (NO_PLAYER if its device has not joined)
func get_player_for_event(event: InputEvent) -> int:
	return get_player_for_device(get_event_device(event))


## For _unhandled_input in player scripts: if not GaisLocalPlayers.is_event_for_player(event, player): return
func is_event_for_player(event: InputEvent, player: int) -> bool:
	return has_player(player) and get_event_device(event) == _players[player].device


## Device id of an event: joypad id, KEYBOARD for keyboard/mouse, -100 for others
static func get_event_device(event: InputEvent) -> int:
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		return event.device
	if event is InputEventKey or event is InputEventMouse:
		return KEYBOARD
	return _NO_DEVICE


## Device type of the player for icons, e.g.
## GaisDeviceManager.get_icon_path(event, style, true, GaisLocalPlayers.get_device_type(player))
func get_device_type(player: int) -> GaisDeviceThemeMapping.DeviceType:
	if not _players.has(player):
		return GaisDeviceThemeMapping.DeviceType.NONE
	if _players[player].is_keyboard():
		return GaisDeviceThemeMapping.DeviceType.KEYBOARD_MOUSE
	var device_manager: Node = _autoload(&"GaisDeviceManager")
	if device_manager == null:
		return GaisDeviceThemeMapping.DeviceType.NONE
	# Disconnected controller: Godot knows nothing about it -> fallback controller icons
	if not _players[player].device in Input.get_connected_joypads():
		return device_manager.theme_db.controller_fallback_device
	return device_manager.get_controller_family(_players[player].device)


# ==============================================================================
# --- ACTIONS PER PLAYER ---
# ==============================================================================

func is_action_pressed(player: int, action: StringName) -> bool:
	return get_action_strength(player, action) > 0.0


func is_action_just_pressed(player: int, action: StringName) -> bool:
	return _is_this_frame(_pressed_frames.get(_key(player, action), []))


func is_action_just_released(player: int, action: StringName) -> bool:
	return _is_this_frame(_released_frames.get(_key(player, action), []))


## 0..1, like Input.get_action_strength: the strongest input of the player bound to
## the action, rescaled from the action's deadzone to 1
func get_action_strength(player: int, action: StringName) -> float:
	var raw: float = get_action_raw_strength(player, action)
	if raw <= 0.0 or raw >= 1.0 or not InputMap.has_action(action):
		return raw
	return clampf(inverse_lerp(InputMap.action_get_deadzone(action), 1.0, raw), 0.0, 1.0)


## 0..1 without deadzone rescaling (stick: how far it is pushed)
func get_action_raw_strength(player: int, action: StringName) -> float:
	var sources: Dictionary = _strengths.get(_key(player, action), {})
	var strength: float = 0.0
	for value: float in sources.values():
		strength = maxf(strength, value)
	return strength


func get_axis(player: int, negative_action: StringName, positive_action: StringName) -> float:
	return get_action_strength(player, positive_action) - get_action_strength(player, negative_action)


## Like Input.get_vector, for one player. deadzone < 0 = average of the actions' deadzones.
func get_vector(player: int, negative_x: StringName, positive_x: StringName, negative_y: StringName, positive_y: StringName, deadzone: float = -1.0) -> Vector2:
	var vector := Vector2(
		get_action_raw_strength(player, positive_x) - get_action_raw_strength(player, negative_x),
		get_action_raw_strength(player, positive_y) - get_action_raw_strength(player, negative_y))
	if deadzone < 0.0:
		deadzone = 0.0
		var count: int = 0
		for action: StringName in [negative_x, positive_x, negative_y, positive_y]:
			if InputMap.has_action(action):
				deadzone += InputMap.action_get_deadzone(action)
				count += 1
		deadzone = deadzone / count if count > 0 else 0.0
	var length: float = vector.length()
	if length <= deadzone:
		return Vector2.ZERO
	if deadzone <= 0.0:
		return vector.limit_length(1.0)
	# Rescale like Input.get_vector: deadzone..1 -> 0..1
	return vector.normalized() * inverse_lerp(deadzone, 1.0, minf(length, 1.0))


## Vibrates the player's controller (nothing for keyboard players). Uses the
## Vibration settings of the Device Manager.
func vibrate(player: int, weak: float, strong: float, duration: float) -> void:
	if not _players.has(player) or _players[player].is_keyboard():
		return
	var device_manager: Node = _autoload(&"GaisDeviceManager")
	if device_manager:
		device_manager.vibrate(weak, strong, duration, _players[player].device)


func play_haptic(player: int, pattern: GaisHapticPattern) -> void:
	if not _players.has(player) or _players[player].is_keyboard():
		return
	var device_manager: Node = _autoload(&"GaisDeviceManager")
	if device_manager:
		device_manager.play_haptic(pattern, _players[player].device)


# ==============================================================================
# --- OWN KEY BINDINGS PER PLAYER ---
# ==============================================================================

## Save profile of the player ("" = none)
func get_player_profile(player: int) -> String:
	return _players[player].profile if _players.has(player) else ""


## Gives the player a save profile (created if missing) and loads its key bindings and
## combos. "" = no profile: InputMap bindings, library combos, nothing is saved.
func set_player_profile(player: int, profile: String) -> bool:
	if not _players.has(player):
		return false
	if not _apply_profile(player, profile):
		return false
	var combo_manager: Node = _autoload(&"GaisComboManager")
	if combo_manager and combo_manager.has_player(player):
		combo_manager.reload_saved_sequences(player)
	_invalidate_index()
	player_bindings_changed.emit(player)
	return true


func _apply_profile(player: int, profile: String) -> bool:
	var local_player: GaisLocalPlayer = _players[player]
	if profile != "" and not GaisProfiles.has_profile(profile) and not GaisProfiles.create_profile(profile):
		return false
	local_player.profile = profile
	local_player.bindings.clear()
	if profile != "":
		var saves: GaisPlayerInputSaveData = GaisPlayerInputSaveData.get_instance(profile)
		for action: StringName in saves.get_saved_actions():
			if InputMap.has_action(action):
				local_player.bindings[action] = saves.get_saved_action(action).duplicate()
	_clear_player_state(player)
	_invalidate_index()
	return true


## The player's events for an action: own bindings, otherwise the InputMap
func get_action_events(player: int, action: StringName) -> Array[InputEvent]:
	var result: Array[InputEvent] = []
	if _players.has(player) and _players[player].bindings.has(action):
		result.assign(_players[player].bindings[action])
	elif InputMap.has_action(action):
		result.assign(InputMap.action_get_events(action))
	return result


## true if the player changed this action (own bindings)
func has_own_events(player: int, action: StringName) -> bool:
	return _players.has(player) and _players[player].bindings.has(action)


## Sets the player's own events for an action. save = store them in the player's profile.
func set_action_events(player: int, action: StringName, events: Array, save: bool = true) -> void:
	if not _players.has(player):
		return
	var copies: Array[InputEvent] = []
	for event: InputEvent in events:
		copies.append(event.duplicate())
	_players[player].bindings[action] = copies
	if save and _players[player].profile != "":
		GaisPlayerInputSaveData.get_instance(_players[player].profile).save_action(action, copies)
	_clear_action_state(player, action)
	_invalidate_index()
	player_bindings_changed.emit(player)


## Back to the InputMap events (the saved change is deleted)
func reset_action(player: int, action: StringName, save: bool = true) -> void:
	if not _players.has(player):
		return
	_players[player].bindings.erase(action)
	if save and _players[player].profile != "":
		GaisPlayerInputSaveData.get_instance(_players[player].profile).erase_action(action)
	_clear_action_state(player, action)
	_invalidate_index()
	player_bindings_changed.emit(player)


func reset_all_actions(player: int, save: bool = true) -> void:
	if not _players.has(player):
		return
	for action: StringName in _players[player].bindings.keys():
		reset_action(player, action, save)


## Is the event a press of the action for this player (with the player's bindings)?
## The event's device must belong to the player.
func event_presses_action(player: int, event: InputEvent, action: StringName) -> bool:
	if not is_event_for_player(event, player):
		return false
	return _event_strength(player, event, action) > 0.0


## Presses the action for the player for one frame (used by GaisComboManager for combo actions)
func press_action(player: int, action: StringName) -> void:
	if not _players.has(player):
		return
	var key: String = _key(player, action)
	var sources: Dictionary = _strengths.get_or_add(key, {})
	var was_pressed: bool = is_action_pressed(player, action)
	sources["virtual"] = 1.0
	if not was_pressed:
		_pressed_frames[key] = _frames()
		player_action_pressed.emit(player, action)
	# Stays pressed until one _process and one _physics_process have seen it
	GaisFrames.call_when_seen(_release_virtual.bind(player, action))


func _release_virtual(player: int, action: StringName) -> void:
	var key: String = _key(player, action)
	if not _strengths.has(key) or not _strengths[key].has("virtual"):
		return
	_strengths[key].erase("virtual")
	if not is_action_pressed(player, action):
		_released_frames[key] = _frames()


func _clear_action_state(player: int, action: StringName) -> void:
	var key: String = _key(player, action)
	_strengths.erase(key)
	_pressed_frames.erase(key)
	_released_frames.erase(key)


# ==============================================================================
# --- EVENT HANDLING ---
# ==============================================================================

## Normally called from _input; public so tests or custom input sources can feed events.
## Returns true if the event made a player join or leave.
func handle_event(event: InputEvent) -> bool:
	if event is InputEventMouseMotion or event.is_echo():
		return false
	var device: int = get_event_device(event)
	if device == _NO_DEVICE:
		return false
	var player: int = get_player_for_device(device)

	if player == NO_PLAYER:
		var join_action: StringName = StringName(GaisSettings.get_value(GaisSettings.PLAYERS_JOIN_ACTION))
		if _joining and _is_pressed_action(event, join_action):
			# The join press itself does not count as an action press of the new player
			return join(device) != NO_PLAYER
		return false

	var leave_action: StringName = StringName(GaisSettings.get_value(GaisSettings.PLAYERS_LEAVE_ACTION))
	if _is_pressed_action(event, leave_action):
		leave(player)
		return true

	_update_state(player, event)
	return false


func _is_pressed_action(event: InputEvent, action: StringName) -> bool:
	return action != &"" and InputMap.has_action(action) and event.is_action_pressed(action)


func _update_state(player: int, event: InputEvent) -> void:
	var source: String = GaisEventMatch.source_key(event)
	# Only the actions that have a binding for this button/axis/key (not all InputMap actions)
	for action: StringName in _candidate_actions(player, event):
		# Raw value (sticks/triggers), the deadzone is applied in get_action_strength/get_vector
		var strength: float = _event_strength(player, event, action)
		if strength < 0.0:
			continue
		var key: String = _key(player, action)
		var was_pressed: bool = is_action_pressed(player, action)
		var sources: Dictionary = _strengths.get_or_add(key, {})
		if strength > 0.0:
			sources[source] = strength
		else:
			sources.erase(source)
		var now_pressed: bool = is_action_pressed(player, action)
		if now_pressed and not was_pressed:
			_pressed_frames[key] = _frames()
			player_action_pressed.emit(player, action)
		elif was_pressed and not now_pressed:
			_released_frames[key] = _frames()


## -1 = the event is not bound to the action (for this player), otherwise its raw
## strength: 0 = released / below the deadzone, up to 1. Uses the player's own bindings.
func _event_strength(player: int, event: InputEvent, action: StringName) -> float:
	var deadzone: float = InputMap.action_get_deadzone(action) if InputMap.has_action(action) else 0.5
	var result: float = -1.0
	for binding: InputEvent in get_action_events(player, action):
		result = maxf(result, GaisEventMatch.binding_strength(binding, event, deadzone))
	return result



func _invalidate_index() -> void:
	_bindings_version += 1


## Call after changing InputMap events by code, so players use them in the same frame
## (otherwise they are picked up in the next frame)
func refresh_bindings() -> void:
	_invalidate_index()


## Actions of the player that have a binding which can match the event
func _candidate_actions(player: int, event: InputEvent) -> Array:
	var stamp: Array = [Engine.get_process_frames(), InputMap.get_actions().size(), _bindings_version]
	if stamp != _index_stamp:
		_index.clear()
		_index_stamp = stamp
	if not _index.has(player):
		_index[player] = _build_index(player)
	var index: Dictionary = _index[player]
	var keys: Array[String] = GaisEventMatch.event_index_keys(event)
	if keys.size() == 1:
		return index.get(keys[0], [])
	var result: Array = []
	for index_key: String in keys:
		for action: StringName in index.get(index_key, []):
			if not result.has(action):
				result.append(action)
	return result


func _build_index(player: int) -> Dictionary:
	var index: Dictionary = {}
	for action: StringName in InputMap.get_actions():
		for binding: InputEvent in get_action_events(player, action):
			var index_key: String = GaisEventMatch.binding_index_key(binding)
			if index_key == "":
				continue
			var actions: Array = index.get_or_add(index_key, [])
			if not actions.has(action):
				actions.append(action)
	return index



func _on_joy_connection_changed(device: int, connected: bool) -> void:
	var player: int = get_player_for_device(device)
	if player == NO_PLAYER or _players[player].connected == connected:
		return
	_players[player].connected = connected
	_clear_player_state(player)
	if connected:
		refresh_controller_light(player)
		player_device_restored.emit(player, device)
	else:
		player_device_lost.emit(player, device)


func _clear_player_state(player: int) -> void:
	var prefix: String = "%d:" % player
	for dict: Dictionary in [_strengths, _pressed_frames, _released_frames]:
		for key: String in dict.keys():
			if key.begins_with(prefix):
				dict.erase(key)


static func _key(player: int, action: StringName) -> String:
	return "%d:%s" % [player, action]


static func _frames() -> Array:
	return GaisFrames.event_frames()


## Same rule as Input.is_action_just_pressed: true in the frame of the event
## (process frame in _process, physics frame in _physics_process)
static func _is_this_frame(frames: Array) -> bool:
	return GaisFrames.is_this_frame(frames)


func _autoload(autoload_name: StringName) -> Node:
	var main_loop: SceneTree = Engine.get_main_loop() as SceneTree
	return main_loop.root.get_node_or_null(NodePath(autoload_name)) if main_loop else null
