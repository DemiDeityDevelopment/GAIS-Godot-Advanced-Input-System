@tool
extends Resource
class_name GaisActionTriggerLibrary

## The hold / double tap / charge triggers of a project (one GaisActionTrigger each).
## Which library is loaded: Project -> Project Settings -> Gais -> Gais Input -> Trigger Library
## (empty = none, the game can still add triggers with GaisInput.add_trigger()).

@export var triggers: Array[GaisActionTrigger] = []


## Trigger with this target action (or null)
func get_trigger(action: StringName) -> GaisActionTrigger:
	for trigger: GaisActionTrigger in triggers:
		if trigger != null and trigger.action == action:
			return trigger
	return null
