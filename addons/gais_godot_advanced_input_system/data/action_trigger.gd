@tool
extends Resource
class_name GaisActionTrigger

## A special way to press one action: hold it, tap it twice or charge it.
## When the trigger fires, GaisInput "presses" the target action for one frame (like a combo),
## so the game reads it with Input.is_action_just_pressed(action) (target in the InputMap),
## GaisInput.is_action_just_pressed(action) or GaisLocalPlayers for local players.
## Lives in an GaisActionTriggerLibrary (Gais -> Gais Input -> Trigger Library) or is added with
## GaisInput.add_trigger().

enum Type {
	HOLD,       ## Fires once when the source action was held for `time` seconds
	DOUBLE_TAP, ## Fires on the second press when it comes within `time` seconds after the first
	CHARGE,     ## Charges while held (GaisInput.get_charge()), fires on release with the charge level
}

## Off = the trigger is ignored
@export var enabled: bool = true
@export var type: Type = Type.HOLD
## The action the player presses (e.g. "jump")
@export var source_action: StringName = &""
## The action that is pressed when the trigger fires (e.g. "super_jump"). Add it to the
## InputMap (without events) so Input.is_action_just_pressed() works too.
@export var action: StringName = &""
## HOLD: hold time. DOUBLE_TAP: max time between both presses. CHARGE: time until fully charged.
@export_range(0.05, 5.0, 0.05, "or_greater", "suffix:s") var time: float = 0.5
## CHARGE only: below this charge level (0-1) a release does not fire
@export_range(0.0, 1.0, 0.01) var min_charge: float = 0.0


## In the inspector: both actions as a dropdown of all actions from the project settings
func _validate_property(property: Dictionary) -> void:
	if property.name != "action" and property.name != "source_action":
		return
	var names := PackedStringArray()
	for setting: Dictionary in ProjectSettings.get_property_list():
		var setting_name: String = setting.name
		if setting_name.begins_with("input/"):
			names.append(setting_name.trim_prefix("input/"))
	var current: StringName = action if property.name == "action" else source_action
	if current != &"" and not names.has(String(current)):
		names.append(String(current))
	names.sort()
	property.hint = PROPERTY_HINT_ENUM_SUGGESTION
	property.hint_string = ",".join(names)


func is_valid() -> bool:
	return enabled and source_action != &"" and action != &"" and source_action != action and time > 0.0
