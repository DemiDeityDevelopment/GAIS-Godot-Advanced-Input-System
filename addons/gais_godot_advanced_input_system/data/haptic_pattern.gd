@tool
class_name GaisHapticPattern
extends Resource

## A vibration pattern made of steps, e.g. a double pulse for "damage" or a long rumble for "explosion".
## Play it with GaisDeviceManager.play_haptic(pattern) (controller) or GaisDeviceManager.play_haptic_vr(hand, pattern).

@export var steps: Array[GaisHapticStep] = []
## How often the steps are played (1 = once)
@export_range(1, 20, 1, "or_greater") var repeat: int = 1


## Total length in seconds (all steps and pauses, times repeat)
func get_duration() -> float:
	var total: float = 0.0
	for step: GaisHapticStep in steps:
		if step != null:
			total += step.duration + step.pause_after
	return total * maxi(repeat, 1)


## Quick pattern with a single step
static func pulse(weak: float, strong: float, duration: float) -> GaisHapticPattern:
	var pattern := GaisHapticPattern.new()
	pattern.steps.append(GaisHapticStep.new(weak, strong, duration))
	return pattern
