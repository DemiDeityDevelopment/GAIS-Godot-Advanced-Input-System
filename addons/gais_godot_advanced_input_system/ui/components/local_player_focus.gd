class_name GaisLocalPlayerFocus
extends Node

## Own menu focus for one local player (split screen / couch co-op).
##
## Godot has only ONE focus per viewport, and ui_up/ui_down/... of every device move it.
## With several players, GaisLocalPlayerFocus keeps the real focus on an invisible dummy
## button and moves a virtual focus instead:
## - only with the player's own device and own bindings (GaisLocalPlayers),
## - along the focus neighbors of the controls (focus_neighbor_top/bottom/left/right),
##   so build the menu as a closed system (see link_column()),
## - shown as a frame in the player's color (GaisLocalPlayer.color).
## ui_accept presses the focused button, ui_cancel emits cancel_pressed, ui_plus/ui_minus/
## ui_delete/ui_reset/ui_select are passed to the control (rebinding rows). ui_accept on an
## OptionButton (combo steps) opens an own list for this player (the real popup would take
## input from every device): up/down (left/right) move, ui_accept picks, ui_cancel closes.
## Code that calls grab_focus() on a control of the menu moves the virtual focus there.
## Mouse: the keyboard + mouse player clicks their menu as usual (the virtual focus follows
## the mouse and the click, follow_mouse); clicks into the menus of controller players are blocked. A click on an
## OptionButton opens the same own list (click an item to pick it, click outside to close),
## because the real popup would also take ui_up/ui_down/ui_accept from other players.

enum Mode {
	## Virtual focus only while GaisLocalPlayers has 2 or more players (else normal focus)
	MULTIPLE_PLAYERS,
	## Always virtual focus
	ALWAYS,
}

const NAVIGATION: Dictionary[StringName, int] = {
	&"ui_up": SIDE_TOP, &"ui_down": SIDE_BOTTOM, &"ui_left": SIDE_LEFT, &"ui_right": SIDE_RIGHT,
}
## Passed to the focused control's _gui_input (rebinding rows use them)
const FORWARDED_ACTIONS: Array[StringName] = [&"ui_plus", &"ui_minus", &"ui_delete", &"ui_reset", &"ui_select"]
const HIGHLIGHT_NAME: String = "GaisPlayerFocus%d"
const DUMMY_META: StringName = &"_gais_focus_dummy"
## z_index of the highlight frames and the option list, so they are drawn above neighboring controls
const FRAME_Z_INDEX: int = 10
const LIST_NAME: String = "GaisPlayerOptionList%d"
## Group of all GaisLocalPlayerFocus nodes (one focus per window, see _focus_is_elsewhere())
const GROUP: StringName = &"gais_local_player_focus"
## The option list is at most this share of the viewport height (scrolls if longer)
const LIST_MAX_HEIGHT_SHARE: float = 0.5

## The player's ui_cancel (e.g. close the menu / back)
signal cancel_pressed
## The virtual focus moved
signal focus_moved(control: Control)

## GaisLocalPlayers player (0 = player 1)
@export var player: int = 0
## The menu. Only controls inside it can get this player's focus.
@export var menu_root: Control
## First focused control (default: the first focusable control in menu_root)
@export var start_control: Control
@export var mode: Mode = Mode.MULTIPLE_PLAYERS
## Highlight frame width in pixels
@export var frame_width: int = 3
## Highlight color; transparent = the player's color (GaisLocalPlayer.color)
@export var color: Color = Color.TRANSPARENT
## Holding a direction repeats the move after this delay ...
@export var repeat_delay: float = 0.4
## ... every this many seconds
@export var repeat_interval: float = 0.12
## Keyboard + mouse player: the focus frame follows the mouse over the menu (like hover)
@export var follow_mouse: bool = true

