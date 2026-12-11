@tool
extends Resource
class_name GaisComboDefinition

## One combo: action name, input sequence and optional own values.
## Lives in a GaisComboLibrary. Values left at "Standard" (0 or -1) use the value from
## Project -> Project Settings -> Gais -> Combo Manager.

## Mode of this combo. STANDARD = Gais -> Combo Manager -> Default Mode.
enum ModeOverride {
	STANDARD,            ## Value from the project settings
	LOOSE,               ## Wrong keys are ignored
	LOOSE_WITH_BREAKERS, ## Wrong keys are ignored, except breaker actions
	STRICT,              ## Every wrong key breaks the combo
	STRICT_WITH_IGNORES, ## Breaks, except on ignored actions
}

## Off = the combo is not detected (but stays in the list)
@export var enabled: bool = true
## Action that is pressed when the combo fires (should exist in the InputMap, e.g. "combo_attack")
@export var action: StringName = &""
## Input sequence as InputMap actions (e.g. up, up, down). Empty entries are skipped.
@export var sequence: Array[StringName] = []

@export_group("Overrides")
## Time window in seconds. 0 = Gais -> Combo Manager -> Default Time Window.
@export_range(0.0, 10.0, 0.05, "or_greater") var time_window: float = 0.0
## Mode of this combo
@export var mode: ModeOverride = ModeOverride.STANDARD
## Lock after firing in seconds. -1 = Gais -> Combo Manager -> Global Cooldown.
@export_range(-1.0, 10.0, 0.05, "or_greater") var cooldown: float = -1.0
## If several combos finish with the same input, the higher priority wins
## (on a tie the longer combo). The others are reset.
@export var priority: int = 0


## In the inspector: action and sequence as a dropdown of all actions from the project settings
func _validate_property(property: Dictionary) -> void:
	if property.name != "action" and property.name != "sequence":
		return
	var names := PackedStringArray()
	for setting: Dictionary in ProjectSettings.get_property_list():
		var setting_name: String = setting.name
		if setting_name.begins_with("input/"):
			names.append(setting_name.trim_prefix("input/"))
	# Keep actions that are entered but do not exist (yet)
	var current: Array = [action] if property.name == "action" else sequence
	for entry: StringName in current:
		if entry != &"" and not names.has(String(entry)):
			names.append(String(entry))
	names.sort()
	if property.name == "action":
		property.hint = PROPERTY_HINT_ENUM_SUGGESTION
		property.hint_string = ",".join(names)
	else:
		property.hint = PROPERTY_HINT_TYPE_STRING
		property.hint_string = "%d/%d:%s" % [TYPE_STRING_NAME, PROPERTY_HINT_ENUM_SUGGESTION, ",".join(names)]


## Input sequence without empty entries
func get_steps() -> Array[StringName]:
	var steps: Array[StringName] = []
	for step: StringName in sequence:
		if step != &"":
			steps.append(step)
	return steps
