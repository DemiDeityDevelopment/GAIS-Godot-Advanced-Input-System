extends Node

## Detects input sequences (combos) and then presses the combo's action for one frame.
## Local multiplayer: while GaisLocalPlayers has players, every player has own combo progress,
## own sequences (saved in the player's profile) and the combo action is pressed only for
## that player (GaisLocalPlayers.is_action_just_pressed(player, combo_action)). Public functions
## take an optional player (-1 = single player / global).
## The combos live in a GaisComboLibrary resource (Gais -> Combo Manager -> Combo Library),
## the settings under Project -> Project Settings -> Gais -> Combo Manager (see GaisSettings).

# --- SIGNALS FOR THE HUD ---
signal combo_progress_updated(combo_action: StringName, current_step: int, max_steps: int)
signal combo_executed(combo_action: StringName)
signal combo_reset(combo_action: StringName)
# --- SIGNALS FOR GaisComboEditPrompt ---
## A combo sequence changed (set_sequence / reset_sequence / add_combo / remove_combo)
signal combo_bindings_changed
## Pause on/off (pause_combos / resume_combos or game pause)
signal paused_changed(paused: bool)
# --- SIGNALS FOR LOCAL PLAYERS (split screen) ---
## Like combo_progress_updated / combo_executed / combo_reset, but for one local player
## (GaisLocalPlayers). The signals without player stay for the single player game.
signal player_combo_progress_updated(player: int, combo_action: StringName, current_step: int, max_steps: int)
signal player_combo_executed(player: int, combo_action: StringName)
signal player_combo_reset(player: int, combo_action: StringName)

const SUCCESS_MSG: String = "⚡ COMBO ACTIVATE: "

const ComboMode = GaisComboLibrary.ComboMode

## Loaded library (project setting gais/combo_manager/combo_library)
var library: GaisComboLibrary = GaisComboLibrary.load_from_settings()

## Off = no combo is detected, but the time windows keep running (running combos expire).
## To stop and continue later, use pause_combos() / resume_combos() instead.
var is_active: bool = true

## Proxies to the project settings (changes last until the game ends)
var show_debug_prints: bool:
	get:
		return GaisSettings.get_bool(GaisSettings.DEBUG_COMBOS)
	set(value):
		GaisSettings.set_value(GaisSettings.DEBUG_COMBOS, value)

var global_cooldown: float:
	get:
		return GaisSettings.get_float(GaisSettings.COMBO_GLOBAL_COOLDOWN)
	set(value):
		GaisSettings.set_value(GaisSettings.COMBO_GLOBAL_COOLDOWN, value)

var _global := GaisComboContext.new()
## Local player index -> its context (created when the player joins)
var _player_contexts: Dictionary[int, GaisComboContext] = {}
## States of the single player game (shortcut, also used by tests)
var _states: Dictionary[StringName, GaisComboState]:
	get:
		return _global.states
var _cooldown_until_ms: int:
	get:
		return _global.cooldown_until_ms
	set(value):
		_global.cooldown_until_ms = value
## Order as in the library (for lists)
var _order: Array[StringName] = []
var _ignored: Array[StringName] = []
## Remembers per stick axis whether it is currently pushed (only the change counts as a press)
var _axis_state: Dictionary[String, int] = {}
## Paused by hand (pause_combos) or by get_tree().paused
var _manual_paused: bool = false
var _tree_paused: bool = false
var _pause_start_ms: int = 0


func _ready() -> void:
	# Also runs while the game is paused, so the pause is noticed and time is frozen
	process_mode = Node.PROCESS_MODE_ALWAYS
	_manual_paused = GaisSettings.get_bool(GaisSettings.COMBO_START_PAUSED)
	if _manual_paused:
		_pause_start_ms = Time.get_ticks_msec()
	_build_ignore_list()
	for definition: GaisComboDefinition in library.combos:
		if definition == null or definition.action == &"":
			continue
		_add_state(definition)
	_load_saved_sequences()
	var local_players: Node = _local_players()
	if local_players:
		local_players.player_joined.connect(func(player: int, _device: int) -> void: _create_player_context(player))
		local_players.player_left.connect(func(player: int, _device: int) -> void: _player_contexts.erase(player))
		for player: int in local_players.get_player_indices():
			_create_player_context(player)


