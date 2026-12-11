extends Node

## Action queries with GAIS rules on top of Input / GaisLocalPlayers:
## - Input contexts: groups of actions ("gameplay", "menu", ...) that can be switched off.
##   A switched-off action reads as not pressed (also for combos and the input buffer).
## - Accessibility per save profile (GaisAccessibility): toggle instead of hold, inverted axes,
##   stick deadzone, sensitivity values.
## - Triggers (GaisActionTrigger): hold, double tap and charge press a target action.
##
## Use GaisInput.is_action_pressed(action) instead of Input.is_action_pressed(action) where these
## rules should apply. player = -1 reads the global Input (single player), 0.. a local player
## (GaisLocalPlayers index). Triggers also press their target action in Input itself, so
## Input.is_action_just_pressed(target) works for them as well.
## Settings: Project Settings -> Gais -> Gais Input.

## Player value for single player (global Input)
const GLOBAL: int = -1

## A context was switched on or off (player = GLOBAL for all players)
signal context_changed(context: String, enabled: bool, player: int)
## A trigger fired its action (player = GLOBAL in single player)
signal trigger_fired(action: StringName, player: int)
## A CHARGE trigger was released (also below min_charge, then fired = false)
signal charge_released(action: StringName, charge: float, fired: bool, player: int)
## Toggle mode, inverted axes, deadzone or sensitivity changed (player = GLOBAL: active profile)
signal accessibility_changed(player: int)

# --- Contexts ---
## Context name -> action names (an entry ending in "*" matches every action with that prefix)
var _contexts: Dictionary[String, PackedStringArray] = {}
## Player (GLOBAL = for everyone) -> {context: true} switched off
var _disabled_contexts: Dictionary[int, Dictionary] = {}
## Action -> contexts it belongs to (cache, cleared when contexts change)
var _action_contexts: Dictionary[StringName, PackedStringArray] = {}

# --- Toggle mode ---
## "player|action" -> true while toggled on
var _toggled: Dictionary[String, bool] = {}
## "player|action" -> GaisFrames.event_frames() of the last toggle on / off
var _toggle_on_frames: Dictionary[String, Array] = {}
var _toggle_off_frames: Dictionary[String, Array] = {}
## Global toggle actions: physically held right now (a held stick toggles only once)
var _toggle_source_held: Dictionary[StringName, bool] = {}

# --- Triggers ---
var _triggers: Array[GaisActionTrigger] = []
## "player|action" -> state dictionary of a trigger
var _trigger_states: Dictionary[String, Dictionary] = {}
## Virtual presses of trigger actions that are not in the InputMap: "player|action" -> frames
var _virtual_frames: Dictionary[String, Array] = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_context_settings()
	_load_trigger_library()
	GaisFrames.listen_to_window_input(self, handle_event)
	_connect_autoloads.call_deferred()
	_connect_debug_prints()


## Prints only with Gais -> Gais Input -> Debug Prints (checked on every event)
func _connect_debug_prints() -> void:
	var who := func(player: int) -> String: return "" if player == GLOBAL else " (P%d)" % (player + 1)
	context_changed.connect(func(context: String, enabled: bool, player: int) -> void:
		_debug("Context '%s' %s%s" % [context, "on" if enabled else "off", who.call(player)]))
	accessibility_changed.connect(func(player: int) -> void:
		_debug("Accessibility options changed%s" % who.call(player)))
	trigger_fired.connect(func(action: StringName, player: int) -> void:
		_debug("Trigger fired: %s%s" % [action, who.call(player)]))
	charge_released.connect(func(action: StringName, charge: float, fired: bool, player: int) -> void:
		_debug("Charge released: %s at %d%%%s%s" % [action, roundi(charge * 100.0), "" if fired else " (too short)", who.call(player)]))


func _debug(message: String) -> void:
	GaisSettings.debug_print(GaisSettings.DEBUG_GAIS_INPUT, "GaisInput", message)


func _input(event: InputEvent) -> void:
	handle_event(event)


func _process(_delta: float) -> void:
	_update_triggers()


# ==============================================================================
# --- QUERIES ---
# ==============================================================================

