extends Node
class_name GaisComboHUD

@export var target_combo_action: StringName = &""
## Local multiplayer: show only this player's combo progress.
## Player number: 1 = player 1, 2 = player 2, ... 0 = single player (global combos).
@export_range(0, 8) var player_number: int = 0
## GaisLocalPlayers index of player_number for code (0 = player 1, -1 = single player)
var local_player: int:
	get:
		return player_number - 1
	set(value):
		player_number = maxi(value, -1) + 1

@export_category("UI Elements")
@export var step_slider: ProgressBar
@export var time_slider: ProgressBar

@export_category("Feedback Colors")
@export_group("Step Slider Colors")
## Set the alpha value (A) to 0 to disable the color change.
@export var step_success_color: Color = Color(0.0, 1.0, 0.0) 
@export var step_error_color: Color = Color(1.0, 0.0, 0.0)   
@export var step_interrupt_color: Color = Color(0.0, 0.0, 1.0) 

@export_group("Time Slider Colors")
## Set the alpha value (A) to 0 to disable the color change.
@export var time_success_color: Color = Color(0.0, 1.0, 0.0) 
@export var time_error_color: Color = Color(1.0, 0.0, 0.0)   
@export var time_interrupt_color: Color = Color(0.0, 0.0, 1.0) 

var default_color: Color = Color(1.0, 1.0, 1.0)
var default_time_color: Color = Color(1.0, 1.0, 1.0) 

var _step_tween: Tween
var _time_tween: Tween 

var _ignore_zero_progress: bool = false
var _is_animating_time: bool = false 
var _current_step: int = 0 
var _pending_reset: bool = false 



## The GaisComboManager autoload, or null when it was removed (Project Settings -> Globals).
## Looked up by path so this script also compiles without the autoload.
var _combo_manager:
	get:
		return get_node_or_null(^"/root/GaisComboManager") if is_inside_tree() else null

func _ready() -> void:
	if _combo_manager:
		_combo_manager.combo_progress_updated.connect(_on_global_progress_updated)
		_combo_manager.combo_executed.connect(_on_global_combo_executed)
		_combo_manager.combo_reset.connect(_on_global_combo_reset)
		if _combo_manager.has_signal(&"player_combo_progress_updated"):
			_combo_manager.player_combo_progress_updated.connect(_on_player_progress_updated)
			_combo_manager.player_combo_executed.connect(_on_player_combo_executed)
			_combo_manager.player_combo_reset.connect(_on_player_combo_reset)
		
	if step_slider:
		default_color = step_slider.modulate
		
	if time_slider:
		default_time_color = time_slider.modulate
		
	if target_combo_action != &"":
		setup(target_combo_action)


func _process(_delta: float) -> void:
	if not _combo_manager or not time_slider or target_combo_action == &"": 
		return
	
	if not _is_animating_time:
		time_slider.value = _combo_manager.get_combo_time_left(target_combo_action, local_player)


func setup(action_name: StringName) -> void:
	target_combo_action = action_name
	_current_step = 0
	
	if not _combo_manager: return
	
	if time_slider:
		time_slider.max_value = _combo_manager.get_combo_max_time(target_combo_action)
		time_slider.value = 0.0
		time_slider.show_percentage = false
		
	if step_slider:
		step_slider.value = 0.0
		step_slider.show_percentage = false
		if _combo_manager.has_combo(target_combo_action):
			step_slider.max_value = _combo_manager.get_step_count(target_combo_action)


# ==============================================================================
# --- SIGNAL CALLBACKS (VISUAL FEEDBACK) ---
# ==============================================================================

# Global signals only for local_player = -1, player signals only for the own player

func _on_global_progress_updated(combo_action: StringName, current_step: int, max_steps: int) -> void:
	if local_player < 0:
		_on_progress_updated(combo_action, current_step, max_steps)


func _on_global_combo_executed(combo_action: StringName) -> void:
	if local_player < 0:
		_on_combo_executed(combo_action)


func _on_global_combo_reset(combo_action: StringName) -> void:
	if local_player < 0:
		_on_combo_reset(combo_action)


func _on_player_progress_updated(player: int, combo_action: StringName, current_step: int, max_steps: int) -> void:
	if player == local_player:
		_on_progress_updated(combo_action, current_step, max_steps)


func _on_player_combo_executed(player: int, combo_action: StringName) -> void:
	if player == local_player:
		_on_combo_executed(combo_action)


func _on_player_combo_reset(player: int, combo_action: StringName) -> void:
	if player == local_player:
		_on_combo_reset(combo_action)