func _process(_delta: float) -> void:
	_update_tree_pause()
	if is_paused():
		return
	# Time window expired -> reset the combo
	var now: int = Time.get_ticks_msec()
	for ctx: GaisComboContext in _all_contexts():
		for state: GaisComboState in ctx.states.values():
			if state.progress > 0 and _time_left_ms(state, now) <= 0:
				_fail(ctx, state)


func _input(event: InputEvent) -> void:
	if _input_source() == GaisComboLibrary.InputSource.ALL_INPUT:
		_handle_event(event)


func _unhandled_input(event: InputEvent) -> void:
	if _input_source() == GaisComboLibrary.InputSource.UNHANDLED_ONLY:
		_handle_event(event)


# ==============================================================================
# --- PUBLIC API ---
# ==============================================================================

## All combo names in library order
func get_combo_names() -> Array[StringName]:
	return _order.duplicate()


func has_combo(combo_action: StringName) -> bool:
	return _states.has(combo_action)


## Current sequence (incl. empty slots). A copy; change it with set_sequence().
func get_sequence(combo_action: StringName, player: int = -1) -> Array[StringName]:
	var state: GaisComboState = _state_of(combo_action, player)
	return state.sequence.duplicate() if state else ([] as Array[StringName])


## Default sequence from the library
func get_default_sequence(combo_action: StringName) -> Array[StringName]:
	if not _states.has(combo_action):
		return []
	return _states[combo_action].default_sequence.duplicate()


## How many enabled combos (this one included) have exactly the same steps as this combo.
## 0 if the combo does not exist or has no steps, 1 if it is unique.
func count_same_sequence(combo_action: StringName, player: int = -1) -> int:
	var ctx: GaisComboContext = _ctx(player)
	if ctx == null or not ctx.states.has(combo_action) or ctx.states[combo_action].steps.is_empty():
		return 0
	if not ctx.states[combo_action].definition.enabled:
		return 1
	var steps: Array[StringName] = ctx.states[combo_action].steps
	var count: int = 0
	for state: GaisComboState in ctx.states.values():
		if state.definition.enabled and state.steps == steps:
			count += 1
	return max(count, 1)


## All combos whose sequence is used by another enabled combo too
func get_duplicate_combos(player: int = -1) -> Array[StringName]:
	var result: Array[StringName] = []
	var ctx: GaisComboContext = _ctx(player)
	if ctx == null:
		return result
	for combo_action: StringName in _order:
		if ctx.states[combo_action].definition.enabled and count_same_sequence(combo_action, player) > 1:
			result.append(combo_action)
	return result


## Number of real steps (without empty slots)
func get_step_count(combo_action: StringName, player: int = -1) -> int:
	var state: GaisComboState = _state_of(combo_action, player)
	return state.steps.size() if state else 0


## How many steps have been entered correctly so far
func get_progress(combo_action: StringName, player: int = -1) -> int:
	var state: GaisComboState = _state_of(combo_action, player)
	return state.progress if state else 0


## Set a new sequence. save = store it in the profile (single player: active profile,
## local player: the player's profile, see GaisLocalPlayers.set_player_profile).
func set_sequence(combo_action: StringName, sequence: Array[StringName], save: bool = true, player: int = -1) -> void:
	var state: GaisComboState = _state_of(combo_action, player)
	if state == null:
		return
	state.set_sequence(sequence)
	if save:
		var saves: GaisComboSettings = _saves_of(player)
		if saves:
			saves.save_combo(combo_action, state.sequence)
	_emit_progress(_ctx(player), state)
	combo_bindings_changed.emit()


## Back to the library's default sequence (the saved change is deleted)
func reset_sequence(combo_action: StringName, save: bool = true, player: int = -1) -> void:
	var state: GaisComboState = _state_of(combo_action, player)
	if state == null:
		return
	if save:
		var saves: GaisComboSettings = _saves_of(player)
		if saves:
			saves.erase_combo(combo_action)
	set_sequence(combo_action, state.default_sequence, false, player)


## All combos back to their defaults
func reset_all_sequences(save: bool = true, player: int = -1) -> void:
	for combo_action: StringName in _order:
		reset_sequence(combo_action, save, player)


