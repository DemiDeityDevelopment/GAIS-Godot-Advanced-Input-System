extends Node

# --- SIGNALE FÜR HUD ---
signal combo_progress_updated(combo_action: StringName, current_step: int, max_steps: int)
signal combo_executed(combo_action: StringName)
signal combo_reset(combo_action: StringName)
# --- SIGNALE FÜR ComboEditPromt ---
signal combo_bindings_changed

# ==============================================================================
# --- KONSTANTEN ---
# ==============================================================================
const SUCCESS_MSG: String = "⚡ COMBO ACTIVATE: "

# ==============================================================================
# --- ENUMS ---
# ==============================================================================
enum ComboMode {
	LOOSE,               # Ignoriert alle falschen Tasten (Button Mashing erlaubt)
	LOOSE_WITH_BREAKERS, # Ignoriert falsche Tasten, außer es sind definierte Breaker
	STRICT,              # JEDER falsche Tastendruck bricht die Combo ab
	STRICT_WITH_IGNORES  # Strikter Abbruch, AUSSER bei definierten Ignore-Tasten
}

#Combo Settings
## Wenn true, wird bei jeder erfolgreichen Combo eine Meldung in der Konsole ausgegeben.
var show_debug_prints: bool = false

#General Settings
var default_time_window: float = 2.0
var combo_mode: ComboMode = ComboMode.STRICT_WITH_IGNORES

var combo_time_windows: Dictionary = {
	&"combo_attack": 2.0,
	&"combo_magic": 2.0,
	&"combo_block": 2.0
}
# Filter & Exceptions
## Alle Actions, die hier drin stehen, werden im STRICT_WITH_IGNORES Modus durchgewunken.
var ignored_actions: Array[StringName] = []

## Jede Action in der InputMap, die mit einem dieser Strings beginnt, wird automatisch
## beim Spielstart zu den 'ignored_actions' hinzugefügt!
var ignore_prefixes: Array[String] = ["ui_"]

## Alle Actions, die hier stehen, brechen die Combo im LOOSE_WITH_BREAKERS Modus sofort ab (z.B. &"block").
var breaker_actions: Array[StringName] = []

# ==============================================================================
# --- COMBO CONTROL & COOLDOWN ---
# ==============================================================================
var is_active: bool = true
var global_cooldown: float = 0.5

# Combos
var combos: Dictionary = {
	&"combo_attack": [&"up", &"up", &"down"],
	&"combo_magic": [&"left", &"up", &"down"],
	&"combo_block": [&"right", &"up", &"down"],
}

var default_combos: Dictionary = {}
var _is_on_cooldown: bool = false
var _cooldown_timer: Timer


func _ready() -> void:
	default_combos = combos.duplicate(true)
	
	# --- Automatische Prefix-Filterung (Wird nur 1x beim Start berechnet!) ---
	var all_actions: Array[StringName] = InputMap.get_actions()
	for action: StringName in all_actions:
		var action_str: String = String(action)
		for prefix: String in ignore_prefixes:
			if action_str.begins_with(prefix):
				if not ignored_actions.has(action):
					ignored_actions.append(action)
				break # Prefix gefunden, nächste Action prüfen
	
	_cooldown_timer = Timer.new()
	_cooldown_timer.one_shot = true
	_cooldown_timer.timeout.connect(_on_cooldown_finished)
	add_child(_cooldown_timer)
	
	var res: ComboSettingsResource = ComboSettingsResource.get_instance()
	for combo_key: StringName in combos.keys():
		if res.has_combo(combo_key):
			combos[combo_key] = res.get_combo(combo_key)
			
	for combo_key: StringName in combos.keys():
		_create_listener(combo_key)


func reload_combo_listener(combo_name: StringName) -> void:
	if not combos.has(combo_name): return
	
	var listener_name: String = "Listener_" + String(combo_name)
	var old_listener: Node = get_node_or_null(listener_name)
	if old_listener:
		old_listener.queue_free()
		remove_child(old_listener)
		
	_create_listener(combo_name)


func _create_listener(combo_key: StringName) -> void:
	var sequence: Array = combos[combo_key]
	var typed_sequence: Array[StringName] = []
	for action: StringName in sequence:
		typed_sequence.append(action)
		
	var time_window: float = combo_time_windows.get(combo_key, default_time_window)
		
	var listener := ComboListener.new()
	listener.name = "Listener_" + String(combo_key)
	
	listener.setup(combo_key, typed_sequence, time_window, combo_mode, ignored_actions, breaker_actions)
	add_child(listener)


func get_combo_max_time(combo_action: StringName) -> float:
	return combo_time_windows.get(combo_action, default_time_window)


