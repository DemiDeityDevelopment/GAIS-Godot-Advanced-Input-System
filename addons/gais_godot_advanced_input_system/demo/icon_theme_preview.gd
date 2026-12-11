extends Control
class_name GaisIconThemePreview

## Icon theme editor / preview.
## 1. Run the scene (F6) and pick a theme at the top ('Icon Theme' in the inspector = theme opened at start).
## 2. Edit folder, data type, styles, fallback icon, prefixes and every icon name.
##    Images and tooltips update immediately.
## 3. Press "Save": the style maps are regenerated and the .tres file is written.
##
## Theme types: controller (joypad), keyboard + mouse, VR (OpenXR action names per hand).
## Tools: "Analyze folder", "Use suggested styles", "Auto-map empty entries",
## "Bake" / "Extract" next to every table prefix, duplicate warning and a live input test.
## The logic lives in data/icon_theme_tools.gd (GaisIconThemeTools).
##
## Red row = no file exists for this name in any style.
## Orange row = the same file is used by another entry (only with "Warn about duplicates").
## Yellow row = filled by Auto-map and not checked yet (editing the name clears it).
## Grey "—" = this style does not exist for the entry (not an error).
## The static layout lives in icon_theme_preview.tscn, only the tables are generated here.

## Theme opened at start (optional, otherwise the first theme in the themes folder)
@export var icon_theme: GaisInputIconTheme
## Folder whose .tres themes are listed in the theme selection
@export_dir var themes_folder: String = "res://addons/gais_godot_advanced_input_system/resources/icon_themes/"
@export var icon_size: Vector2 = Vector2(48, 48)
## Fixed column widths, so every table has the same layout
@export var input_column_width: float = 220.0
@export var name_column_width: float = 380.0
@export var style_column_width: float = 120.0
## Only show entries that have problems (applied when the tables are built)
@export var only_problems: bool = false

## Image types the editor offers (all are imported by Godot as Texture2D)
const SUPPORTED_DATA_TYPES: PackedStringArray = [".svg", ".png", ".webp", ".jpg"]

const COLOR_OK := Color(0.85, 0.85, 0.85)
const COLOR_ERROR := Color(1.0, 0.35, 0.35)
const COLOR_EMPTY := Color(0.5, 0.5, 0.5)
const COLOR_GOOD := Color(0.5, 1.0, 0.5)
const COLOR_DUPLICATE := Color(1.0, 0.65, 0.2)
const COLOR_AUTO := Color(1.0, 0.9, 0.3)
const COLOR_HIGHLIGHT := Color(0.3, 0.8, 1.0)

## Name tables and deadzones live in GaisIconThemeLiveInput (also used by the live input test)
const LIVE_STICK_DEADZONE: float = GaisIconThemeLiveInput.STICK_DEADZONE
const LIVE_TRIGGER_DEADZONE: float = GaisIconThemeLiveInput.TRIGGER_DEADZONE
const JOY_BUTTON_NAMES: Dictionary = GaisIconThemeLiveInput.JOY_BUTTON_NAMES
const JOY_AXIS_NAMES: Dictionary = GaisIconThemeLiveInput.JOY_AXIS_NAMES
const MOUSE_BUTTON_NAMES: Dictionary = GaisIconThemeLiveInput.MOUSE_BUTTON_NAMES

@onready var _summary_label: Label = %SummaryLabel
@onready var _info_label: Label = %InfoLabel
@onready var _sections: VBoxContainer = %Sections
@onready var _theme_option: OptionButton = %ThemeOption
@onready var _new_controller_button: Button = %NewControllerButton
@onready var _new_keyboard_button: Button = %NewKeyboardButton
@onready var _new_vr_button: Button = %NewVRButton
@onready var _save_as_button: Button = %SaveAsButton
@onready var _folder_edit: LineEdit = %FolderEdit
@onready var _data_type_option: OptionButton = %DataTypeOption
@onready var _style_list: HBoxContainer = %StyleList
@onready var _add_style_button: Button = %AddStyleButton
@onready var _remove_style_button: Button = %RemoveStyleButton
@onready var _unknown_edit: LineEdit = %UnknownEdit
@onready var _browse_unknown_button: Button = %BrowseUnknownButton
@onready var _unknown_preview: TextureRect = %UnknownPreview
@onready var _save_button_top: Button = %SaveButtonTop
@onready var _save_button_bottom: Button = %SaveButtonBottom
@onready var _close_button_top: Button = %CloseButtonTop
@onready var _close_button_bottom: Button = %CloseButtonBottom
@onready var _browse_folder_button: Button = %BrowseFolderButton
@onready var _file_dialog: FileDialog = %FileDialog
@onready var _discard_dialog: ConfirmationDialog = %DiscardDialog
@onready var _analyze_button: Button = %AnalyzeButton
@onready var _apply_styles_button: Button = %ApplyStylesButton
@onready var _hide_analysis_button: Button = %HideAnalysisButton
@onready var _analysis_label: Label = %AnalysisLabel
@onready var _auto_map_button: Button = %AutoMapButton
@onready var _nintendo_check: CheckBox = %NintendoCheck
@onready var _duplicates_check: CheckBox = %DuplicatesCheck
@onready var _live_test_check: CheckBox = %LiveTestCheck
@onready var _icon_picker: GaisIconPickerDialog = %IconPicker

## Called with the chosen path when the file dialog is confirmed
var _dialog_callback: Callable
## Called when the "discard unsaved changes?" dialog is confirmed
var _discard_callback: Callable