var _current: Control
var _active: bool = false
## true while this player's option list is open
var _editing_option: bool = false
## Open option list (PanelContainer) and the highlighted item in it
var _list: Control
var _list_rows: Array[Control] = []
var _list_items: Array[int] = []
var _list_index: int = 0
## Option button rect and visible area the list was placed for (see _follow_option())
var _list_option_rect: Rect2
var _list_area: Rect2
var _was_busy: bool = false
var _held_action: StringName = &""
var _held_time: float = 0.0
var _repeat_time: float = 0.0
## Input is read once per frame (also if _process is called by hand)
var _last_frame: int = -1
## Frame in which the virtual focus was switched on. Input of that frame is ignored,
## e.g. the Escape that opened the menu must not also close it again (ui_cancel).
var _activated_frame: int = -1
## Mouse buttons held down (pushed into this viewport). While one is held the real focus
## stays on the clicked control, else the button would lose its press.
var _mouse_buttons_down: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(GROUP)
	get_viewport().gui_focus_changed.connect(_on_gui_focus_changed)
	_update_active.call_deferred()


func _input(event: InputEvent) -> void:
	if not _active:
		return
	if event is InputEventMouseMotion:
		if _is_mouse_player():
			if _editing_option:
				_hover_list(event.position)
			elif follow_mouse and not _is_busy():
				var hovered: Control = _focusable_at(event.position)
				if hovered != null and hovered != _current:
					_set_current(hovered)
		return
	if not event is InputEventMouseButton:
		return
	var button: InputEventMouseButton = event
	if _is_mouse_player() and _handle_list_click(button):
		get_viewport().set_input_as_handled()
		return
	if button.button_index > MOUSE_BUTTON_MIDDLE:
		return  # wheel / side buttons: scrolling stays allowed
	if not _is_mouse_player() and is_instance_valid(menu_root) and menu_root.get_global_rect().has_point(button.position):
		# The mouse belongs to the keyboard player: no clicks into another player's menu
		get_viewport().set_input_as_handled()
		return
	var bit: int = 1 << button.button_index
	_mouse_buttons_down = (_mouse_buttons_down | bit) if button.pressed else (_mouse_buttons_down & ~bit)