func get_combo_time_left(combo_action: StringName) -> float:
	var listener_name: String = "Listener_" + String(combo_action)
	var listener: Node = get_node_or_null(listener_name)
	
	if listener and listener._timer != null and listener._timer.time_left > 0:
		return listener._timer.time_left
		
	return 0.0


# ==============================================================================
# --- INTERNE COOLDOWN LOGIK ---
# ==============================================================================
func silent_reset_all() -> void:
	for child: Node in get_children():
		if child is ComboListener:
			child.silent_reset()


func start_global_cooldown() -> void:
	silent_reset_all()
	if global_cooldown > 0.0:
		_is_on_cooldown = true
		_cooldown_timer.start(global_cooldown)


func _on_cooldown_finished() -> void:
	_is_on_cooldown = false

func is_accepting_inputs() -> bool:
	return is_active and not _is_on_cooldown

# ==============================================================================
# INNER CLASS: ComboListener
# ==============================================================================
class ComboListener extends Node:
	var combo_action: StringName
	var sequence: Array[StringName]
	var seq_size: int
	
	var mode: int # Speichert das ComboMode Enum
	var ignored: Array[StringName]
	var breakers: Array[StringName]
	
	var _buffer: Array[StringName] = []
	var _timer: Timer
	
	
	func setup(p_action: StringName, p_seq: Array[StringName], p_time: float, p_mode: int, p_ign: Array[StringName], p_break: Array[StringName]) -> void:
		combo_action = p_action
		mode = p_mode
		ignored = p_ign
		breakers = p_break
		
		sequence = []
		for action: StringName in p_seq:
			if action != &"":
				sequence.append(action)
				
		seq_size = sequence.size()
		if seq_size == 0: return
					
		_timer = Timer.new()
		_timer.wait_time = p_time 
		_timer.one_shot = true
		_timer.timeout.connect(_on_timeout)
		add_child(_timer)


	func _input(event: InputEvent) -> void:
		var manager: Node = get_parent()
		
		if manager.has_method("is_accepting_inputs"):
			if not manager.is_accepting_inputs():
				return
			
		if _timer == null: return
		if not event.is_pressed() or event.is_echo(): return
		if event is InputEventMouseMotion: return
		if event is InputEventJoypadMotion and abs(event.axis_value) < 0.5: return
			
		if not (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton):
			return
				
		var expected_action: StringName = sequence[_buffer.size()]
		
		if event.is_action_pressed(expected_action):
			_buffer.append(expected_action)
			_timer.start()
			
			if _buffer.size() == seq_size:
				_trigger_combo()
			else:
				_notify_progress()
		else:
			if _buffer.is_empty(): 
				return 
				
			match mode:
				0: 
					pass 
				1: 
					if _is_event_in_list(event, breakers):
						_break_combo()
				2: 
					_break_combo()
				3: 
					if not _is_event_in_list(event, ignored):
						_break_combo()


	func _is_event_in_list(event: InputEvent, list: Array[StringName]) -> bool:
		for action: StringName in list:
			if event.is_action_pressed(action):
				return true
		return false


	func _break_combo() -> void:
		_timer.stop()
		_on_timeout()


	func _trigger_combo() -> void:
		get_viewport().set_input_as_handled()
		
		_buffer.clear()
		_timer.stop()
		
		var manager: Node = get_parent()
		
		# --- NEU: Abfrage des Debug-Schalters ---
		if manager.get("show_debug_prints"):
			print(SUCCESS_MSG, combo_action)
		
		manager.combo_executed.emit(combo_action)
		manager.combo_progress_updated.emit(combo_action, 0, seq_size)
		
		if manager.has_method("start_global_cooldown"):
			manager.start_global_cooldown()
		
		Input.action_press(combo_action)
		get_tree().process_frame.connect(
			func() -> void: Input.action_release(combo_action), 
			CONNECT_ONE_SHOT
		)


	func _on_timeout() -> void:
		_buffer.clear()
		var manager: Node = get_parent()
		manager.combo_reset.emit(combo_action)
		manager.combo_progress_updated.emit(combo_action, 0, seq_size)


	func silent_reset() -> void:
		if _buffer.is_empty(): return
		_buffer.clear()
		if _timer: _timer.stop()
		var manager: Node = get_parent()
		manager.combo_progress_updated.emit(combo_action, 0, seq_size)


	func _notify_progress() -> void:
		var current_match: int = 0
		var buf_size: int = _buffer.size()
		
		for i: int in range(1, buf_size + 1):
			if i > seq_size: continue
				
			var is_match: bool = true
			for j: int in range(i):
				if _buffer[buf_size - i + j] != sequence[j]:
					is_match = false
					break
					
			if is_match:
				current_match = i
				
		get_parent().combo_progress_updated.emit(combo_action, current_match, seq_size)