func is_action_pressed(action: StringName, player: int = GLOBAL) -> bool:
	if not is_action_enabled(action, player):
		return false
	if is_toggle_mode(action, player):
		return _toggled.get(_key(player, action), false)
	if _is_virtual_now(player, action):
		return true
	return _raw_pressed(action, player)


func is_action_just_pressed(action: StringName, player: int = GLOBAL) -> bool:
	if not is_action_enabled(action, player):
		return false
	if is_toggle_mode(action, player):
		return GaisFrames.is_this_frame(_toggle_on_frames.get(_key(player, action), []))
	if GaisFrames.is_this_frame(_virtual_frames.get(_key(player, action), [])):
		return true
	return _raw_just_pressed(action, player)


func is_action_just_released(action: StringName, player: int = GLOBAL) -> bool:
	if not is_action_enabled(action, player):
		return false
	if is_toggle_mode(action, player):
		return GaisFrames.is_this_frame(_toggle_off_frames.get(_key(player, action), []))
	if player == GLOBAL:
		return InputMap.has_action(action) and Input.is_action_just_released(action)
	var local_players: Node = _autoload(&"GaisLocalPlayers")
	return local_players != null and local_players.is_action_just_released(player, action)


## 0..1 with the profile's stick deadzone (or the action's deadzone)
func get_action_strength(action: StringName, player: int = GLOBAL) -> float:
	var raw: float = _effective_raw_strength(action, player)
	return _apply_deadzone(raw, _deadzone_for(action, player))


## -1..1 = positive minus negative, with deadzone, toggle mode and inverted axes
func get_axis(negative_action: StringName, positive_action: StringName, player: int = GLOBAL) -> float:
	var value: float = get_action_strength(positive_action, player) - get_action_strength(negative_action, player)
	return -value if is_axis_inverted(negative_action, positive_action, player) else value


## Like Input.get_vector, with contexts, toggle mode, inverted axes and the profile's stick deadzone.
## deadzone < 0 = profile deadzone, or the average of the actions' deadzones.
func get_vector(negative_x: StringName, positive_x: StringName, negative_y: StringName, positive_y: StringName,
		player: int = GLOBAL, deadzone: float = -1.0) -> Vector2:
	var vector := Vector2(
		_effective_raw_strength(positive_x, player) - _effective_raw_strength(negative_x, player),
		_effective_raw_strength(positive_y, player) - _effective_raw_strength(negative_y, player))
	if is_axis_inverted(negative_x, positive_x, player):
		vector.x = -vector.x
	if is_axis_inverted(negative_y, positive_y, player):
		vector.y = -vector.y
	if deadzone < 0.0:
		deadzone = _accessibility(player).get_stick_deadzone()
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
	return vector.normalized() * inverse_lerp(deadzone, 1.0, minf(length, 1.0))


# ==============================================================================
# --- INPUT CONTEXTS ---
# ==============================================================================

## Defines (or replaces) a context. Entries ending in "*" match a prefix (e.g. "ui_*").
## Actions in no context are always active.
func define_context(context: String, actions: Array) -> void:
	var entries := PackedStringArray()
	for action: Variant in actions:
		if str(action) != "":
			entries.append(str(action))
	_contexts[context] = entries
	_action_contexts.clear()


func remove_context(context: String) -> void:
	_contexts.erase(context)
	for disabled: Dictionary in _disabled_contexts.values():
		disabled.erase(context)
	_action_contexts.clear()


func get_contexts() -> PackedStringArray:
	return PackedStringArray(_contexts.keys())


func get_context_actions(context: String) -> PackedStringArray:
	return _contexts.get(context, PackedStringArray())


## Contexts an action belongs to
func get_action_contexts(action: StringName) -> PackedStringArray:
	if _action_contexts.has(action):
		return _action_contexts[action]
	var result := PackedStringArray()
	var action_name: String = String(action)
	for context: String in _contexts:
		for entry: String in _contexts[context]:
			if entry == action_name or (entry.ends_with("*") and action_name.begins_with(entry.trim_suffix("*"))):
				result.append(context)
				break
	_action_contexts[action] = result
	return result