## Mouse on the own option list: a click on an OptionButton opens it, a click on an item
## picks it, a click outside closes it, the wheel moves the highlight.
## Returns true if the event was used.
func _handle_list_click(button: InputEventMouseButton) -> bool:
	if not button.pressed:
		return false
	if _editing_option:
		var in_list: bool = is_instance_valid(_list) and _list.get_global_rect().has_point(button.position)
		if in_list and button.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_move_list(-1 if button.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
			return true
		if button.button_index != MOUSE_BUTTON_LEFT:
			return in_list
		if in_list:
			var row: int = _list_row_at(button.position)
			if row >= 0:
				_list_index = row
				_pick_list_item()
			return true
		# Outside: close; a click on the same option button only closes it
		var on_option: bool = is_instance_valid(_current) and _current.get_global_rect().has_point(button.position)
		_close_list()
		return on_option
	if button.button_index != MOUSE_BUTTON_LEFT:
		return false
	var option: OptionButton = _option_at(button.position)
	if option == null:
		return false
	_set_current(option)
	_open_list(option)
	return true


## The enabled OptionButton of the menu under this point (null if none)
func _option_at(point: Vector2) -> OptionButton:
	if not is_instance_valid(menu_root) or not menu_root.get_global_rect().has_point(point):
		return null
	for node: Node in menu_root.find_children("*", "OptionButton", true, false):
		var option: OptionButton = node
		if option.is_visible_in_tree() and not option.disabled and option.get_global_rect().has_point(point):
			return option
	return null


## The focusable control of the menu under this point (the innermost one; null if none)
func _focusable_at(point: Vector2) -> Control:
	if not is_instance_valid(menu_root) or not menu_root.get_global_rect().has_point(point):
		return null
	var found: Control = null
	for node: Node in menu_root.find_children("*", "Control", true, false):
		var control: Control = node
		if control.focus_mode == Control.FOCUS_NONE or control.has_meta(DUMMY_META) \
				or not control.is_visible_in_tree() or not control.get_global_rect().has_point(point):
			continue
		if not _visible_in_scroll(control, point):
			continue
		found = control  # find_children goes parents first -> the last match is the innermost
	return found


## false if the point is outside a ScrollContainer that clips the control
func _visible_in_scroll(control: Control, point: Vector2) -> bool:
	var parent: Node = control.get_parent()
	while parent != null and parent != menu_root:
		if parent is ScrollContainer and not (parent as Control).get_global_rect().has_point(point):
			return false
		parent = parent.get_parent()
	return true


## Index of the list row under this point (-1 if none)
func _list_row_at(point: Vector2) -> int:
	for i: int in _list_rows.size():
		if is_instance_valid(_list_rows[i]) and _list_rows[i].get_global_rect().has_point(point):
			return i
	return -1


func _hover_list(point: Vector2) -> void:
	var row: int = _list_row_at(point)
	if row >= 0 and row != _list_index:
		_list_index = row
		_update_list_highlight()


## true if this player uses keyboard + mouse
func _is_mouse_player() -> bool:
	var local_players: Node = _local_players()
	return local_players != null and local_players.has_player(player) and local_players.get_player(player).is_keyboard()


func _exit_tree() -> void:
	# The menu may be freed right now: its children can't be removed during that
	# (free() would crash Godot) -> queue_free
	_close_list(false)
	_set_highlight(_current, false, false)


## The control this player has focused (null if none)
func get_focused() -> Control:
	return _current if is_instance_valid(_current) else null


## Moves this player's focus (also the real focus while virtual focus is off)
func focus(control: Control) -> void:
	if control == null:
		return
	if not _active:
		control.grab_focus()
		return
	_set_current(control)


func is_virtual() -> bool:
	return _active


## Links controls (buttons) and rows (GaisMultiInputComboPrompt / GaisComboEditPrompt) top to bottom.
## loop = the last one leads back to the first (closed system).
static func link_column(items: Array, loop: bool = true) -> void:
	var count: int = items.size()
	for i: int in count:
		var item: Node = items[i]
		var prev: Node = items[(i - 1 + count) % count] if (loop or i > 0) else null
		var next: Node = items[(i + 1) % count] if (loop or i < count - 1) else null
		if _is_row(item):
			item.neighbor_top = entry_of(prev)
			item.neighbor_bottom = entry_of(next)
			item._update_external_focus()
		elif item is Control:
			var control: Control = item
			_set_neighbor(control, SIDE_TOP, entry_of(prev))
			_set_neighbor(control, SIDE_BOTTOM, entry_of(next))
			_set_neighbor(control, SIDE_LEFT, null)
			_set_neighbor(control, SIDE_RIGHT, null)


## Links several columns side by side: up/down inside each column (closed loop, see
## link_column()), left/right to the entry at the same position in the neighboring column
## (the last one if that column is shorter). loop: the outer columns lead to each other.
## Rows (GaisMultiInputComboPrompt / GaisComboEditPrompt) get neighbor_left/right; with
## loop_keys / loop_steps off their key/step buttons also leave the row sideways.
## A column may contain whole lists (GaisInputPromptList / GaisComboEditList): they stand
## for their rows (call after rows_built). Hidden controls are skipped. Example:
##   link_columns([[move_list], [combo_list, reset_button], [options_button, back_button]])
static func link_columns(columns: Array, loop: bool = true) -> void:
	var filled: Array = []
	for column: Array in columns:
		var items: Array = _expand_column(column)
		if not items.is_empty():
			filled.append(items)
	var count: int = filled.size()
	for c: int in count:
		var column: Array = filled[c]
		var has_left: bool = count > 1 and (loop or c > 0)
		var has_right: bool = count > 1 and (loop or c < count - 1)
		var left_column: Array = filled[(c - 1 + count) % count] if has_left else []
		var right_column: Array = filled[(c + 1) % count] if has_right else []
		# Rows first: link_column() below refreshes their buttons with these neighbors
		for r: int in column.size():
			if _is_row(column[r]):
				column[r].neighbor_left = _same_height(left_column, r)
				column[r].neighbor_right = _same_height(right_column, r)
		link_column(column)  # up/down; plain controls get left/right after it (it resets them)
		for r: int in column.size():
			if column[r] is Control and not _is_row(column[r]):
				_set_neighbor(column[r], SIDE_LEFT, _same_height(left_column, r))
				_set_neighbor(column[r], SIDE_RIGHT, _same_height(right_column, r))


## The control that gets the focus when a row is entered (its main button), else the item
static func entry_of(item: Node) -> Control:
	if item == null:
		return null
	if "main_button" in item and item.main_button is Control:
		return item.main_button
	return item as Control


## Lists stand for their rows, hidden controls are left out
static func _expand_column(column: Array) -> Array:
	var items: Array = []
	for item: Variant in column:
		if item is Node and item.has_method(&"get_rows"):
			items.append_array(item.get_rows())
		elif is_instance_valid(item) and not (item is Control and not item.visible):
			items.append(item)
	return items


## A rebinding row (GaisMultiInputComboPrompt / GaisComboEditPrompt): links through its neighbor_* properties
static func _is_row(item: Variant) -> bool:
	return item is Node and "neighbor_left" in item and item.has_method(&"_update_external_focus")


## Entry at row r of the column, or its last one if the column is shorter (null: no column)
static func _same_height(column: Array, r: int) -> Control:
	return entry_of(column[mini(r, column.size() - 1)]) if not column.is_empty() else null


## Focus neighbor of control on side; null = itself (the focus stays)
static func _set_neighbor(control: Control, side: Side, target: Control) -> void:
	control.set_focus_neighbor(side, control.get_path_to(target if target else control))


# ==============================================================================
# --- STATE ---
# ==============================================================================

func _local_players() -> Node:
	return get_node_or_null(^"/root/GaisLocalPlayers")


func _should_be_active() -> bool:
	var local_players: Node = _local_players()
	if local_players == null or not local_players.has_player(player) or menu_root == null:
		return false
	return mode == Mode.ALWAYS or local_players.get_player_count() >= 2


func _update_active() -> void:
	var active: bool = _should_be_active()
	if active == _active:
		return
	_active = active
	if active:
		_activated_frame = Engine.get_process_frames()
		var open_popup: Array = _hide_real_popups()
		var owner_control: Control = get_viewport().gui_get_focus_owner()
		var start: Control = owner_control if _in_menu(owner_control) else _default_control()
		_set_current(start)
		_keep_dummy_focused()
		if not open_popup.is_empty():
			# Continue in the own list where the real popup was (same option, same item)
			_set_current(open_popup[0])
			_open_list(open_popup[0])
			var at: int = _list_items.find(open_popup[1])
			if at >= 0:
				_list_index = at
				_update_list_highlight()
	else:
		_close_list()
		_set_highlight(_current, false)
		if is_instance_valid(_current) and _current.is_visible_in_tree():
			_current.grab_focus()


## A real OptionButton popup that is open when the virtual focus starts (e.g. a second
## player joined meanwhile) would keep taking input from every device -> close it.
## Returns [option, highlighted item] of the closed popup (empty if none was open).
func _hide_real_popups() -> Array:
	var result: Array = []
	if not is_instance_valid(menu_root):
		return result
	for node: Node in menu_root.find_children("*", "OptionButton", true, false):
		var option: OptionButton = node
		var popup: PopupMenu = option.get_popup()
		if popup.visible:
			var item: int = popup.get_focused_item()
			result = [option, item if item >= 0 else option.selected]
			popup.hide()
	return result


func _default_control() -> Control:
	if start_control and start_control.is_visible_in_tree():
		return start_control
	return _first_focusable(menu_root)


func _first_focusable(node: Node) -> Control:
	for child: Node in node.get_children():
		if child is Control and child.is_visible_in_tree() and child.focus_mode != Control.FOCUS_NONE \
				and not child.has_meta(DUMMY_META):
			return child
		var found: Control = _first_focusable(child)
		if found:
			return found
	return null


func _in_menu(control: Control) -> bool:
	return control != null and menu_root != null and (control == menu_root or menu_root.is_ancestor_of(control)) \
		and not control.has_meta(DUMMY_META)


# ==============================================================================
# --- INPUT (polled, so the player's own bindings and device count) ---
# ==============================================================================

func _process(delta: float) -> void:
	_update_active()
	if not _active:
		return
	var frame: int = Engine.get_process_frames()
	if frame == _last_frame or frame == _activated_frame:
		return
	_last_frame = frame
	if not is_instance_valid(_current) or not _current.is_visible_in_tree():
		_set_current(_default_control())
	if not is_instance_valid(_current):
		return
	_keep_dummy_focused()
	_follow_option()

	# While a slot waits for a new key (and in the frame after) the cursor does nothing,
	# so the key that was just bound does not also press or move
	var busy: bool = _is_busy()
	if busy or _was_busy:
		_was_busy = busy
		_held_action = &""
		return

	var local_players: Node = _local_players()
	for action: StringName in NAVIGATION:
		if local_players.is_action_just_pressed(player, action):
			_held_action = action
			_held_time = 0.0
			_repeat_time = 0.0
			_navigate(action)
	if _held_action != &"":
		if local_players.is_action_pressed(player, _held_action):
			_held_time += delta
			if _held_time >= repeat_delay:
				_repeat_time -= delta
				if _repeat_time <= 0.0:
					_repeat_time = repeat_interval
					_navigate(_held_action)
		else:
			_held_action = &""

	if local_players.is_action_just_pressed(player, &"ui_accept"):
		_activate()
	elif local_players.is_action_just_pressed(player, &"ui_cancel"):
		if _editing_option:
			_close_list()
		else:
			cancel_pressed.emit()
	else:
		for action: StringName in FORWARDED_ACTIONS:
			if local_players.is_action_just_pressed(player, action):
				_forward(action)


func _is_busy() -> bool:
	return is_instance_valid(_current) and "_is_listening" in _current and _current._is_listening


func _navigate(action: StringName) -> void:
	if _editing_option:
		_move_list(-1 if action in [&"ui_left", &"ui_up"] else 1)
		return
	var side: int = NAVIGATION[action]
	var path: NodePath = _current.get_focus_neighbor(side)
	var target: Control = _current.get_node_or_null(path) as Control if not path.is_empty() else null
	if target and target != _current and target.is_visible_in_tree() and target.focus_mode != Control.FOCUS_NONE:
		_set_current(target)


func _activate() -> void:
	if _editing_option:
		_pick_list_item()
	elif _current is OptionButton and not _current.disabled:
		_open_list(_current)
	elif _current is BaseButton and not _current.disabled:
		# Like pressing it with the real focus (toggle buttons such as CheckButton switch)
		if _current.toggle_mode:
			_current.button_pressed = not _current.button_pressed
		_current.pressed.emit()


# ==============================================================================
# --- OPTION LIST (own popup per player) ---
# ==============================================================================

## Is this player's option list open?
func is_list_open() -> bool:
	return _editing_option


func _open_list(option: OptionButton) -> void:
	_close_list()
	_list_items.clear()
	for i: int in option.item_count:
		if not option.is_item_separator(i) and not option.is_item_disabled(i):
			_list_items.append(i)
	if _list_items.is_empty():
		return
	var panel := PanelContainer.new()
	panel.name = LIST_NAME % player
	panel.top_level = true
	panel.z_index = FRAME_Z_INDEX + 1
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.11, 0.14, 0.97)
	style.border_color = _highlight_color()
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	style.set_content_margin_all(4)
	panel.add_theme_stylebox_override(&"panel", style)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll.add_child(box)
	_list_rows.clear()
	for item: int in _list_items:
		var row := PanelContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var line := HBoxContainer.new()
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(line)
		var icon: Texture2D = option.get_item_icon(item)
		if icon:
			var icon_rect := TextureRect.new()
			icon_rect.texture = icon
			icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon_rect.custom_minimum_size = Vector2(28, 28)
			icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			line.add_child(icon_rect)
		var label := Label.new()
		label.text = option.get_item_text(item)
		line.add_child(label)
		box.add_child(row)
		_list_rows.append(row)
	# Inside the menu (same viewport / canvas layer), placed below the option button
	menu_root.add_child(panel, false, Node.INTERNAL_MODE_BACK)
	_list = panel
	_editing_option = true
	_list_index = maxi(0, _list_items.find(option.selected))
	_update_list_highlight()
	_set_highlight(_current, true)
	_place_list.call_deferred(option)


