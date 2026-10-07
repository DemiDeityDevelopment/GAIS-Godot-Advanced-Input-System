extends Node
class_name ComboHUD

@export var target_combo_action: StringName = &""

@export_category("UI Elements")
@export var step_slider: ProgressBar
@export var time_slider: ProgressBar

@export_category("Feedback Colors")
@export_group("Step Slider Colors")
## Setze den Alpha-Wert (A) auf 0, um die Farbänderung zu deaktivieren!
@export var step_success_color: Color = Color(0.0, 1.0, 0.0) 
@export var step_error_color: Color = Color(1.0, 0.0, 0.0)   
@export var step_interrupt_color: Color = Color(0.0, 0.0, 1.0) 

@export_group("Time Slider Colors")
## Setze den Alpha-Wert (A) auf 0, um die Farbänderung zu deaktivieren!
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


func _ready() -> void:
	if ComboManager:
		ComboManager.combo_progress_updated.connect(_on_progress_updated)
		ComboManager.combo_executed.connect(_on_combo_executed)
		ComboManager.combo_reset.connect(_on_combo_reset)
		
	if step_slider:
		default_color = step_slider.modulate
		
	if time_slider:
		default_time_color = time_slider.modulate
		
	if target_combo_action != &"":
		setup(target_combo_action)


func _process(_delta: float) -> void:
	if not ComboManager or not time_slider or target_combo_action == &"": 
		return
	
	if not _is_animating_time:
		time_slider.value = ComboManager.get_combo_time_left(target_combo_action)


func setup(action_name: StringName) -> void:
	target_combo_action = action_name
	_current_step = 0
	
	if not ComboManager: return
	
	if time_slider:
		time_slider.max_value = ComboManager.get_combo_max_time(target_combo_action)
		time_slider.value = 0.0
		time_slider.show_percentage = false
		
	if step_slider:
		step_slider.value = 0.0
		step_slider.show_percentage = false
		if ComboManager.combos.has(target_combo_action):
			step_slider.max_value = ComboManager.combos[target_combo_action].size()


# ==============================================================================
# --- SIGNAL CALLBACKS (VISUELLES FEEDBACK) ---
# ==============================================================================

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
	# --- BLAUER INTERRUPT ---
	if combo_action != target_combo_action: 
		if step_slider and _current_step > 0:
			_pending_reset = false 
			_ignore_zero_progress = true
			_is_animating_time = true
			_current_step = 0
			
			if _step_tween: _step_tween.kill()
			_step_tween = create_tween()
			_step_tween.tween_property(step_slider, "value", 0.0, 0.2)
			
			# NEU: Nur einfärben, wenn Alpha > 0
			if step_interrupt_color.a > 0.0:
				step_slider.modulate = step_interrupt_color 
				_step_tween.parallel().tween_property(step_slider, "modulate", default_color, 0.2)
			
			if time_slider:
				if _time_tween: _time_tween.kill()
				_time_tween = create_tween()
				_time_tween.tween_property(time_slider, "value", 0.0, 0.2)
				
				# NEU: Nur einfärben, wenn Alpha > 0
				if time_interrupt_color.a > 0.0:
					time_slider.modulate = time_interrupt_color
					_time_tween.parallel().tween_property(time_slider, "modulate", default_time_color, 0.2)
				
				_time_tween.tween_callback(func() -> void: _is_animating_time = false)
		return
	
	# --- NORMALER ERFOLG (eigene Combo) ---
	_pending_reset = false
	_ignore_zero_progress = true
	_is_animating_time = true 
	_current_step = 0
	
	if step_slider:
		step_slider.value = step_slider.max_value
		if _step_tween: _step_tween.kill()
		_step_tween = create_tween()
		_step_tween.tween_property(step_slider, "value", 0.0, 0.2).set_delay(0.2)
		
		# NEU: Nur einfärben, wenn Alpha > 0
		if step_success_color.a > 0.0:
			step_slider.modulate = step_success_color 
			_step_tween.parallel().tween_property(step_slider, "modulate", default_color, 0.2).set_delay(0.2)
		
	if time_slider:
		if _time_tween: _time_tween.kill()
		_time_tween = create_tween()
		_time_tween.tween_property(time_slider, "value", 0.0, 0.2).set_delay(0.2)
		
		# NEU: Nur einfärben, wenn Alpha > 0
		if time_success_color.a > 0.0:
			time_slider.modulate = time_success_color
			_time_tween.parallel().tween_property(time_slider, "modulate", default_time_color, 0.2).set_delay(0.2)
			
		_time_tween.tween_callback(func() -> void: _is_animating_time = false)


func _on_combo_reset(combo_action: StringName) -> void:
	if combo_action != target_combo_action: return
	
	# --- FIX: Das Schutzschild SOFORT aktivieren! ---
	# Dadurch wird das direkt danach eintreffende 0-Signal vom Manager geblockt.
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
		
		# Nur einfärben, wenn Alpha > 0
		if step_error_color.a > 0.0:
			step_slider.modulate = step_error_color 
			_step_tween.parallel().tween_property(step_slider, "modulate", default_color, 0.2)
		
	if time_slider:
		if _time_tween: _time_tween.kill()
		_time_tween = create_tween()
		_time_tween.tween_property(time_slider, "value", 0.0, 0.2)
		
		# Nur einfärben, wenn Alpha > 0
		if time_error_color.a > 0.0:
			time_slider.modulate = time_error_color
			_time_tween.parallel().tween_property(time_slider, "modulate", default_time_color, 0.2)
			
		_time_tween.tween_callback(func() -> void: _is_animating_time = false)
		