## Path of the open theme ("" = new theme that was never saved)
var _theme_path: String = ""
## One entry per table row: {id, dict, key, sub, prefix_prop, input_text, input_label, row_frame, name_edit, cells}
var _rows: Array[Dictionary] = []
## Row id ("buttons:0:-1", "axes:1:0", ...) -> row
var _row_by_id: Dictionary = {}
## Row ids filled by Auto-map that were not edited yet
var _auto_filled: Dictionary = {}
## Full file name -> row ids, only while "Warn about duplicates" is on
var _duplicates: Dictionary = {}
var _dirty: bool = false
## Style list suggested by the last folder analysis
var _suggested_styles: Array[String] = []

var _style_highlight := StyleBoxFlat.new()


func _ready() -> void:
	_style_highlight.draw_center = false
	_style_highlight.set_border_width_all(2)
	_style_highlight.border_color = COLOR_HIGHLIGHT
	_style_highlight.set_corner_radius_all(4)

	_save_button_top.pressed.connect(_save)
	_save_button_bottom.pressed.connect(_save)
	# Changes only live in memory until "Save" -> quitting discards them
	_close_button_top.pressed.connect(_close_without_saving)
	_close_button_bottom.pressed.connect(_close_without_saving)
	_theme_option.item_selected.connect(_on_theme_selected)
	_new_controller_button.pressed.connect(func() -> void: _ask_discard(func() -> void: _new_theme(_empty_controller_theme())))
	_new_keyboard_button.pressed.connect(func() -> void: _ask_discard(func() -> void: _new_theme(GaisKeyboardIconTheme.new())))
	_new_vr_button.pressed.connect(func() -> void: _ask_discard(func() -> void: _new_theme(GaisVRIconTheme.new())))
	_save_as_button.pressed.connect(_save_as)
	_discard_dialog.confirmed.connect(func() -> void: _discard_callback.call())
	_discard_dialog.canceled.connect(_fill_theme_list)
	_browse_folder_button.pressed.connect(_browse_folder)
	_file_dialog.dir_selected.connect(func(path: String) -> void: _dialog_callback.call(path))
	_file_dialog.file_selected.connect(func(path: String) -> void: _dialog_callback.call(path))
	_add_style_button.pressed.connect(_on_add_style)
	_remove_style_button.pressed.connect(_on_remove_style)
	_folder_edit.text_submitted.connect(func(_t: String) -> void: _on_folder_changed())
	_folder_edit.focus_exited.connect(_on_folder_changed)
	_data_type_option.item_selected.connect(_on_data_type_selected)
	_unknown_edit.text_submitted.connect(func(_t: String) -> void: _on_unknown_changed())
	_unknown_edit.focus_exited.connect(_on_unknown_changed)
	_browse_unknown_button.pressed.connect(_browse_unknown)
	_analyze_button.pressed.connect(_analyze_folder)
	_apply_styles_button.pressed.connect(_apply_suggested_styles)
	_hide_analysis_button.pressed.connect(_hide_analysis)
	_auto_map_button.pressed.connect(_auto_map)
	_duplicates_check.toggled.connect(func(_on: bool) -> void: _refresh_duplicates())
	_live_test_check.toggled.connect(func(_on: bool) -> void: _clear_highlights())
	_icon_picker.browse_file_requested.connect(_picker_browse_file)
	_connect_xr_trackers()

	var start_path: String = icon_theme.resource_path if icon_theme != null else ""
	if start_path == "":
		var paths: PackedStringArray = _list_theme_files()
		if not paths.is_empty():
			start_path = paths[0]
	if start_path != "":
		_open_theme(start_path)
	elif icon_theme != null:
		# A theme without a file (e.g. built in the inspector) can still be edited and saved with "Save as"
		_new_theme(icon_theme)
	else:
		_fill_theme_list()
		_set_editing_enabled(false)
		_summary_label.text = "No icon theme found. Create one with 'New controller theme', 'New keyboard theme' or 'New VR theme'."
		_summary_label.add_theme_color_override("font_color", COLOR_ERROR)


# ==============================================================================
# --- THEME SELECTION ---
# ==============================================================================

func _list_theme_files() -> PackedStringArray:
	var result := PackedStringArray()
	if not DirAccess.dir_exists_absolute(themes_folder):
		return result
	var folder: String = themes_folder if themes_folder.ends_with("/") else themes_folder + "/"
	for file: String in DirAccess.get_files_at(folder):
		# Exported projects list "name.tres.remap" instead of "name.tres"
		file = file.trim_suffix(".remap")
		if file.ends_with(".tres") or file.ends_with(".res"):
			result.append(folder + file)
	result.sort()
	return result


func _fill_theme_list() -> void:
	_theme_option.clear()
	var paths: PackedStringArray = _list_theme_files()
	if _theme_path != "" and not paths.has(_theme_path):
		paths.append(_theme_path)
	for path: String in paths:
		_theme_option.add_item(path.get_file())
		_theme_option.set_item_metadata(_theme_option.item_count - 1, path)
		_theme_option.set_item_tooltip(_theme_option.item_count - 1, path)
		if path == _theme_path:
			_theme_option.select(_theme_option.item_count - 1)
	if icon_theme != null and _theme_path == "":
		_theme_option.add_item("(new theme, not saved)")
		_theme_option.set_item_metadata(_theme_option.item_count - 1, "")
		_theme_option.select(_theme_option.item_count - 1)


func _on_theme_selected(index: int) -> void:
	var path: String = _theme_option.get_item_metadata(index)
	if path == _theme_path:
		return
	_ask_discard(func() -> void: _open_theme(path))


## Runs the callback right away, or after "discard unsaved changes?" when something changed
func _ask_discard(callback: Callable) -> void:
	if not _dirty:
		callback.call()
		return
	_discard_callback = callback
	_discard_dialog.popup_centered()


func _open_theme(path: String) -> void:
	# CACHE_MODE_IGNORE: always read the file again, so unsaved edits from before are really gone
	var loaded: Resource = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
	if not loaded is GaisInputIconTheme:
		_info_label.text = "Not an icon theme: " + path
		_fill_theme_list()
		return
	icon_theme = loaded as GaisInputIconTheme
	icon_theme.take_over_path(path)
	_theme_path = path
	_load_theme_into_ui()