## The open list follows its option button when the layout changes (e.g. a player joins or
## leaves and the split screen views change their size)
func _follow_option() -> void:
	if not _editing_option or not is_instance_valid(_list) or not _current is OptionButton:
		return
	var rect: Rect2 = _current.get_global_rect()
	var area: Rect2 = _current.get_viewport_rect()
	if rect != _list_option_rect or area != _list_area:
		_place_list(_current)


## Below the option button (above it if there is no room), inside the visible area
func _place_list(option: OptionButton) -> void:
	if not is_instance_valid(_list) or not is_instance_valid(option):
		return
	var area: Rect2 = option.get_viewport_rect()
	var scroll: ScrollContainer = _list.get_child(0)
	var content_height: float = scroll.get_child(0).get_combined_minimum_size().y
	var height: float = minf(content_height + 8.0, area.size.y * LIST_MAX_HEIGHT_SHARE)
	scroll.custom_minimum_size = Vector2(0, height - 8.0)
	var rect: Rect2 = option.get_global_rect()
	_list_option_rect = rect
	_list_area = area
	_list.size = Vector2(maxf(rect.size.x, _list.get_combined_minimum_size().x), height)
	var pos := Vector2(rect.position.x, rect.end.y + 2.0)
	if pos.y + height > area.end.y:
		pos.y = maxf(area.position.y, rect.position.y - height - 2.0)
	pos.x = clampf(pos.x, area.position.x, maxf(area.position.x, area.end.x - _list.size.x))
	_list.global_position = pos
	_scroll_list_to_current()