func _on_progress_updated(combo_action: StringName, current_step: int, max_steps: int) -> void:
	if combo_action != target_combo_action: return
	
	if current_step == 0:
		if _ignore_zero_progress:
			_ignore_zero_progress = false
			_current_step = 0
			return
			
		_pending_reset = true
		await get_tree().process_frame
		if not _pending_reset: return 
		
	_ignore_zero_progress = false
	_is_animating_time = false
	_current_step = current_step
	
	if time_slider:
		time_slider.modulate = default_time_color
		if _time_tween: _time_tween.kill()
	
	if step_slider:
		step_slider.max_value = max_steps
		step_slider.modulate = default_color
		
		if _step_tween: _step_tween.kill()
		_step_tween = create_tween()
		_step_tween.tween_property(step_slider, "value", float(current_step), 0.1).set_trans(Tween.TRANS_SINE)


func _on_combo_executed(combo_action: StringName) -> void:
	# --- BLUE INTERRUPT ---
	if combo_action != target_combo_action: 
		# If a combo does not cancel the others, this one simply keeps running
		if _combo_manager.has_method("cancels_others_on_trigger") and not _combo_manager.cancels_others_on_trigger():
			return
		if step_slider and _current_step > 0:
			_pending_reset = false 
			_ignore_zero_progress = true
			_is_animating_time = true
			_current_step = 0
			
			if _step_tween: _step_tween.kill()
			_step_tween = create_tween()
			_step_tween.tween_property(step_slider, "value", 0.0, 0.2)
			
			# Only color if alpha > 0
			if step_interrupt_color.a > 0.0:
				step_slider.modulate = step_interrupt_color 
				_step_tween.parallel().tween_property(step_slider, "modulate", default_color, 0.2)
			
			if time_slider:
				if _time_tween: _time_tween.kill()
				_time_tween = create_tween()
				_time_tween.tween_property(time_slider, "value", 0.0, 0.2)
				
				# Only color if alpha > 0
				if time_interrupt_color.a > 0.0:
					time_slider.modulate = time_interrupt_color
					_time_tween.parallel().tween_property(time_slider, "modulate", default_time_color, 0.2)
				
				_time_tween.tween_callback(func() -> void: _is_animating_time = false)
		return
	
	# --- NORMAL SUCCESS (own combo) ---
	_pending_reset = false
	_ignore_zero_progress = true
	_is_animating_time = true 
	_current_step = 0
	
	if step_slider:
		step_slider.value = step_slider.max_value
		if _step_tween: _step_tween.kill()
		_step_tween = create_tween()
		_step_tween.tween_property(step_slider, "value", 0.0, 0.2).set_delay(0.2)
		
		# Only color if alpha > 0
		if step_success_color.a > 0.0:
			step_slider.modulate = step_success_color 
			_step_tween.parallel().tween_property(step_slider, "modulate", default_color, 0.2).set_delay(0.2)
		
	if time_slider:
		if _time_tween: _time_tween.kill()
		_time_tween = create_tween()
		_time_tween.tween_property(time_slider, "value", 0.0, 0.2).set_delay(0.2)
		
		# Only color if alpha > 0
		if time_success_color.a > 0.0:
			time_slider.modulate = time_success_color
			_time_tween.parallel().tween_property(time_slider, "modulate", default_time_color, 0.2).set_delay(0.2)
			
		_time_tween.tween_callback(func() -> void: _is_animating_time = false)


func _on_combo_reset(combo_action: StringName) -> void:
	if combo_action != target_combo_action: return
	
	# --- Activate the guard IMMEDIATELY ---
	# This blocks the 0 signal the manager sends right afterwards.
	_ignore_zero_progress = true 
	
	_pending_reset = true
	await get_tree().process_frame
	if not _pending_reset: return 
	
	_is_animating_time = true 
	_current_step = 0
	
	if step_slider:
		if _step_tween: _step_tween.kill()
		_step_tween = create_tween()
		_step_tween.tween_property(step_slider, "value", 0.0, 0.2)
		
		# Only color if alpha > 0
		if step_error_color.a > 0.0:
			step_slider.modulate = step_error_color 
			_step_tween.parallel().tween_property(step_slider, "modulate", default_color, 0.2)
		
	if time_slider:
		if _time_tween: _time_tween.kill()
		_time_tween = create_tween()
		_time_tween.tween_property(time_slider, "value", 0.0, 0.2)
		
		# Only color if alpha > 0
		if time_error_color.a > 0.0:
			time_slider.modulate = time_error_color
			_time_tween.parallel().tween_property(time_slider, "modulate", default_time_color, 0.2)
			
		_time_tween.tween_callback(func() -> void: _is_animating_time = false)
		