func _new_theme(theme: GaisInputIconTheme) -> void:
	icon_theme = theme
	_theme_path = icon_theme.resource_path
	_load_theme_into_ui()
	_dirty = _theme_path == ""
	_update_summary()
	_info_label.text = "New theme: set the folder, then use 'Auto-map empty entries' or fill the names. 'Save' asks for a file name."


## New controller theme with all names empty, so Auto-map can fill everything from the chosen folder.
## (A new keyboard theme keeps its default names, they already match most icon packs.)
func _empty_controller_theme() -> GaisControllerIconTheme:
	var theme := GaisControllerIconTheme.new()
	for key in theme.buttons.keys():
		theme.buttons[key] = ""
	for key in theme.axes.keys():
		theme.axes[key] = PackedStringArray(["", ""])
	for key in theme.triggers.keys():
		theme.triggers[key] = ""
	return theme


func _load_theme_into_ui() -> void:
	_dirty = false
	_auto_filled.clear()
	_set_editing_enabled(true)
	_folder_edit.text = icon_theme.folder_path
	_unknown_edit.text = icon_theme.unknown_icon
	_fill_data_type_option()
	_rebuild_style_list()
	_fill_theme_list()
	_hide_analysis()
	_rebuild()
	# The Nintendo layout only exists for joypads
	_nintendo_check.disabled = not icon_theme is GaisControllerIconTheme


func _set_editing_enabled(enabled: bool) -> void:
	_folder_edit.editable = enabled
	_unknown_edit.editable = enabled
	for button: BaseButton in [_data_type_option, _add_style_button, _remove_style_button, _browse_folder_button,
			_browse_unknown_button, _save_button_top, _save_button_bottom, _save_as_button, _analyze_button,
			_auto_map_button, _nintendo_check, _duplicates_check, _live_test_check]:
		button.disabled = not enabled


# ==============================================================================
# --- BUILD ---
# ==============================================================================

func _rebuild() -> void:
	for child in _sections.get_children():
		child.queue_free()
	_rows.clear()
	_row_by_id.clear()

	_info_label.text = "File: %s" % (_theme_path if _theme_path != "" else "(not saved yet)")

	if not DirAccess.dir_exists_absolute(icon_theme.folder_path):
		_add_text("Folder does not exist: " + icon_theme.folder_path, COLOR_ERROR)

	if icon_theme is GaisControllerIconTheme:
		var t := icon_theme as GaisControllerIconTheme
		var grid := _add_section("Buttons", "button_prefix")
		for key in _sorted(t.buttons.keys()):
			_add_row(grid, "%d  %s" % [key, JOY_BUTTON_NAMES.get(key, "?")], "buttons", key, -1, "button_prefix")

		grid = _add_section("Sticks (negative = left/up, positive = right/down)", "axis_prefix")
		for key in _sorted(t.axes.keys()):
			var axis_name: String = JOY_AXIS_NAMES.get(key, "?")
			_add_row(grid, "%d  %s −" % [key, axis_name], "axes", key, 0, "axis_prefix")
			_add_row(grid, "%d  %s +" % [key, axis_name], "axes", key, 1, "axis_prefix")

		grid = _add_section("Triggers", "trigger_prefix")
		for key in _sorted(t.triggers.keys()):
			_add_row(grid, "%d  %s" % [key, JOY_AXIS_NAMES.get(key, "?")], "triggers", key, -1, "trigger_prefix")

	elif icon_theme is GaisVRIconTheme:
		for side: String in ["left", "right"]:
			var hand_title: String = side.capitalize() + " hand"
			var grid := _add_section(hand_title + "  (OpenXR action names)", side + "_prefix", side + "_inputs")
			var inputs: Dictionary = icon_theme.get(side + "_inputs")
			for key in _sorted_vr(inputs.keys()):
				_add_row(grid, key, side + "_inputs", key, -1, side + "_prefix")

			grid = _add_section(hand_title + " axes  (X: − left, + right  ·  Y: − down, + up)", side + "_axis_prefix", side + "_axes")
			var axes: Dictionary = icon_theme.get(side + "_axes")
			for key in _sorted_vr(axes.keys()):
				_add_row(grid, "%s −" % key, side + "_axes", key, 0, side + "_axis_prefix")
				_add_row(grid, "%s +" % key, side + "_axes", key, 1, side + "_axis_prefix")

	elif icon_theme is GaisKeyboardIconTheme:
		var t := icon_theme as GaisKeyboardIconTheme
		var grid := _add_section("Keys", "key_prefix")
		for key in _sorted(t.keys.keys()):
			var key_label: String = OS.get_keycode_string(key)
			if key_label == "":
				key_label = "(%d)" % key
			_add_row(grid, key_label, "keys", key, -1, "key_prefix")

		grid = _add_section("Mouse buttons", "mouse_prefix")
		for key in _sorted(t.mouse_buttons.keys()):
			_add_row(grid, "%d  %s" % [key, MOUSE_BUTTON_NAMES.get(key, "?")], "mouse_buttons", key, -1, "mouse_prefix")
	else:
		_add_text("Unknown theme type.", COLOR_ERROR)

	_refresh_unknown_preview()
	_refresh_duplicates()