## player = GLOBAL switches the context for everyone, 0.. only for that local player
func set_context_enabled(context: String, enabled: bool, player: int = GLOBAL) -> void:
	var disabled: Dictionary = _disabled_contexts.get_or_add(player, {})
	if enabled == not disabled.has(context):
		return
	if enabled:
		disabled.erase(context)
	else:
		disabled[context] = true
		_release_context_actions(context, player)
	context_changed.emit(context, enabled, player)


func enable_context(context: String, player: int = GLOBAL) -> void:
	set_context_enabled(context, true, player)


func disable_context(context: String, player: int = GLOBAL) -> void:
	set_context_enabled(context, false, player)


## Switches this context on and every other context off (e.g. "menu" while the pause menu is open)
func switch_to_context(context: String, player: int = GLOBAL) -> void:
	for other: String in _contexts:
		if other != context:
			set_context_enabled(other, false, player)
	set_context_enabled(context, true, player)


## Switches all contexts on again (for the player, or everywhere with GLOBAL)
func enable_all_contexts(player: int = GLOBAL) -> void:
	for context: String in _contexts:
		set_context_enabled(context, true, player)


## true if switched on globally and (for a local player) for that player
func is_context_enabled(context: String, player: int = GLOBAL) -> bool:
	if _disabled_contexts.get(GLOBAL, {}).has(context):
		return false
	return player == GLOBAL or not _disabled_contexts.get(player, {}).has(context)


## false if every context of the action is switched off. Actions in no context are always active.
func is_action_enabled(action: StringName, player: int = GLOBAL) -> bool:
	if _disabled_contexts.is_empty():
		return true
	var contexts: PackedStringArray = get_action_contexts(action)
	if contexts.is_empty():
		return true
	for context: String in contexts:
		if is_context_enabled(context, player):
			return true
	return false


func _load_context_settings() -> void:
	var definitions: Variant = GaisSettings.get_value(GaisSettings.INPUT_CONTEXTS)
	if definitions is Dictionary:
		for context: Variant in definitions:
			var actions: Variant = definitions[context]
			if actions is Array or actions is PackedStringArray:
				define_context(str(context), Array(actions))
			elif actions is String:
				define_context(str(context), Array(actions.split(",", false)).map(func(a: String) -> String: return a.strip_edges()))
	for context: StringName in GaisSettings.get_actions(GaisSettings.INPUT_CONTEXTS_START_DISABLED):
		set_context_enabled(String(context), false)


func _release_context_actions(context: String, player: int) -> void:
	for key: String in _toggled.keys():
		var parts: PackedStringArray = key.split("|", true, 1)
		var key_player: int = int(parts[0])
		if (player == GLOBAL or key_player == player) and get_action_contexts(StringName(parts[1])).has(context):
			_set_toggle(key_player, StringName(parts[1]), false)
	for key: String in _trigger_states.keys():
		var parts: PackedStringArray = key.split("|", true, 1)
		if player == GLOBAL or int(parts[0]) == player:
			_trigger_states.erase(key)


# ==============================================================================
# --- ACCESSIBILITY (per save profile) ---
# ==============================================================================

## The options of the active profile (GLOBAL) or of a local player's profile
func get_accessibility(player: int = GLOBAL) -> GaisAccessibility:
	return _accessibility(player)


## Toggle mode: one press switches the action on, the next press switches it off
func set_toggle_mode(action: StringName, enabled: bool, player: int = GLOBAL) -> void:
	_accessibility(player).set_toggle_action(action, enabled)
	if not enabled:
		_set_toggle(player, action, false)
	accessibility_changed.emit(player)


func is_toggle_mode(action: StringName, player: int = GLOBAL) -> bool:
	return _accessibility(player).is_toggle_action(action)


## true while a toggle action is switched on
func is_toggled_on(action: StringName, player: int = GLOBAL) -> bool:
	return _toggled.get(_key(player, action), false)


## Switches all toggled actions of the player (or of the single player) off
func release_toggles(player: int = GLOBAL) -> void:
	for key: String in _toggled.keys():
		var parts: PackedStringArray = key.split("|", true, 1)
		if int(parts[0]) == player:
			_set_toggle(player, StringName(parts[1]), false)