## Back to the library defaults, then the saved sequences of the active profile
## (Load Saved Combos). Called by GaisInputLoader.switch_profile().
## With a player: the sequences of the player's profile (called by GaisLocalPlayers).
func reload_saved_sequences(player: int = -1) -> void:
	var ctx: GaisComboContext = _ctx(player)
	if ctx == null:
		return
	for state: GaisComboState in ctx.states.values():
		state.set_sequence(state.default_sequence)
	_load_saved_sequences(player)
	for combo_action: StringName in _order:
		_emit_progress(ctx, ctx.states[combo_action])
	combo_bindings_changed.emit()


func _load_saved_sequences(player: int = -1) -> void:
	if not GaisSettings.get_bool(GaisSettings.COMBO_LOAD_SAVED):
		return
	var ctx: GaisComboContext = _ctx(player)
	var saves: GaisComboSettings = _saves_of(player)
	if ctx == null or saves == null:
		return
	for combo_action: StringName in ctx.states:
		if saves.has_combo(combo_action):
			ctx.states[combo_action].set_sequence(saves.get_combo(combo_action))


## Add a combo at runtime (e.g. an unlocked special attack). Replaces one with the same name.
func add_combo(definition: GaisComboDefinition) -> void:
	if definition == null or definition.action == &"":
		return
	_add_state(definition)
	combo_bindings_changed.emit()


func remove_combo(combo_action: StringName) -> void:
	if _states.erase(combo_action):
		for ctx: GaisComboContext in _player_contexts.values():
			ctx.states.erase(combo_action)
		_order.erase(combo_action)
		combo_bindings_changed.emit()


## Time window of the combo in seconds
func get_combo_max_time(combo_action: StringName) -> float:
	if not _states.has(combo_action):
		return GaisSettings.get_float(GaisSettings.COMBO_TIME_WINDOW)
	return _states[combo_action].get_window_sec()


## Remaining time in seconds (0 if the combo is not running). Frozen while paused.
func get_combo_time_left(combo_action: StringName, player: int = -1) -> float:
	var state: GaisComboState = _state_of(combo_action, player)
	if state == null or state.progress == 0:
		return 0.0
	var now: int = _pause_start_ms if is_paused() else Time.get_ticks_msec()
	return maxf(0.0, _time_left_ms(state, now) / 1000.0)


## Old API: re-read the sequence (only resets the progress)
func reload_combo_listener(combo_action: StringName) -> void:
	if _states.has(combo_action):
		_reset_progress(_global, _states[combo_action])


## Reset all running combos (of everyone, or only of one player: player >= -1).
## show_as_failed = true emits combo_reset (HUD turns red), otherwise only progress 0.
func reset_all_combos(show_as_failed: bool = false, player: int = -2) -> void:
	for ctx: GaisComboContext in _all_contexts():
		if player != -2 and ctx.player != player:
			continue
		for state: GaisComboState in ctx.states.values():
			if state.progress == 0:
				continue
			if show_as_failed:
				_fail(ctx, state)
			else:
				_reset_progress(ctx, state)


## Old API: like reset_all_combos(false)
func silent_reset_all() -> void:
	reset_all_combos(false)


## true if the local player has own combo states (joined GaisLocalPlayers)
func has_player(player: int) -> bool:
	return _player_contexts.has(player)


# ==============================================================================
# --- PAUSE ---
# ==============================================================================

## Stops all combos: no new input, time windows and cooldown stand still.
## Running combos are kept and continue with their remaining time after resume_combos().
func pause_combos() -> void:
	_set_paused(true, _tree_paused)


## Lets paused combos continue (e.g. after the pause menu or at game start with start_paused)
func resume_combos() -> void:
	_set_paused(false, _tree_paused)


func set_combos_paused(paused: bool) -> void:
	_set_paused(paused, _tree_paused)


## true if paused by hand or (with follow_tree_pause) the game is paused
func is_paused() -> bool:
	return _manual_paused or _tree_paused


func _update_tree_pause() -> void:
	var tree_paused: bool = GaisSettings.get_bool(GaisSettings.COMBO_FOLLOW_TREE_PAUSE) and get_tree().paused
	if tree_paused != _tree_paused:
		_set_paused(_manual_paused, tree_paused)


