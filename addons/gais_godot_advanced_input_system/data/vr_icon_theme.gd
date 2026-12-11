@tool
extends GaisInputIconTheme
class_name GaisVRIconTheme

## Icon theme for VR controllers (Meta Quest, Valve Index, Steam Frame, ...).
##
## VR input does not arrive as InputEvent: XRController3D reports the names of the OpenXR
## actions instead (signals button_pressed(name), input_float_changed(name, value),
## input_vector2_changed(name, value)). So this theme maps ACTION NAMES to icons, once per hand.
##
## The keys are the action names of your OpenXR action map. The defaults are the names of
## Godot's default action map (trigger, grip, ax_button, primary, ...). You can add any
## name of your own action map (e.g. "bumper", "dpad_up").
##
## Variants are resolved automatically: "trigger_click", "trigger_touch", "trigger_value" -> "trigger",
## "grip_force" -> "grip", "ax_touch" -> "ax_button". So one entry covers all of them.
##
## Axes (stick / trackpad directions) are pairs [negative, positive].
## In OpenXR, Y is POSITIVE UP: "primary_y" = [down, up] (the opposite of a joypad!).

enum Hand { LEFT, RIGHT }

## Order of the inputs in the editor (other names follow alphabetically)
const INPUT_ORDER: PackedStringArray = [
	"trigger", "grip", "bumper", "ax_button", "by_button", "x_button", "y_button",
	"menu_button", "select_button", "system", "primary", "primary_click", "secondary", "secondary_click",
	"dpad_up", "dpad_down", "dpad_left", "dpad_right",
	"primary_x", "primary_y", "secondary_x", "secondary_y",
]
## Endings that are cut off when a name is not in the theme ("trigger_click" -> "trigger")
const VARIANT_SUFFIXES: PackedStringArray = ["_click", "_touch", "_value", "_force", "_pressed"]
## Other common names for the same input
const ALIASES: Dictionary = {
	"squeeze": "grip", "thumbstick": "primary", "trackpad": "secondary",
	"a_button": "ax_button", "b_button": "by_button", "menu": "menu_button",
}

# ==============================================================================
# --- LEFT HAND ---
# ==============================================================================
@export_category("Left Hand")
@export var left_prefix: String = ""
@export var left_inputs: Dictionary[String, String] = {
	"trigger": "", "grip": "", "ax_button": "", "by_button": "", "menu_button": "", "system": "",
	"primary": "", "primary_click": "", "secondary": "", "secondary_click": "",
}
@export var left_input_styles: Dictionary[String, Array] = {}
@export var left_axis_prefix: String = ""
## [negative, positive]. X: [left, right]. Y: [down, up] (OpenXR: up is positive)
@export var left_axes: Dictionary[String, PackedStringArray] = {
	"primary_x": PackedStringArray(["", ""]), "primary_y": PackedStringArray(["", ""]),
	"secondary_x": PackedStringArray(["", ""]), "secondary_y": PackedStringArray(["", ""]),
}
@export var left_axis_styles: Dictionary[String, Array] = {}

# ==============================================================================
# --- RIGHT HAND ---
# ==============================================================================
@export_category("Right Hand")
@export var right_prefix: String = ""
@export var right_inputs: Dictionary[String, String] = {
	"trigger": "", "grip": "", "ax_button": "", "by_button": "", "menu_button": "", "system": "",
	"primary": "", "primary_click": "", "secondary": "", "secondary_click": "",
}
@export var right_input_styles: Dictionary[String, Array] = {}
@export var right_axis_prefix: String = ""
## [negative, positive]. X: [left, right]. Y: [down, up] (OpenXR: up is positive)
@export var right_axes: Dictionary[String, PackedStringArray] = {
	"primary_x": PackedStringArray(["", ""]), "primary_y": PackedStringArray(["", ""]),
	"secondary_x": PackedStringArray(["", ""]), "secondary_y": PackedStringArray(["", ""]),
}
@export var right_axis_styles: Dictionary[String, Array] = {}


# ==============================================================================
# --- RUNTIME LOOKUP (INGAME) ---
# ==============================================================================

## Icon path of an action, e.g. get_input_path(GaisVRIconTheme.Hand.LEFT, "trigger_click", 0)
func get_input_path(hand: Hand, input_name: String, request_style: int, fallback: bool = true) -> String:
	var inputs: Dictionary = _inputs(hand)
	var key: String = resolve_input_name(inputs, input_name)
	if key != "" and inputs[key] != "":
		var resolved: int = _resolve_style_index(_input_styles(hand).get(key, []), request_style, fallback)
		if resolved != -1:
			return get_full_path(inputs[key], resolved, _prefix(hand))
	return get_unknown_path(request_style)


func get_input_path_by_name(hand: Hand, input_name: String, style_name: String, fallback: bool = true) -> String:
	var style_idx: int = styles.find(style_name)
	if style_idx == -1 and not fallback: return get_unknown_path(-1)
	return get_input_path(hand, input_name, style_idx, fallback)