func _move_list(step: int) -> void:
	if _list_items.is_empty():
		return
	_list_index = wrapi(_list_index + step, 0, _list_items.size())
	_update_list_highlight()
	_scroll_list_to_current()


## Selects the highlighted item like the player picked it in the real popup
func _pick_list_item() -> void:
	var option: OptionButton = _current as OptionButton
	if option and _list_index < _list_items.size():
		var item: int = _list_items[_list_index]
		_close_list()
		option.select(item)
		option.item_selected.emit(item)
	else:
		_close_list()


func _close_list(immediate: bool = true) -> void:
	var was_open: bool = _editing_option
	_editing_option = false
	if is_instance_valid(_list):
		if immediate:
			_list.free()
		else:
			_list.queue_free()
	_list = null
	_list_rows.clear()
	_list_items.clear()
	if was_open and immediate:
		_set_highlight(_current, true)


func _update_list_highlight() -> void:
	for i: int in _list_rows.size():
		var style := StyleBoxFlat.new()
		style.bg_color = _highlight_color() if i == _list_index else Color.TRANSPARENT
		style.bg_color.a = 0.45 if i == _list_index else 0.0
		style.set_content_margin_all(3)
		_list_rows[i].add_theme_stylebox_override(&"panel", style)


func _scroll_list_to_current() -> void:
	if is_instance_valid(_list) and _list_index < _list_rows.size():
		var scroll: ScrollContainer = _list.get_child(0)
		scroll.ensure_control_visible(_list_rows[_list_index])