func _set_paused(manual: bool, tree: bool) -> void:
	var was_paused: bool = is_paused()
	_manual_paused = manual
	_tree_paused = tree
	var now_paused: bool = is_paused()
	if was_paused == now_paused:
		return
	var now: int = Time.get_ticks_msec()
	if now_paused:
		_pause_start_ms = now
	else:
		# Add the pause duration to all timestamps -> remaining time as before the pause
		var shift: int = now - _pause_start_ms
		for ctx: GaisComboContext in _all_contexts():
			for state: GaisComboState in ctx.states.values():
				state.first_step_ms += shift
				state.last_step_ms += shift
				if state.cooldown_until_ms > _pause_start_ms:
					state.cooldown_until_ms += shift
			if ctx.cooldown_until_ms > _pause_start_ms:
				ctx.cooldown_until_ms += shift
	paused_changed.emit(now_paused)


## Blocks all combos for the given time (default: Gais -> Combo Manager -> Global Cooldown).
## player -2 = everyone, otherwise only that player (-1 = single player).
func start_global_cooldown(seconds: float = -1.0, player: int = -2) -> void:
	reset_all_combos(false, player)
	if seconds < 0.0:
		seconds = GaisSettings.get_float(GaisSettings.COMBO_GLOBAL_COOLDOWN)
	if seconds <= 0.0:
		return
	for ctx: GaisComboContext in _all_contexts():
		if player == -2 or ctx.player == player:
			ctx.cooldown_until_ms = Time.get_ticks_msec() + int(seconds * 1000.0)


## Does a fired combo cancel all other running combos? (Gais -> Combo Manager -> Cancel Others On Trigger)
func cancels_others_on_trigger() -> bool:
	return GaisSettings.get_bool(GaisSettings.COMBO_CANCEL_OTHERS)


func is_accepting_inputs(player: int = -1) -> bool:
	var ctx: GaisComboContext = _ctx(player)
	return ctx != null and is_active and not is_paused() and Time.get_ticks_msec() >= ctx.cooldown_until_ms


# ==============================================================================
# --- DETECTION ---
# ==============================================================================

func _handle_event(event: InputEvent) -> void:
	_update_tree_pause()
	if not _is_press(event):
		return
	var ctx: GaisComboContext = _context_for_event(event)
	if ctx == null or not is_accepting_inputs(ctx.player):
		return

	var now: int = Time.get_ticks_msec()
	var finished: Array[GaisComboState] = []

	for state: GaisComboState in ctx.states.values():
		if not state.definition.enabled or state.steps.is_empty() or now < state.cooldown_until_ms:
			continue
		# Expired, but _process has not run yet -> reset first
		if state.progress > 0 and _time_left_ms(state, now) <= 0:
			_fail(ctx, state)

		if _is_action(ctx, event, state.steps[state.progress]):
			if state.progress == 0:
				state.first_step_ms = now
			state.progress += 1
			state.last_step_ms = now
			if state.progress >= state.steps.size():
				finished.append(state)
			else:
				_emit_progress(ctx, state)
			continue

		if state.progress == 0:
			continue
		if _breaks(ctx, state, event):
			_restart_after_mismatch(ctx, state, event, now)

	if finished.is_empty():
		return
	# Several finished -> highest priority, then longest combo
	finished.sort_custom(func(a: GaisComboState, b: GaisComboState) -> bool:
		if a.definition.priority != b.definition.priority:
			return a.definition.priority > b.definition.priority
		return a.steps.size() > b.steps.size())
	# Reset the others that finished at the same time, without a failure
	for i: int in range(1, finished.size()):
		_reset_progress(ctx, finished[i])
	_trigger(ctx, finished[0])


## Single player: the global context. With local players: the context of the
## event's player. Devices that have not joined are ignored (null), so e.g. a
## controller lying around can't fire the single player combos in split screen.
func _context_for_event(event: InputEvent) -> GaisComboContext:
	if _player_contexts.is_empty():
		return _global
	var local_players: Node = _local_players()
	if local_players == null:
		return _global
	var player: int = local_players.get_player_for_event(event)
	return _player_contexts.get(player, null)


## Only real presses: keys, mouse buttons, joypad buttons and sticks/triggers when pushed
func _is_press(event: InputEvent) -> bool:
	if event is InputEventJoypadMotion:
		return _is_axis_press(event)
	if not (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton):
		return false
	return event.is_pressed() and not event.is_echo()