## dict_name: only for tables with free names (VR), adds a field to add a new input to the table
func _add_section(title: String, prefix_prop: String, dict_name: String = "") -> GridContainer:
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	_sections.add_child(header)

	var title_label := Label.new()
	title_label.text = title
	title_label.add_theme_font_size_override("font_size", 18)
	header.add_child(title_label)

	var prefix_label := Label.new()
	prefix_label.text = "Prefix:"
	prefix_label.add_theme_color_override("font_color", COLOR_EMPTY)
	header.add_child(prefix_label)

	var prefix_edit := LineEdit.new()
	prefix_edit.text = icon_theme.get(prefix_prop)
	prefix_edit.placeholder_text = "(none)"
	prefix_edit.custom_minimum_size.x = 200
	prefix_edit.text_submitted.connect(func(_t: String) -> void: _on_prefix_changed(prefix_prop, prefix_edit))
	prefix_edit.focus_exited.connect(func() -> void: _on_prefix_changed(prefix_prop, prefix_edit))
	header.add_child(prefix_edit)

	var group: Dictionary = _find_group(prefix_prop)
	var bake := Button.new()
	bake.text = "Bake"
	bake.tooltip_text = "Move the prefix into every name of this table and clear the prefix"
	bake.disabled = prefix_edit.text == ""
	bake.pressed.connect(func() -> void: _run_prefix_tool(func() -> String: return GaisIconThemeTools.bake_prefix(icon_theme, group)))
	header.add_child(bake)

	var extract := Button.new()
	extract.text = "Extract"
	extract.tooltip_text = "Cut the common start of all names in this table and add it to the prefix"
	extract.pressed.connect(func() -> void: _run_prefix_tool(func() -> String: return GaisIconThemeTools.extract_prefix(icon_theme, group)))
	header.add_child(extract)

	if dict_name != "":
		var add_edit := LineEdit.new()
		add_edit.placeholder_text = "new action name"
		add_edit.tooltip_text = "Name of an action in your OpenXR action map, e.g. bumper or dpad_up"
		add_edit.custom_minimum_size.x = 180
		header.add_child(add_edit)
		var add_button := Button.new()
		add_button.text = "+ Input"
		add_button.tooltip_text = "Add this action to the table (variants like _click / _touch / _value don't need their own entry)"
		add_button.pressed.connect(func() -> void: _add_vr_input(dict_name, add_edit.text))
		add_edit.text_submitted.connect(func(t: String) -> void: _add_vr_input(dict_name, t))
		header.add_child(add_button)

	var grid := GridContainer.new()
	grid.columns = 2 + icon_theme.styles.size()
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 4)
	_sections.add_child(grid)

	grid.add_child(_cell_label("Input", COLOR_EMPTY, input_column_width))
	grid.add_child(_cell_label("Name", COLOR_EMPTY, name_column_width))
	for style: String in icon_theme.styles:
		var header_label := _cell_label(style if style != "" else "(default)", COLOR_EMPTY, style_column_width)
		header_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		grid.add_child(header_label)
	return grid


## One row: input | editable name | one image per style
func _add_row(grid: GridContainer, input_text: String, dict_name: String, key: Variant, sub: int, prefix_prop: String) -> void:
	var row := {
		"id": _row_id(dict_name, key, sub),
		"dict": dict_name, "key": key, "sub": sub, "prefix_prop": prefix_prop,
		"input_text": input_text,
		"cells": [] as Array[TextureRect],
	}

	if only_problems and not _row_has_problem(row):
		return

	# The input cell is a plain Control (not a container), so it can hold the live test frame,
	# which is sized to span the whole row when shown
	var input_cell := Control.new()
	input_cell.custom_minimum_size = Vector2(input_column_width, icon_size.y)
	var input_label := _cell_label(input_text, COLOR_OK, input_column_width)
	input_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	input_cell.add_child(input_label)
	var row_frame := Panel.new()
	row_frame.add_theme_stylebox_override("panel", _style_highlight)
	row_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Drawn above the other cells of the row
	row_frame.z_index = 1
	row_frame.hide()
	input_cell.add_child(row_frame)
	row["input_label"] = input_label
	row["row_frame"] = row_frame

	var name_edit := LineEdit.new()
	name_edit.text = _get_name(row)
	name_edit.placeholder_text = "(not mapped)"
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_edit.text_changed.connect(func(new_text: String) -> void: _on_name_changed(row, new_text))
	row["name_edit"] = name_edit

	var browse := Button.new()
	browse.text = "…"
	browse.tooltip_text = "Pick an icon file"
	browse.pressed.connect(func() -> void: _browse_icon(row))

	var name_box := HBoxContainer.new()
	name_box.custom_minimum_size = Vector2(name_column_width, 0)
	name_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_box.add_child(name_edit)
	name_box.add_child(browse)

	grid.add_child(input_cell)
	grid.add_child(name_box)

	for i in range(icon_theme.styles.size()):
		var rect := TextureRect.new()
		rect.custom_minimum_size = Vector2(style_column_width, icon_size.y)
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var placeholder := Label.new()
		placeholder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		placeholder.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		placeholder.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		placeholder.add_theme_color_override("font_color", COLOR_EMPTY)
		placeholder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect.add_child(placeholder)
		grid.add_child(rect)
		(row["cells"] as Array[TextureRect]).append(rect)

	_rows.append(row)
	_row_by_id[row["id"]] = row
	_refresh_row(row)


# ==============================================================================
# --- ROW DATA ---
# ==============================================================================

## Keys are ints (joypad, keyboard, mouse) or action names (VR)
func _row_id(dict_name: String, key: Variant, sub: int) -> String:
	return GaisIconThemeLiveInput.row_id(dict_name, key, sub)


func _get_name(row: Dictionary) -> String:
	var dict: Dictionary = icon_theme.get(row["dict"])
	var value = dict.get(row["key"], "")
	if row["sub"] >= 0:
		var arr: PackedStringArray = value
		return arr[row["sub"]] if arr.size() > row["sub"] else ""
	return value