func set_axis_inverted(negative_action: StringName, positive_action: StringName, inverted: bool, player: int = GLOBAL) -> void:
	_accessibility(player).set_axis_inverted(negative_action, positive_action, inverted)
	accessibility_changed.emit(player)


func is_axis_inverted(negative_action: StringName, positive_action: StringName, player: int = GLOBAL) -> bool:
	return _accessibility(player).is_axis_inverted(negative_action, positive_action)


## Stick deadzone for get_axis/get_vector/get_action_strength. < 0 = the InputMap deadzone.
func set_stick_deadzone(deadzone: float, player: int = GLOBAL) -> void:
	_accessibility(player).set_stick_deadzone(deadzone)
	accessibility_changed.emit(player)


func get_stick_deadzone(player: int = GLOBAL) -> float:
	return _accessibility(player).get_stick_deadzone()


## A named multiplier the game uses itself (e.g. "camera", "aim")
func set_sensitivity(setting_name: String, value: float, player: int = GLOBAL) -> void:
	_accessibility(player).set_sensitivity(setting_name, value)
	accessibility_changed.emit(player)


func get_sensitivity(setting_name: String, player: int = GLOBAL, default_value: float = 1.0) -> float:
	return _accessibility(player).get_sensitivity(setting_name, default_value)


## All accessibility options of the profile back to the defaults
func reset_accessibility(player: int = GLOBAL) -> void:
	_accessibility(player).reset()
	release_toggles(player)
	accessibility_changed.emit(player)


func _accessibility(player: int) -> GaisAccessibility:
	var profile: String = ""
	if player != GLOBAL:
		var local_players: Node = _autoload(&"GaisLocalPlayers")
		if local_players != null:
			profile = local_players.get_player_profile(player)
	return GaisAccessibility.get_instance(profile)


func _set_toggle(player: int, action: StringName, on: bool) -> void:
	var key: String = _key(player, action)
	if _toggled.get(key, false) == on:
		return
	if on:
		_toggled[key] = true
		_toggle_on_frames[key] = GaisFrames.event_frames()
	else:
		_toggled.erase(key)
		_toggle_off_frames[key] = GaisFrames.event_frames()


func _flip_toggle(player: int, action: StringName) -> void:
	if is_action_enabled(action, player):
		_set_toggle(player, action, not _toggled.get(_key(player, action), false))


# ==============================================================================
# --- TRIGGERS (hold, double tap, charge) ---
# ==============================================================================

func add_trigger(trigger: GaisActionTrigger) -> void:
	if trigger != null and not _triggers.has(trigger):
		_triggers.append(trigger)


## Removes every trigger with this target action
func remove_trigger(action: StringName) -> void:
	for trigger: GaisActionTrigger in _triggers.duplicate():
		if trigger.action == action:
			_triggers.erase(trigger)
	for key: String in _trigger_states.keys():
		if key.ends_with("|" + String(action)):
			_trigger_states.erase(key)


func get_triggers() -> Array[GaisActionTrigger]:
	return _triggers.duplicate()


func get_trigger(action: StringName) -> GaisActionTrigger:
	for trigger: GaisActionTrigger in _triggers:
		if trigger.action == action:
			return trigger
	return null


## Charge 0..1 of a CHARGE trigger while its source action is held (0 otherwise)
func get_charge(action: StringName, player: int = GLOBAL) -> float:
	var trigger: GaisActionTrigger = get_trigger(action)
	var state: Dictionary = _trigger_states.get(_key(player, action), {})
	if trigger == null or not state.get("held", false):
		return 0.0
	return clampf(float(Time.get_ticks_msec() - int(state.start_ms)) / (trigger.time * 1000.0), 0.0, 1.0)


## Hold progress 0..1 of a HOLD trigger (1 once fired, 0 when not held)
func get_hold_progress(action: StringName, player: int = GLOBAL) -> float:
	var trigger: GaisActionTrigger = get_trigger(action)
	var state: Dictionary = _trigger_states.get(_key(player, action), {})
	if trigger == null or not state.get("held", false):
		return 0.0
	if state.get("fired", false):
		return 1.0
	return clampf(float(Time.get_ticks_msec() - int(state.start_ms)) / (trigger.time * 1000.0), 0.0, 1.0)