## Stick/trigger: counts only when crossing the threshold (not on every motion event).
## It is only released below half the threshold, so jitter does not count twice.
func _is_axis_press(event: InputEventJoypadMotion) -> bool:
	var key: String = "%d:%d" % [event.device, event.axis]
	var old_dir: int = _axis_state.get(key, 0)
	var threshold: float = GaisSettings.get_float(GaisSettings.COMBO_AXIS_THRESHOLD)
	var new_dir: int = old_dir
	if absf(event.axis_value) >= threshold:
		new_dir = 1 if event.axis_value > 0.0 else -1
	elif absf(event.axis_value) < threshold * 0.5:
		new_dir = 0
	_axis_state[key] = new_dir
	return new_dir != 0 and new_dir != old_dir


## Does this wrong press break the combo?
func _breaks(ctx: GaisComboContext, state: GaisComboState, event: InputEvent) -> bool:
	match _mode_of(state):
		ComboMode.LOOSE:
			return false
		ComboMode.LOOSE_WITH_BREAKERS:
			return _matches_any(ctx, event, GaisSettings.get_actions(GaisSettings.COMBO_BREAKER_ACTIONS))
		ComboMode.STRICT:
			return true
		ComboMode.STRICT_WITH_IGNORES:
			return not _matches_any(ctx, event, _ignored)
	return true


## After a wrong press: can the input be a new start?
## Example ↑ ↑ ↓: on ↑ ↑ ↑ the last two ↑ are kept as progress.
func _restart_after_mismatch(ctx: GaisComboContext, state: GaisComboState, event: InputEvent, now: int) -> void:
	var entered: Array = state.steps.slice(0, state.progress)
	var new_progress: int = 0
	for length: int in range(state.progress, 0, -1):
		# The last (length - 1) correct steps + the new input = start of the combo?
		var ok: bool = _is_action(ctx, event, state.steps[length - 1])
		if ok:
			var offset: int = state.progress - (length - 1)
			for i: int in range(length - 1):
				if entered[offset + i] != state.steps[i]:
					ok = false
					break
		if ok:
			new_progress = length
			break

	if new_progress == 0:
		_fail(ctx, state)
		return
	state.progress = new_progress
	state.last_step_ms = now
	state.first_step_ms = now
	_emit_progress(ctx, state)


func _trigger(ctx: GaisComboContext, state: GaisComboState) -> void:
	var combo_action: StringName = state.definition.action
	# The completing event is consumed (setting consume_final_input), so the game does not
	# react to it twice (e.g. the last key of the combo also as a normal attack)
	if is_inside_tree() and GaisSettings.get_bool(GaisSettings.COMBO_CONSUME_FINAL_INPUT):
		get_viewport().set_input_as_handled()
	# Reset first, otherwise the cooldown reset afterwards reports a second "0" and the HUD
	# cancels the green success animation
	state.progress = 0

	if show_debug_prints:
		print(SUCCESS_MSG, combo_action, "" if ctx.player < 0 else " (player %d)" % (ctx.player + 1))

	if ctx.player < 0:
		combo_executed.emit(combo_action)
	else:
		player_combo_executed.emit(ctx.player, combo_action)
	_emit_progress(ctx, state)
	if cancels_others_on_trigger():
		# Resets all combos of this player (this one too) and blocks them briefly
		start_global_cooldown(state.definition.cooldown, ctx.player)
	else:
		# Other running combos keep their progress, only this combo is blocked briefly
		var seconds: float = state.definition.cooldown
		if seconds < 0.0:
			seconds = GaisSettings.get_float(GaisSettings.COMBO_GLOBAL_COOLDOWN)
		state.cooldown_until_ms = Time.get_ticks_msec() + int(seconds * 1000.0)

	if ctx.player >= 0:
		# Only this player "presses" the combo action
		var local_players: Node = _local_players()
		if local_players:
			local_players.press_action(ctx.player, combo_action)
	elif InputMap.has_action(combo_action):
		Input.action_press(combo_action)
		# Released once _process and _physics_process have both seen the press
		GaisFrames.call_when_seen(func() -> void: Input.action_release(combo_action))


## Cancel with failure signal (HUD turns red)
func _fail(ctx: GaisComboContext, state: GaisComboState) -> void:
	state.progress = 0
	if ctx.player < 0:
		combo_reset.emit(state.definition.action)
	else:
		player_combo_reset.emit(ctx.player, state.definition.action)
	_emit_progress(ctx, state)