func _set_name(row: Dictionary, new_name: String) -> void:
	var dict: Dictionary = icon_theme.get(row["dict"])
	if row["sub"] >= 0:
		var arr: PackedStringArray = dict.get(row["key"], PackedStringArray(["", ""]))
		while arr.size() <= row["sub"]:
			arr.append("")
		arr[row["sub"]] = new_name
		dict[row["key"]] = arr
	else:
		dict[row["key"]] = new_name


func _full_name(row: Dictionary) -> String:
	var icon_name: String = _get_name(row)
	return String(icon_theme.get(row["prefix_prop"])) + icon_name if icon_name != "" else ""


func _row_has_problem(row: Dictionary) -> bool:
	var icon_name: String = _get_name(row)
	if icon_name == "":
		return false
	var prefix: String = icon_theme.get(row["prefix_prop"])
	for i in range(icon_theme.styles.size()):
		if ResourceLoader.exists(icon_theme.get_full_path(icon_name, i, prefix)):
			return false
	return true


## Images + colors of one row
func _refresh_row(row: Dictionary) -> void:
	var icon_name: String = _get_name(row)
	var prefix: String = icon_theme.get(row["prefix_prop"])
	var cells: Array[TextureRect] = row["cells"]

	for i in range(cells.size()):
		var rect: TextureRect = cells[i]
		var placeholder: Label = rect.get_child(0)
		if icon_name == "":
			rect.texture = null
			rect.tooltip_text = "Not mapped"
			placeholder.text = "—"
			continue
		var path: String = icon_theme.get_full_path(icon_name, i, prefix)
		if ResourceLoader.exists(path):
			rect.texture = load(path) as Texture2D
			rect.tooltip_text = path
			placeholder.text = ""
		else:
			rect.texture = null
			rect.tooltip_text = "No file: " + path
			placeholder.text = "—"
	_apply_row_color(row)


## Colors only (cheap): error > duplicate > auto-mapped > empty > ok
func _apply_row_color(row: Dictionary) -> void:
	var color: Color = COLOR_OK
	var tooltip: String = ""
	var full_name: String = _full_name(row)
	if _row_has_problem(row):
		color = COLOR_ERROR
		tooltip = "No file found for this name in any style."
	elif _duplicates.has(full_name):
		color = COLOR_DUPLICATE
		var others := PackedStringArray()
		for id: String in _duplicates[full_name]:
			if id != row["id"] and _row_by_id.has(id):
				others.append(_row_by_id[id]["input_text"])
		tooltip = "Same file as: " + ", ".join(others)
	elif _auto_filled.has(row["id"]):
		color = COLOR_AUTO
		tooltip = "Filled by Auto-map, please check. Editing the name clears the mark."
	elif full_name == "":
		color = COLOR_EMPTY
	(row["input_label"] as Label).add_theme_color_override("font_color", color)
	(row["input_label"] as Label).tooltip_text = row["input_text"] + ("\n" + tooltip if tooltip != "" else "")
	var name_edit: LineEdit = row["name_edit"]
	name_edit.add_theme_color_override("font_color", color)
	name_edit.tooltip_text = tooltip


func _refresh_duplicates() -> void:
	_duplicates = GaisIconThemeTools.find_duplicates(icon_theme) if _duplicates_check.button_pressed else {}
	for row in _rows:
		_apply_row_color(row)
	_update_summary()


func _update_summary() -> void:
	if icon_theme == null:
		return
	var problems: int = 0
	var duplicates: int = 0
	for row in _rows:
		if _row_has_problem(row):
			problems += 1
		elif _duplicates.has(_full_name(row)):
			duplicates += 1
	if not DirAccess.dir_exists_absolute(icon_theme.folder_path):
		problems += 1

	var file_name: String = _theme_path.get_file() if _theme_path != "" else "(new theme)"
	var text: String = "%s%s  –  %d entries, %d problems" % [file_name, " *" if _dirty else "", _rows.size(), problems]
	if _duplicates_check.button_pressed:
		text += ", %d duplicates" % duplicates
	if not _auto_filled.is_empty():
		text += ", %d auto-mapped to check" % _auto_filled.size()
	_summary_label.text = text
	_summary_label.add_theme_color_override("font_color", COLOR_ERROR if problems > 0 else (COLOR_DUPLICATE if duplicates > 0 else COLOR_GOOD))
	var save_text: String = "Save *" if _dirty else "Save"
	_save_button_top.text = save_text
	_save_button_bottom.text = save_text


func _mark_dirty() -> void:
	_dirty = true
	_update_summary()


# ==============================================================================
# --- EDIT CALLBACKS ---
# ==============================================================================

func _on_name_changed(row: Dictionary, new_text: String) -> void:
	_set_name(row, new_text.strip_edges())
	_auto_filled.erase(row["id"])
	_refresh_row(row)
	_dirty = true
	# Another row may have become (or stopped being) a duplicate of this one
	_refresh_duplicates()


func _on_folder_changed() -> void:
	var new_path: String = _folder_edit.text.strip_edges()
	if new_path == icon_theme.folder_path:
		return
	icon_theme.folder_path = new_path
	_dirty = true
	_rebuild()


func _fill_data_type_option() -> void:
	_data_type_option.clear()
	var types: PackedStringArray = SUPPORTED_DATA_TYPES.duplicate()
	# Keep a custom type from the resource selectable instead of silently changing it
	if icon_theme.data_type != "" and not types.has(icon_theme.data_type):
		types.append(icon_theme.data_type)
	for t: String in types:
		_data_type_option.add_item(t)
	_data_type_option.select(types.find(icon_theme.data_type))


func _on_data_type_selected(index: int) -> void:
	var new_type: String = _data_type_option.get_item_text(index)
	if new_type == icon_theme.data_type:
		return
	icon_theme.data_type = new_type
	_dirty = true
	_rebuild()


