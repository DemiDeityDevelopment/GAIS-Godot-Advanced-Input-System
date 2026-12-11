extends AcceptDialog
class_name GaisIconPickerDialog

## Icon picker of the icon theme editor: every icon of the theme folder as a thumbnail
## (one per name, styles are grouped), with search. Godot's runtime FileDialog shows no
## image previews, so the editor uses this instead.

## "Other file…" was pressed: pick a file outside the theme folder (the callback gets the path)
signal browse_file_requested(callback: Callable)

@onready var _search: LineEdit = $PickerContent/PickerTopRow/IconSearch
@onready var _browse_button: Button = $PickerContent/PickerTopRow/IconPickerBrowseButton
@onready var _info: Label = $PickerContent/IconPickerInfo
@onready var _grid: HFlowContainer = $PickerContent/PickerScroll/IconGrid

## Called with the picked file path
var _callback: Callable
## Folder|data type|styles the grid was built for (rebuilt only when this changes)
var _built_for: String = ""
var _theme: GaisInputIconTheme


func _ready() -> void:
	_search.text_changed.connect(_filter)
	_browse_button.pressed.connect(func() -> void:
		hide()
		browse_file_requested.emit(_callback))


## Shows the icons of theme. prefix: files starting with it are listed first.
## callback gets the picked file path.
func open(theme: GaisInputIconTheme, picker_title: String, prefix: String, callback: Callable) -> void:
	_theme = theme
	_callback = callback
	title = picker_title
	var key: String = "%s|%s|%s" % [theme.folder_path, theme.data_type, ",".join(theme.styles)]
	if key != _built_for:
		_build()
		_built_for = key
	# Files of this table first, so the usual choice is at the top
	var items: Array[Node] = _grid.get_children()
	items.sort_custom(func(a: Node, b: Node) -> bool:
		var a_first: bool = prefix != "" and String(a.get_meta("base")).begins_with(prefix)
		var b_first: bool = prefix != "" and String(b.get_meta("base")).begins_with(prefix)
		if a_first != b_first:
			return a_first
		return String(a.get_meta("base")) < String(b.get_meta("base"))
	)
	for i in range(items.size()):
		_grid.move_child(items[i], i)
	_search.text = ""
	_filter("")
	popup_centered_ratio(0.75)
	_search.grab_focus.call_deferred()


func _build() -> void:
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	var folder: String = _theme.folder_path.trim_suffix("/") + "/"
	for base: String in GaisIconThemeTools.list_base_names(_theme):
		# Thumbnail from the first style that exists for this name
		var path: String = folder + base + _theme.data_type
		for style: String in _theme.styles:
			if ResourceLoader.exists(folder + base + style + _theme.data_type):
				path = folder + base + style + _theme.data_type
				break
		var item := Button.new()
		item.custom_minimum_size = Vector2(120, 110)
		item.icon = load(path) as Texture2D if ResourceLoader.exists(path) else null
		item.expand_icon = true
		item.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		item.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		item.text = base
		item.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		item.clip_text = true
		item.tooltip_text = base
		item.set_meta("base", base)
		item.pressed.connect(func() -> void:
			hide()
			_callback.call(path))
		_grid.add_child(item)


func _filter(search: String) -> void:
	var words: PackedStringArray = search.to_lower().split(" ", false)
	var shown: int = 0
	for item: Node in _grid.get_children():
		var base: String = item.get_meta("base")
		var visible_now: bool = true
		for word: String in words:
			if not base.contains(word):
				visible_now = false
				break
		(item as Control).visible = visible_now
		if visible_now:
			shown += 1
	_info.text = "%d of %d icons  –  %s" % [shown, _grid.get_child_count(), _theme.folder_path if _theme else ""]