## Passes ui_plus/... to the control (GaisMultiInputComboPrompt / GaisComboEditPrompt slots use them)
func _forward(action: StringName) -> void:
	if _current.get_script() == null or not _current.has_method(&"_gui_input"):
		return
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_current._gui_input(event)


# ==============================================================================
# --- FOCUS + HIGHLIGHT ---
# ==============================================================================

func _set_current(control: Control) -> void:
	if control == _current:
		_set_highlight(_current, true)
		return
	_close_list()
	_set_highlight(_current, false)
	_current = control
	if not is_instance_valid(control):
		return
	_set_highlight(control, true)
	_scroll_into_view(control)
	focus_moved.emit(control)


## Real grab_focus() inside the menu (e.g. a row rebuilt itself) -> follow it
func _on_gui_focus_changed(control: Control) -> void:
	if not _active or control == null or control.has_meta(DUMMY_META):
		return
	if _in_menu(control):
		_set_current(control)
		if _mouse_buttons_down == 0:
			_grab_dummy.call_deferred()


func _keep_dummy_focused() -> void:
	if _mouse_buttons_down != 0 and Input.get_mouse_button_mask() == 0:
		_mouse_buttons_down = 0  # released outside this viewport
	if _mouse_buttons_down != 0:
		return  # a click is in progress: the clicked button keeps the focus until release
	var owner_control: Control = get_viewport().gui_get_focus_owner()
	if _in_menu(owner_control) or (owner_control == null and not _focus_is_elsewhere()):
		_grab_dummy()