func _on_prefix_changed(prefix_prop: String, edit: LineEdit) -> void:
	var new_prefix: String = edit.text.strip_edges()
	if new_prefix == icon_theme.get(prefix_prop):
		return
	icon_theme.set(prefix_prop, new_prefix)
	_dirty = true
	# Defer, so the LineEdit is not freed while its own signal is running
	_rebuild.call_deferred()


# --- FALLBACK ICON (unknown_icon: full file name without style and extension, no prefix) ---

func _on_unknown_changed() -> void:
	var new_name: String = _unknown_edit.text.strip_edges()
	if new_name == icon_theme.unknown_icon:
		return
	icon_theme.unknown_icon = new_name
	_mark_dirty()
	_refresh_unknown_preview()


func _refresh_unknown_preview() -> void:
	var path: String = icon_theme.get_unknown_path(0)
	if path != "" and ResourceLoader.exists(path):
		_unknown_preview.texture = load(path) as Texture2D
		_unknown_preview.tooltip_text = path
		_unknown_edit.remove_theme_color_override("font_color")
	else:
		_unknown_preview.texture = null
		_unknown_preview.tooltip_text = "No fallback icon: inputs without an icon show their name as text." if path == "" else "No file: " + path
		if path != "":
			_unknown_edit.add_theme_color_override("font_color", COLOR_ERROR)
		else:
			_unknown_edit.remove_theme_color_override("font_color")


func _browse_unknown() -> void:
	_open_icon_picker("Select fallback icon", "", func(path: String) -> void:
		_unknown_edit.text = _icon_name_from_file(path, "")
		_on_unknown_changed()
	)


# --- STYLE LIST (like an array in the inspector: one line per style, empty line = default) ---

func _rebuild_style_list() -> void:
	for child in _style_list.get_children():
		child.queue_free()
	for i in range(icon_theme.styles.size()):
		var edit := LineEdit.new()
		edit.text = icon_theme.styles[i]
		edit.placeholder_text = "(default)"
		edit.custom_minimum_size.x = 140
		edit.tooltip_text = "Style %d: suffix added to the file name. Empty = default." % i
		var index: int = i
		edit.text_submitted.connect(func(_t: String) -> void: _on_style_renamed(index, edit))
		edit.focus_exited.connect(func() -> void: _on_style_renamed(index, edit))
		_style_list.add_child(edit)
	_remove_style_button.disabled = icon_theme.styles.is_empty()


func _on_style_renamed(style_index: int, edit: LineEdit) -> void:
	var new_style: String = edit.text.strip_edges()
	if style_index >= icon_theme.styles.size() or new_style == icon_theme.styles[style_index]:
		return
	icon_theme.styles[style_index] = new_style
	_dirty = true
	_rebuild()


func _on_add_style() -> void:
	icon_theme.styles.append("")
	_dirty = true
	_rebuild_style_list()
	_rebuild()
	# Focus the new line so the suffix can be typed right away
	(func() -> void:
		if _style_list.get_child_count() > 0:
			(_style_list.get_child(_style_list.get_child_count() - 1) as LineEdit).grab_focus()
	).call_deferred()


func _on_remove_style() -> void:
	if icon_theme.styles.is_empty():
		return
	icon_theme.styles.remove_at(icon_theme.styles.size() - 1)
	_dirty = true
	_rebuild_style_list()
	_rebuild()


# ==============================================================================
# --- SAVE ---
# ==============================================================================

func _save() -> void:
	if _theme_path == "":
		_save_as()
		return
	# Regenerates all style maps from the files in the folder, then writes the .tres
	var missing: PackedStringArray = GaisIconThemeTools.generate_style_maps(icon_theme)
	var error: Error = ResourceSaver.save(icon_theme, _theme_path)
	if error != OK:
		_info_label.text = "Saving failed: %s" % error_string(error)
		return
	_dirty = false
	_info_label.text = "File: %s  –  saved %s" % [_theme_path, Time.get_time_string_from_system()]
	if not missing.is_empty():
		_info_label.text += "  –  %d names have no file: %s" % [missing.size(), ", ".join(missing)]
	_update_summary()


## Saves the theme under a new file name and continues editing that file (the old file stays as it was)
func _save_as() -> void:
	_file_dialog.current_file = _theme_path.get_file() if _theme_path != "" else "new_icon_theme.tres"
	_open_dialog(FileDialog.FILE_MODE_SAVE_FILE, "Save theme as", themes_folder, PackedStringArray(["*.tres ; Icon theme"]), func(path: String) -> void:
		if not path.ends_with(".tres"):
			path += ".tres"
		if _theme_path != "" and path != _theme_path:
			# Work on a copy, so the theme that was open keeps its own file and cache entry
			icon_theme = icon_theme.duplicate(true)
		icon_theme.take_over_path(path)
		_theme_path = path
		_save()
		_fill_theme_list()
	)


# ==============================================================================
# --- TOOLS ---
# ==============================================================================

## VR: adds an action name to a hand table (empty name / empty pair, so it can be filled or auto-mapped)
func _add_vr_input(dict_name: String, input_name: String) -> void:
	input_name = input_name.strip_edges().to_lower().replace(" ", "_")
	var dict: Dictionary = icon_theme.get(dict_name)
	if input_name == "" or dict.has(input_name):
		_info_label.text = "Enter a new action name." if input_name == "" else "'%s' is already in the table." % input_name
		return
	dict[input_name] = PackedStringArray(["", ""]) if dict_name.ends_with("_axes") else ""
	_dirty = true
	# Deferred, the pressed button is part of the tables that get rebuilt
	_rebuild.call_deferred()
	(func() -> void: _info_label.text = "Added '%s'. Fill the name, use the … button or Auto-map." % input_name).call_deferred()


func _find_group(prefix_prop: String) -> Dictionary:
	for group: Dictionary in GaisIconThemeTools.get_groups(icon_theme):
		if group["prefix"] == prefix_prop:
			return group
	return {}