## Reset without failure signal
func _reset_progress(ctx: GaisComboContext, state: GaisComboState) -> void:
	if state.progress == 0:
		return
	state.progress = 0
	_emit_progress(ctx, state)


func _emit_progress(ctx: GaisComboContext, state: GaisComboState) -> void:
	if ctx == null or ctx.player < 0:
		combo_progress_updated.emit(state.definition.action, state.progress, state.steps.size())
	else:
		player_combo_progress_updated.emit(ctx.player, state.definition.action, state.progress, state.steps.size())


# ==============================================================================
# --- HELPERS ---
# ==============================================================================

func _add_state(definition: GaisComboDefinition) -> void:
	for ctx: GaisComboContext in _all_contexts():
		var state := GaisComboState.new()
		state.definition = definition
		state.default_sequence = definition.sequence.duplicate()
		state.set_sequence(definition.sequence)
		ctx.states[definition.action] = state
	if not _order.has(definition.action):
		_order.append(definition.action)


## Own combo states for a local player, with the sequences saved in the player's profile
func _create_player_context(player: int) -> void:
	var ctx := GaisComboContext.new()
	ctx.player = player
	for combo_action: StringName in _order:
		var global_state: GaisComboState = _states[combo_action]
		var state := GaisComboState.new()
		state.definition = global_state.definition
		state.default_sequence = global_state.default_sequence.duplicate()
		state.set_sequence(global_state.default_sequence)
		ctx.states[combo_action] = state
	_player_contexts[player] = ctx
	_load_saved_sequences(player)
	combo_bindings_changed.emit()


func _all_contexts() -> Array[GaisComboContext]:
	var result: Array[GaisComboContext] = [_global]
	result.append_array(_player_contexts.values())
	return result


## -1 = single player context, otherwise the local player's (null if not joined)
func _ctx(player: int) -> GaisComboContext:
	return _global if player < 0 else _player_contexts.get(player, null)


func _state_of(combo_action: StringName, player: int) -> GaisComboState:
	var ctx: GaisComboContext = _ctx(player)
	return ctx.states.get(combo_action, null) if ctx else null


## Save file of the active profile (single player) or of the player's profile
## (null if the player has no profile -> nothing is saved)
func _saves_of(player: int) -> GaisComboSettings:
	if player < 0:
		return GaisComboSettings.get_instance()
	var local_players: Node = _local_players()
	if local_players == null:
		return null
	var profile: String = local_players.get_player_profile(player)
	return GaisComboSettings.get_instance(profile) if profile != "" else null


## ignored_actions + every action with one of the ignore_prefixes
func _build_ignore_list() -> void:
	_ignored = GaisSettings.get_actions(GaisSettings.COMBO_IGNORED_ACTIONS)
	for action: StringName in InputMap.get_actions():
		for prefix: String in GaisSettings.get_value(GaisSettings.COMBO_IGNORE_PREFIXES):
			if String(action).begins_with(prefix):
				if not _ignored.has(action):
					_ignored.append(action)
				break


func _matches_any(ctx: GaisComboContext, event: InputEvent, actions: Array[StringName]) -> bool:
	for action: StringName in actions:
		if _is_action(ctx, event, action):
			return true
	return false


## Like event.is_action_pressed(), but no error for actions that do not exist in the InputMap.
## Local players: uses the player's own key bindings.
func _is_action(ctx: GaisComboContext, event: InputEvent, action: StringName) -> bool:
	if not InputMap.has_action(action):
		return false
	# Actions of a switched-off input context (GaisInput) don't count as combo steps
	var gais_input: Node = get_node_or_null(^"/root/GaisInput") if is_inside_tree() else null
	if gais_input != null and not gais_input.is_action_enabled(action, ctx.player if ctx != null else -1):
		return false
	if ctx != null and ctx.player >= 0:
		var local_players: Node = _local_players()
		if local_players:
			return local_players.event_presses_action(ctx.player, event, action)
	return event.is_action_pressed(action)


func _local_players() -> Node:
	return get_node_or_null(^"/root/GaisLocalPlayers") if is_inside_tree() else null


func _input_source() -> int:
	return GaisSettings.get_int(GaisSettings.COMBO_INPUT_SOURCE)


func _mode_of(state: GaisComboState) -> int:
	return state.get_mode()


func _time_left_ms(state: GaisComboState, now: int) -> int:
	return state.get_time_left_ms(now)
