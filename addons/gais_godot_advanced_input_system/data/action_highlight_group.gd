@tool
extends Resource
class_name GaisActionHighlightGroup

## A highlight group for GaisVisualKeyboardAndMouse: which actions are marked and how.
## All settings of a group live here together.

## How the key is marked
enum HighlightStyle {
	FRAME,          ## Frame only
	FILL,           ## Semi-transparent fill only
	FRAME_AND_FILL, ## Frame and fill
}

## Which keys of an action are shown if it is bound to several keys
enum DisplayMode {
	ALL,    ## All keys of the action
	FIRST,  ## Only the first max_visible keys
	CYCLE,  ## Always one key, changes every cycle_speed seconds (see GaisVisualKeyboardAndMouse)
}

## Off = the group is ignored completely
@export var enabled: bool = true
## Text on the pin
@export var label: String = ""
## Actions from the InputMap (dropdown of the project's actions)
@export var actions: Array[String] = []
## Color for frame, fill, pin and line
@export var color: Color = Color(1.0, 0.8, 0.0, 1.0)

@export_group("Highlight")
@export var style: HighlightStyle = HighlightStyle.FRAME
@export_range(1, 12) var frame_width: int = 3
## Opacity of the fill (only for FILL / FRAME_AND_FILL)
@export_range(0.0, 1.0) var fill_alpha: float = 0.25
@export var display_mode: DisplayMode = DisplayMode.CYCLE
## Only for DisplayMode FIRST
@export_range(1, 20) var max_visible: int = 1
## Frame and fill pulse gently (opacity changes)
@export var pulse: bool = false
## Duration of one pulse cycle in seconds
@export_range(0.2, 5.0) var pulse_speed: float = 1.2

@export_group("Pin & Line")
## Container (BoxContainer) where the pin with the label appears. Path relative to the
## GaisVisualKeyboardAndMouse node (e.g. "../VBoxContainer/HBoxContainerTop"). Empty = no pin, no line.
@export var pin_container: NodePath
@export var show_line: bool = true
@export_range(0.0, 1.0) var line_alpha: float = 0.6
@export_range(1.0, 10.0) var line_width: float = 3.0


## In the inspector: actions as a dropdown of all actions from the project settings
func _validate_property(property: Dictionary) -> void:
	if property.name != "actions":
		return
	var names := PackedStringArray()
	for setting: Dictionary in ProjectSettings.get_property_list():
		var setting_name: String = setting.name
		if setting_name.begins_with("input/"):
			names.append(setting_name.trim_prefix("input/"))
	# Keep actions that are entered but do not exist (yet)
	for action: String in actions:
		if action != "" and not names.has(action):
			names.append(action)
	names.sort()
	property.hint = PROPERTY_HINT_TYPE_STRING
	property.hint_string = "%d/%d:%s" % [TYPE_STRING, PROPERTY_HINT_ENUM, ",".join(names)]


## Resolve the pin container: relative to the controller, otherwise relative to the scene root
func resolve_container(controller: Node) -> BoxContainer:
	if pin_container.is_empty():
		return null
	var node: Node = controller.get_node_or_null(pin_container)
	if node == null and controller.owner != null:
		node = controller.owner.get_node_or_null(pin_container)
	return node as BoxContainer