## Runs bake/extract (an GaisIconThemeTools call that returns a message) and shows the result
func _run_prefix_tool(prefix_tool: Callable) -> void:
	var message: String = prefix_tool.call()
	_dirty = true
	# Deferred, the pressed button is part of the tables that get rebuilt
	_rebuild.call_deferred()
	(func() -> void: _info_label.text = message).call_deferred()


func _auto_map() -> void:
	var filled: Array[Dictionary] = GaisIconThemeTools.auto_map(icon_theme, _nintendo_check.button_pressed)
	for entry: Dictionary in filled:
		_auto_filled[_row_id(entry["dict"], entry["key"], entry["sub"])] = true
	if filled.is_empty():
		_info_label.text = "Auto-map: no empty entry has a matching file in the folder."
		return
	_dirty = true
	_rebuild()
	_info_label.text = "Auto-map filled %d empty entries (yellow). Check them, ideally with the live input test, then save." % filled.size()


func _analyze_folder() -> void:
	var result: Dictionary = GaisIconThemeTools.analyze(icon_theme)
	_suggested_styles = GaisIconThemeTools.suggest_styles(result)

	var lines := PackedStringArray()
	lines.append("Folder: %s  –  %d %s files" % [icon_theme.folder_path, result["files"], icon_theme.data_type])

	var prefix_parts := PackedStringArray()
	var prefixes: Dictionary = result["prefixes"]
	for p: String in prefixes.keys().slice(0, 8):
		prefix_parts.append("%s (%d)" % [p, prefixes[p]])
	lines.append("Prefixes: " + (", ".join(prefix_parts) if not prefix_parts.is_empty() else "none"))

	var style_parts := PackedStringArray()
	for candidate: Dictionary in (result["styles"] as Array).slice(0, 10):
		var mark: String = "  ✓" if candidate["share"] >= GaisIconThemeTools.STYLE_MIN_SHARE else ""
		style_parts.append("%s (%d, %d%%)%s" % [candidate["suffix"], candidate["count"], roundi(candidate["share"] * 100.0), mark])
	lines.append("Style candidates (✓ = at least %d%% of the files): %s" % [
		roundi(GaisIconThemeTools.STYLE_MIN_SHARE * 100.0), ", ".join(style_parts) if not style_parts.is_empty() else "none"])
	lines.append("Suggested styles: " + ", ".join(PackedStringArray(_suggested_styles.map(func(s: String) -> String: return s if s != "" else "(default)"))))

	var unused: PackedStringArray = result["unused"]
	if unused.is_empty():
		lines.append("Unused files: none, every file is used by an entry.")
	else:
		var shown: PackedStringArray = unused.slice(0, 60)
		lines.append("Unused files (%d, not mapped to any input): %s%s" % [unused.size(), ", ".join(shown), ", …" if unused.size() > shown.size() else ""])

	_analysis_label.text = "\n".join(lines)
	_analysis_label.show()
	_hide_analysis_button.show()
	_apply_styles_button.disabled = _suggested_styles == icon_theme.styles


func _apply_suggested_styles() -> void:
	if _suggested_styles.is_empty():
		return
	icon_theme.styles = _suggested_styles.duplicate()
	_dirty = true
	_apply_styles_button.disabled = true
	_rebuild_style_list()
	_rebuild()


func _hide_analysis() -> void:
	_analysis_label.hide()
	_hide_analysis_button.hide()
	_apply_styles_button.disabled = true


# ==============================================================================
# --- LIVE INPUT TEST ---
# ==============================================================================

## Frames the row of every input that is held right now. Shows the raw input Godot reports,
## so a wrong mapping (e.g. A/B swapped) is visible immediately.
func _input(event: InputEvent) -> void:
	if not _live_test_check.button_pressed or icon_theme == null:
		return
	_show_hits(GaisIconThemeLiveInput.hits_for_event(event))
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		# Stops the controller from also moving the focus / pressing buttons in the editor
		get_viewport().set_input_as_handled()


func _show_hits(hits: Array[Dictionary]) -> void:
	for hit: Dictionary in hits:
		_live_highlight(hit["id"], hit["active"], hit["text"], hit["device"])


## VR: XR controllers send no InputEvents. When an XR interface is running (OpenXR started),
## the trackers "left_hand" / "right_hand" report the action names, which are matched to the rows here.
func _connect_xr_trackers() -> void:
	XRServer.tracker_added.connect(func(tracker_name: StringName, _type: int) -> void: _connect_xr_tracker(tracker_name))
	for tracker_name: StringName in [&"left_hand", &"right_hand"]:
		_connect_xr_tracker(tracker_name)


func _connect_xr_tracker(tracker_name: StringName) -> void:
	var tracker := XRServer.get_tracker(tracker_name) as XRControllerTracker
	if tracker == null or tracker.has_meta(&"icon_theme_preview_connected"):
		return
	tracker.set_meta(&"icon_theme_preview_connected", true)
	var side: String = "right" if GaisVRIconTheme.hand_from_tracker(tracker_name) == GaisVRIconTheme.Hand.RIGHT else "left"
	tracker.button_pressed.connect(_on_xr_button.bind(side, true))
	tracker.button_released.connect(_on_xr_button.bind(side, false))
	tracker.input_float_changed.connect(func(action: String, value: float) -> void: _on_xr_button(action, side, value > LIVE_TRIGGER_DEADZONE))
	tracker.input_vector2_changed.connect(func(action: String, value: Vector2) -> void: _on_xr_vector(action, side, value))


func _on_xr_button(action: String, side: String, pressed: bool) -> void:
	if not _live_test_check.button_pressed or not icon_theme is GaisVRIconTheme:
		return
	_show_hits(GaisIconThemeLiveInput.hits_for_xr_button(icon_theme, action, side, pressed))


