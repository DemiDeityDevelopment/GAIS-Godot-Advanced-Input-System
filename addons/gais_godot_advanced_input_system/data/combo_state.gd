class_name GaisComboState
extends RefCounted

## Runtime state of one combo for one player (or the single player game), used by the
## GaisComboManager: current sequence, progress, timestamps and the combo's own cooldown.

var definition: GaisComboDefinition
## Current sequence incl. empty slots (as shown by the UI)
var sequence: Array[StringName] = []
## Default sequence from the library
var default_sequence: Array[StringName] = []
## Sequence without empty slots (this is what gets detected)
var steps: Array[StringName] = []
var progress: int = 0
var first_step_ms: int = 0
var last_step_ms: int = 0
## Own cooldown (only without Cancel Others On Trigger)
var cooldown_until_ms: int = 0


func set_sequence(value: Array[StringName]) -> void:
	sequence = value.duplicate()
	steps.clear()
	for step: StringName in sequence:
		if step != &"":
			steps.append(step)
	progress = 0


## Effective GaisComboLibrary.ComboMode (the definition's override or the project setting)
func get_mode() -> int:
	if definition.mode == GaisComboDefinition.ModeOverride.STANDARD:
		return GaisSettings.get_int(GaisSettings.COMBO_MODE)
	return int(definition.mode) - 1


## Time window in seconds (the definition's own or the project setting)
func get_window_sec() -> float:
	return definition.time_window if definition.time_window > 0.0 else GaisSettings.get_float(GaisSettings.COMBO_TIME_WINDOW)


## Milliseconds left until the combo times out (per step or for the whole combo)
func get_time_left_ms(now: int) -> int:
	var start: int = last_step_ms
	if GaisSettings.get_int(GaisSettings.COMBO_TIMING_MODE) == GaisComboLibrary.TimingMode.WHOLE_COMBO:
		start = first_step_ms
	return int(get_window_sec() * 1000.0) - (now - start)
