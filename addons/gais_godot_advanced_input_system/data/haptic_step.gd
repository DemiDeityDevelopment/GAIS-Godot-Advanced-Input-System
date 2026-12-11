@tool
class_name GaisHapticStep
extends Resource

## One step of a GaisHapticPattern: vibrate for duration seconds, then pause.

## Weak (high-frequency) motor, 0..1
@export_range(0.0, 1.0, 0.01) var weak_magnitude: float = 0.5
## Strong (low-frequency) motor, 0..1. VR controllers use the stronger of both values as amplitude.
@export_range(0.0, 1.0, 0.01) var strong_magnitude: float = 0.5
@export_range(0.01, 5.0, 0.01, "or_greater", "suffix:s") var duration: float = 0.1
## Silence after this step
@export_range(0.0, 5.0, 0.01, "or_greater", "suffix:s") var pause_after: float = 0.0


func _init(p_weak: float = 0.5, p_strong: float = 0.5, p_duration: float = 0.1, p_pause_after: float = 0.0) -> void:
	weak_magnitude = p_weak
	strong_magnitude = p_strong
	duration = p_duration
	pause_after = p_pause_after