func _on_xr_vector(action: String, side: String, value: Vector2) -> void:
	if not _live_test_check.button_pressed or not icon_theme is GaisVRIconTheme:
		return
	_show_hits(GaisIconThemeLiveInput.hits_for_xr_vector(action, side, value))


func _live_highlight(id: String, active: bool, description: String, device: int) -> void:
	var row: Dictionary = _row_by_id.get(id, {})
	if active:
		var device_text: String = "  –  %s" % Input.get_joy_name(device) if device >= 0 else ""
		if row.is_empty():
			_info_label.text = "Live: %s%s  –  not in this theme" % [description, device_text]
		else:
			_info_label.text = "Live: %s%s  –  %s" % [description, device_text, _full_name(row) if _full_name(row) != "" else "(not mapped)"]
	if row.is_empty():
		return
	var frame: Panel = row["row_frame"]
	if active:
		# From the input cell to the right edge of the last image cell, with a small margin
		var cell: Control = frame.get_parent()
		var cells: Array[TextureRect] = row["cells"]
		var right: float = cells[-1].get_global_rect().end.x if not cells.is_empty() else cell.get_global_rect().end.x + name_column_width
		frame.position = Vector2(-6, -3)
		frame.size = Vector2(right - cell.global_position.x + 12, cell.size.y + 6)
	frame.visible = active


func _clear_highlights() -> void:
	for row in _rows:
		(row["row_frame"] as Panel).hide()


# ==============================================================================
# --- FILE DIALOG ---
# ==============================================================================

func _open_dialog(mode: FileDialog.FileMode, title: String, start_dir: String, filters: PackedStringArray, callback: Callable) -> void:
	_file_dialog.file_mode = mode
	_file_dialog.title = title
	_file_dialog.filters = filters
	if start_dir != "" and DirAccess.dir_exists_absolute(start_dir):
		_file_dialog.current_dir = start_dir
	_dialog_callback = callback
	_file_dialog.popup_centered_ratio(0.7)


func _image_filters() -> PackedStringArray:
	# Show every supported image type, the name is the same for all of them
	var patterns: PackedStringArray = []
	for t: String in SUPPORTED_DATA_TYPES:
		patterns.append("*" + t)
	return PackedStringArray([", ".join(patterns) + " ; Images"])


func _browse_folder() -> void:
	_open_dialog(FileDialog.FILE_MODE_OPEN_DIR, "Select icon folder", icon_theme.folder_path, PackedStringArray(), func(path: String) -> void:
		if not path.ends_with("/"):
			path += "/"
		_folder_edit.text = path
		_on_folder_changed()
	)


func _browse_icon(row: Dictionary) -> void:
	_open_icon_picker("Select icon for %s" % row["input_text"], icon_theme.get(row["prefix_prop"]), func(path: String) -> void:
		var picked: String = _icon_name_from_file(path, icon_theme.get(row["prefix_prop"]))
		(row["name_edit"] as LineEdit).text = picked
		_on_name_changed(row, picked)
		if path.get_base_dir().trim_suffix("/") != icon_theme.folder_path.trim_suffix("/"):
			_info_label.text = "Note: the picked file is not in the theme folder (%s)." % path.get_base_dir()
	)


# ==============================================================================
# --- ICON PICKER (GaisIconPickerDialog: thumbnails, Godot's FileDialog shows no previews at runtime) ---
# ==============================================================================

func _open_icon_picker(title: String, prefix: String, callback: Callable) -> void:
	_icon_picker.open(icon_theme, title, prefix, callback)


## Fallback for files outside the theme folder: the normal file dialog
func _picker_browse_file(callback: Callable) -> void:
	_open_dialog(FileDialog.FILE_MODE_OPEN_FILE, "Select icon file", icon_theme.folder_path, _image_filters(), callback)


## Turns a picked file into the name the theme stores:
## removes the file extension (any supported type), the longest matching style suffix and the prefix.
## Example: xbox_button_a_outline.svg -> "button_a" (prefix "xbox_", style "_outline")
func _icon_name_from_file(path: String, prefix: String) -> String:
	var file_name: String = path.get_file()
	var extension: String = "." + file_name.get_extension().to_lower()
	if SUPPORTED_DATA_TYPES.has(extension) or extension == icon_theme.data_type:
		file_name = file_name.get_basename()

	var best_style: String = ""
	for style: String in icon_theme.styles:
		if style != "" and file_name.ends_with(style) and style.length() > best_style.length():
			best_style = style
	file_name = file_name.trim_suffix(best_style)

	if prefix != "" and file_name.begins_with(prefix):
		file_name = file_name.trim_prefix(prefix)
	return file_name


func _close_without_saving() -> void:
	get_tree().quit()


# ==============================================================================
# --- HELPERS ---
# ==============================================================================

func _add_text(text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	_sections.add_child(label)
	return label


func _cell_label(text: String, color: Color, width: float) -> Label:
	var label := Label.new()
	label.text = text
	label.custom_minimum_size = Vector2(width, icon_size.y)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.tooltip_text = text
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	label.add_theme_color_override("font_color", color)
	return label


func _sorted(keys: Array) -> Array:
	var result: Array = keys.duplicate()
	result.sort()
	return result


## VR action names: known names in GaisVRIconTheme.INPUT_ORDER first, then the rest alphabetically
func _sorted_vr(keys: Array) -> Array:
	var result: Array = keys.duplicate()
	result.sort_custom(func(a: String, b: String) -> bool:
		var ia: int = GaisVRIconTheme.INPUT_ORDER.find(a)
		var ib: int = GaisVRIconTheme.INPUT_ORDER.find(b)
		if ia == -1: ia = 1000
		if ib == -1: ib = 1000
		return ia < ib if ia != ib else a < b
	)
	return result