func _load_trigger_library() -> void:
	var path: String = str(GaisSettings.get_value(GaisSettings.TRIGGER_LIBRARY))
	if path == "":
		return
	var library: GaisActionTriggerLibrary = load(path) as GaisActionTriggerLibrary if ResourceLoader.exists(path) else null
	if library == null:
		push_warning("GAIS: trigger library '%s' could not be loaded (Gais -> Gais Input -> Trigger Library)." % path)
		return
	for trigger: GaisActionTrigger in library.triggers:
		add_trigger(trigger)


## Called every frame: checks the source actions of all triggers
func _update_triggers() -> void:
	if _triggers.is_empty():
		return
	var players: Array = [GLOBAL]
	var local_players: Node = _autoload(&"GaisLocalPlayers")
	# With local players every player has own triggers, the global ones are off (like combos)
	if local_players != null and local_players.get_player_count() > 0:
		players = local_players.get_player_indices()
	var now: int = Time.get_ticks_msec()
	for trigger: GaisActionTrigger in _triggers:
		if not trigger.is_valid():
			continue
		for player: int in players:
			_update_trigger(trigger, player, now)


func _update_trigger(trigger: GaisActionTrigger, player: int, now: int) -> void:
	var key: String = _key(player, trigger.action)
	var state: Dictionary = _trigger_states.get_or_add(key, {"held": false, "start_ms": 0, "fired": false, "last_tap_ms": -100000, "press_frame": -1})
	var enabled: bool = is_action_enabled(trigger.source_action, player)
	var pressed: bool = enabled and _raw_pressed(trigger.source_action, player)
	var frame: int = Engine.get_process_frames()
	# just_pressed also catches a tap that starts and ends between two frames; it stays true for
	# the whole frame, so count it only once per frame
	var just_pressed: bool = enabled and _raw_just_pressed(trigger.source_action, player) and int(state.press_frame) != frame
	var press_edge: bool = just_pressed or (pressed and not state.held)
	var release_edge: bool = not pressed and (state.held or press_edge)
	var time_ms: int = int(trigger.time * 1000.0)

	if press_edge:
		state.press_frame = frame
		state.held = true
		state.start_ms = now
		state.fired = false
		if trigger.type == GaisActionTrigger.Type.DOUBLE_TAP:
			if now - int(state.last_tap_ms) <= time_ms:
				state.last_tap_ms = -100000
				_fire(trigger, player)
			else:
				state.last_tap_ms = now

	if trigger.type == GaisActionTrigger.Type.HOLD and state.held and pressed and not state.fired \
			and now - int(state.start_ms) >= time_ms:
		state.fired = true
		_fire(trigger, player)

	if release_edge:
		if trigger.type == GaisActionTrigger.Type.CHARGE and state.held:
			var charge: float = clampf(float(now - int(state.start_ms)) / float(maxi(time_ms, 1)), 0.0, 1.0)
			var fires: bool = charge >= trigger.min_charge
			if fires:
				_fire(trigger, player)
			charge_released.emit(trigger.action, charge, fires, player)
		state.held = false
		state.fired = false


func _fire(trigger: GaisActionTrigger, player: int) -> void:
	trigger_fired.emit(trigger.action, player)
	if player != GLOBAL:
		var local_players: Node = _autoload(&"GaisLocalPlayers")
		if local_players != null:
			local_players.press_action(player, trigger.action)
		return
	# GaisInput sees the press in every case, Input only if the action is in the InputMap
	var key: String = _key(player, trigger.action)
	_virtual_frames[key] = GaisFrames.event_frames()
	if InputMap.has_action(trigger.action):
		Input.action_press(trigger.action)
		GaisFrames.call_when_seen(func() -> void: Input.action_release(trigger.action))
	GaisFrames.call_when_seen(func() -> void: _virtual_frames.erase(key))


# ==============================================================================
# --- EVENTS ---
# ==============================================================================