## Icon path of one direction of an axis, e.g. get_axis_path(Hand.LEFT, "primary_y", 1.0, 0) = stick up
func get_axis_path(hand: Hand, axis_name: String, axis_value: float, request_style: int, fallback: bool = true) -> String:
	var axes: Dictionary = _axes(hand)
	if axes.has(axis_name) and axes[axis_name].size() >= 2:
		var is_positive: bool = axis_value > 0
		var icon_name: String = axes[axis_name][1 if is_positive else 0]
		if icon_name != "":
			var resolved: int = _resolve_paired_style(_axis_styles(hand).get(axis_name, []), 1 if is_positive else 0, request_style, fallback)
			if resolved != -1:
				return get_full_path(icon_name, resolved, _axis_prefix(hand))
	return get_unknown_path(request_style)


## Icon path for a Vector2 action (thumbstick / trackpad): the stronger direction wins.
## Below the deadzone the plain input icon is returned (e.g. "primary" -> stick without arrow).
func get_vector_path(hand: Hand, input_name: String, value: Vector2, request_style: int, fallback: bool = true, deadzone: float = 0.3) -> String:
	var base: String = ALIASES.get(input_name, input_name)
	if value.length() >= deadzone:
		var use_x: bool = absf(value.x) >= absf(value.y)
		var path: String = get_axis_path(hand, base + ("_x" if use_x else "_y"), value.x if use_x else value.y, request_style, fallback)
		if path != get_unknown_path(request_style):
			return path
	return get_input_path(hand, base, request_style, fallback)


## Readable name of an action, e.g. "Trigger Left" / "Button X". with_hand adds "Left " / "Right ".
func get_input_readable_name(hand: Hand, input_name: String, with_hand: bool = false) -> String:
	var inputs: Dictionary = _inputs(hand)
	var key: String = resolve_input_name(inputs, input_name)
	var result: String = ""
	if key != "" and inputs[key] != "":
		result = _format_raw_name(inputs[key], _prefix(hand))
	else:
		# Non-empty prefix argument = format the whole action name, don't cut its first word
		result = _format_raw_name(input_name, "-")
	if with_hand:
		result = ("Left " if hand == Hand.LEFT else "Right ") + result
	return result


## VR has no InputEvents, so the joypad/keyboard lookup does not apply.
func get_readable_name(event: InputEvent) -> String:
	return ""


## Hand of an XRController3D / tracker name ("left_hand" / "right_hand")
static func hand_from_tracker(tracker_name: StringName) -> Hand:
	return Hand.RIGHT if String(tracker_name).contains("right") else Hand.LEFT


static func hand_of(controller: XRController3D) -> Hand:
	return hand_from_tracker(controller.tracker)


## Key of the dictionary that stands for this action name ("" = none):
## exact name, alias, then the name without variant ending ("trigger_click" -> "trigger", "ax_touch" -> "ax_button").
static func resolve_input_name(inputs: Dictionary, input_name: String) -> String:
	if inputs.has(input_name):
		return input_name
	var alias: String = ALIASES.get(input_name, "")
	if alias != "" and inputs.has(alias):
		return alias
	for suffix: String in VARIANT_SUFFIXES:
		if input_name.ends_with(suffix):
			var base: String = input_name.trim_suffix(suffix)
			base = ALIASES.get(base, base)
			if inputs.has(base):
				return base
			if inputs.has(base + "_button"):
				return base + "_button"
	return ""


# ==============================================================================
# --- HELPERS ---
# ==============================================================================

func _inputs(hand: Hand) -> Dictionary:
	return left_inputs if hand == Hand.LEFT else right_inputs

func _input_styles(hand: Hand) -> Dictionary:
	return left_input_styles if hand == Hand.LEFT else right_input_styles

func _prefix(hand: Hand) -> String:
	return left_prefix if hand == Hand.LEFT else right_prefix

func _axes(hand: Hand) -> Dictionary:
	return left_axes if hand == Hand.LEFT else right_axes

func _axis_styles(hand: Hand) -> Dictionary:
	return left_axis_styles if hand == Hand.LEFT else right_axis_styles

func _axis_prefix(hand: Hand) -> String:
	return left_axis_prefix if hand == Hand.LEFT else right_axis_prefix


## Style maps of axes are interleaved per style: [neg0, pos0, neg1, pos1, ...]
func _resolve_paired_style(allowed: Array, start_idx: int, request_style: int, fallback: bool) -> int:
	if allowed.is_empty():
		return -1
	var direct: int = request_style * 2 + start_idx
	if request_style >= 0 and direct < allowed.size() and allowed[direct] != -1:
		return request_style
	if fallback:
		for i in range(start_idx, allowed.size(), 2):
			if allowed[i] != -1:
				return allowed[i]
	return -1
