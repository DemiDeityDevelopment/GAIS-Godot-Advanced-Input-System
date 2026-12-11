@tool
extends Node
class_name GaisInputTextPrompt

## Shows input icons inside the text of a RichTextLabel: "Press [input=jump] to jump".
## Add it as a separate node next to (or below) your label and point target at it, so the label
## can keep its own script. Without a target the parent is used if it is a RichTextLabel.
## Write the text with [input=action] tags into the label as usual. When code sets a new text
## on the label later, it is picked up automatically. It is translated (GaisTranslation: CSV keys work, the translation can move the tag), then every
## [input=action] tag becomes the icon of the action's current binding. Updates itself on device
## switch, rebinding, profile switch and language change. Tag options: see GaisInputText
## (player=, style=, index=, pressed=, text).

## The label that shows the text (bbcode_enabled is switched on). Empty = parent RichTextLabel.
@export var target: RichTextLabel:
	set(value):
		target = value
		update_configuration_warnings()
		refresh()
## Height of the icons in pixels. 0 = the font height of the label.
@export_range(0, 256, 1, "suffix:px") var icon_height: int = 0:
	set(value):
		icon_height = value
		refresh()
## Icon style index of the theme (e.g. 0 = default, 1 = outline)
@export var style_index: int = 0:
	set(value):
		style_index = value
		refresh()
## Style shown while the action of an icon is held, e.g. 1 = outline. -1 = icons never switch.
## Single tags can set it themselves with pressed=N.
@export var pressed_style_index: int = -1:
	set(value):
		pressed_style_index = value
		refresh()
## 0 = single player (active device), 1-8 = icons of this local player (device + own bindings)
@export_range(0, 8, 1) var player_number: int = 0:
	set(value):
		player_number = value
		_connect_signals()
		refresh()

var _label_text: String = ""
var _last_output: String = ""
var _held: Array[StringName] = []


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	add_to_group(GaisActionBindings.GRP_SINGLE_PROMPTS)
	_connect_signals()
	refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		refresh()


func _get_configuration_warnings() -> PackedStringArray:
	var warnings: PackedStringArray = []
	if get_label() == null:
		warnings.append("No target RichTextLabel assigned (and the parent is no RichTextLabel).")
	return warnings


## The label in use: target, or the parent if it is a RichTextLabel
func get_label() -> RichTextLabel:
	if target != null:
		return target
	return get_parent() as RichTextLabel


## The label text before icons are inserted (with the [input=...] tags)
func get_source_text() -> String:
	_adopt_label_text()
	return _label_text


## Sets a new text with [input=...] tags (same as setting label.text)
func set_source_text(value: String) -> void:
	_label_text = value
	refresh()


## Called by GaisActionBindings after an InputMap change (same group as GaisSingleInputPrompt)
func update_visual() -> void:
	refresh()


## Rebuilds the label text with the current icons
func refresh() -> void:
	if not is_node_ready() or Engine.is_editor_hint():
		return
	var label: RichTextLabel = get_label()
	if label == null:
		return
	_adopt_label_text()
	label.bbcode_enabled = true
	var height: int = icon_height
	if height <= 0:
		height = label.get_theme_font_size(&"normal_font_size")
	var source: String = GaisTranslation.translate(get_source_text())
	_held = _held_actions(source)
	_last_output = GaisInputText.to_bbcode(source, player_number - 1, height, style_index, pressed_style_index)
	label.text = _last_output


## Takes over a text the game wrote into the label (anything that is not our own output)
func _adopt_label_text() -> void:
	var label: RichTextLabel = get_label()
	if label != null and label.text != _last_output:
		_label_text = label.text
		_last_output = label.text


## Rebuilds when the game sets a new label text, and (pressed style active) when an action of
## the text is pressed or released
func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var label: RichTextLabel = get_label()
	if label == null:
		return
	if label.text != _last_output:
		refresh()
		return
	var held: Array[StringName] = _held_actions(GaisTranslation.translate(_label_text))
	if held != _held:
		refresh()


func _held_actions(source: String) -> Array[StringName]:
	var result: Array[StringName] = []
	if not _switches_style(source):
		return result
	for action: StringName in GaisInputText.get_actions(source):
		if GaisInputText.is_action_held(action, player_number - 1):
			result.append(action)
	return result


func _switches_style(source: String) -> bool:
	return pressed_style_index >= 0 or GaisInputText.uses_pressed_option(source)


func _connect_signals() -> void:
	if Engine.is_editor_hint() or not is_inside_tree():
		return
	var device_manager: Node = get_node_or_null(^"/root/GaisDeviceManager")
	if device_manager != null and not device_manager.device_changed.is_connected(_on_device_changed):
		device_manager.device_changed.connect(_on_device_changed)
	var input_loader: Node = get_node_or_null(^"/root/GaisInputLoader")
	if input_loader != null and not input_loader.profile_changed.is_connected(_on_profile_changed):
		input_loader.profile_changed.connect(_on_profile_changed)
	var local_players: Node = get_node_or_null(^"/root/GaisLocalPlayers")
	if local_players != null and not local_players.player_bindings_changed.is_connected(_on_player_changed):
		local_players.player_bindings_changed.connect(_on_player_changed)
		local_players.player_joined.connect(func(player: int, _device: int) -> void: _on_player_changed(player))
		local_players.player_device_restored.connect(func(player: int, _device: int) -> void: _on_player_changed(player))


func _on_device_changed(_device: int) -> void:
	# Local players have their own device, the global switch does not concern them
	if player_number <= 0:
		refresh()


func _on_profile_changed(_profile: String) -> void:
	refresh()


func _on_player_changed(player: int) -> void:
	if player == player_number - 1:
		refresh()