## Godot keeps only ONE focus per window: grab_focus() in one SubViewport takes it away
## from all others. So with several menus (one per player view) only one dummy holds it;
## the others must not grab it back every frame, or a mouse click in another menu loses
## its button in the middle of the click.
func _focus_is_elsewhere() -> bool:
	if get_tree().root.gui_get_focus_owner() != null:
		return true
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		if node != self and node.is_inside_tree() and node.get_viewport() != get_viewport() \
				and node.get_viewport().gui_get_focus_owner() != null:
			return true
	return false


## One invisible dummy button per viewport holds the real focus, so global ui_* do nothing
func _grab_dummy() -> void:
	if not _active or not is_inside_tree():
		return
	var viewport: Viewport = get_viewport()
	var stored: Variant = viewport.get_meta(DUMMY_META) if viewport.has_meta(DUMMY_META) else null
	var dummy: Button = stored if is_instance_valid(stored) else null
	if dummy == null:
		dummy = Button.new()
		dummy.name = "GaisFocusDummy"
		dummy.set_meta(DUMMY_META, true)
		dummy.flat = true
		dummy.self_modulate = Color.TRANSPARENT
		dummy.focus_mode = Control.FOCUS_ALL
		dummy.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dummy.size = Vector2.ZERO
		dummy.position = Vector2(-100, -100)
		menu_root.add_child(dummy, false, Node.INTERNAL_MODE_BACK)
		var self_path: NodePath = dummy.get_path_to(dummy)
		for side: int in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			dummy.set_focus_neighbor(side, self_path)
		dummy.focus_next = self_path
		dummy.focus_previous = self_path
		viewport.set_meta(DUMMY_META, dummy)
	if dummy.is_inside_tree() and not dummy.has_focus():
		dummy.grab_focus()


func _highlight_color() -> Color:
	if color.a > 0.0:
		return color
	var local_players: Node = _local_players()
	if local_players and local_players.has_player(player):
		return local_players.get_player(player).color
	return GaisLocalPlayer.default_color(player)


## Frame in the player's color; several players on one control get nested frames
func _set_highlight(control: Control, on: bool, immediate: bool = true) -> void:
	if not is_instance_valid(control):
		return
	var frame_name: String = HIGHLIGHT_NAME % player
	var frame: Panel = control.get_node_or_null(NodePath(frame_name)) as Panel
	if not on:
		if frame and immediate:
			frame.free()
		elif frame:
			frame.queue_free()
		return
	if frame == null:
		frame = Panel.new()
		frame.name = frame_name
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# In front of the control AND its neighbors (the frame reaches out over them)
		frame.z_index = FRAME_Z_INDEX
		control.add_child(frame, false, Node.INTERNAL_MODE_BACK)
	var width: int = frame_width * (2 if _editing_option else 1)
	var inset: float = -(2.0 + player * (frame_width + 2))
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.offset_left = inset
	frame.offset_top = inset
	frame.offset_right = -inset
	frame.offset_bottom = -inset
	var style := StyleBoxFlat.new()
	style.draw_center = false
	style.border_color = _highlight_color()
	style.set_border_width_all(width)
	style.set_corner_radius_all(4)
	frame.add_theme_stylebox_override(&"panel", style)


func _scroll_into_view(control: Control) -> void:
	var node: Node = control.get_parent()
	while node and node != menu_root.get_parent():
		if node is ScrollContainer:
			node.ensure_control_visible(control)
			return
		node = node.get_parent()