## Called for every input event (root window); public so tests or custom input sources can feed
## events. Input itself has already seen the event, so Input.is_action_pressed is up to date.
func handle_event(event: InputEvent) -> void:
	if event.is_echo() or event is InputEventMouseMotion:
		return
	var accessibility: GaisAccessibility = _accessibility(GLOBAL)
	for action: StringName in accessibility.get_toggle_actions():
		if not InputMap.has_action(action) or not InputMap.event_is_action(event, action):
			continue
		var held: bool = Input.is_action_pressed(action)
		if held and not _toggle_source_held.get(action, false):
			_flip_toggle(GLOBAL, action)
		_toggle_source_held[action] = held


func _connect_autoloads() -> void:
	var local_players: Node = _autoload(&"GaisLocalPlayers")
	if local_players != null and not local_players.player_action_pressed.is_connected(_on_player_action_pressed):
		local_players.player_action_pressed.connect(_on_player_action_pressed)
		local_players.player_left.connect(_on_player_left)
	var input_loader: Node = _autoload(&"GaisInputLoader")
	if input_loader != null and input_loader.has_signal(&"profile_changed") \
			and not input_loader.profile_changed.is_connected(_on_profile_changed):
		input_loader.profile_changed.connect(_on_profile_changed)


func _on_player_action_pressed(player: int, action: StringName) -> void:
	if is_toggle_mode(action, player):
		_flip_toggle(player, action)


func _on_player_left(player: int, _device: int) -> void:
	release_toggles(player)
	_disabled_contexts.erase(player)
	for key: String in _trigger_states.keys():
		if key.begins_with("%d|" % player):
			_trigger_states.erase(key)


func _on_profile_changed(_profile: String) -> void:
	GaisAccessibility.clear_cache()
	release_toggles(GLOBAL)
	accessibility_changed.emit(GLOBAL)


# ==============================================================================
# --- HELPERS ---
# ==============================================================================

func _raw_pressed(action: StringName, player: int) -> bool:
	if player == GLOBAL:
		return InputMap.has_action(action) and Input.is_action_pressed(action)
	var local_players: Node = _autoload(&"GaisLocalPlayers")
	return local_players != null and local_players.is_action_pressed(player, action)


func _raw_just_pressed(action: StringName, player: int) -> bool:
	if player == GLOBAL:
		return InputMap.has_action(action) and Input.is_action_just_pressed(action)
	var local_players: Node = _autoload(&"GaisLocalPlayers")
	return local_players != null and local_players.is_action_just_pressed(player, action)


## Raw strength (no deadzone) after contexts and toggle mode
func _effective_raw_strength(action: StringName, player: int) -> float:
	if not is_action_enabled(action, player):
		return 0.0
	if is_toggle_mode(action, player):
		return 1.0 if _toggled.get(_key(player, action), false) else 0.0
	if _is_virtual_now(player, action):
		return 1.0
	if player == GLOBAL:
		return Input.get_action_raw_strength(action) if InputMap.has_action(action) else 0.0
	var local_players: Node = _autoload(&"GaisLocalPlayers")
	return local_players.get_action_raw_strength(player, action) if local_players != null else 0.0


func _deadzone_for(action: StringName, player: int) -> float:
	var deadzone: float = _accessibility(player).get_stick_deadzone()
	if deadzone < 0.0:
		deadzone = InputMap.action_get_deadzone(action) if InputMap.has_action(action) else 0.0
	return deadzone


static func _apply_deadzone(raw: float, deadzone: float) -> float:
	if raw <= deadzone:
		return 0.0
	if raw >= 1.0 or deadzone <= 0.0:
		return minf(raw, 1.0)
	return clampf(inverse_lerp(deadzone, 1.0, raw), 0.0, 1.0)


func _is_virtual_now(player: int, action: StringName) -> bool:
	return _virtual_frames.has(_key(player, action))


static func _key(player: int, action: StringName) -> String:
	return "%d|%s" % [player, action]


func _autoload(autoload_name: StringName) -> Node:
	return get_node_or_null(NodePath("/root/" + String(autoload_name))) if is_inside_tree() else null
