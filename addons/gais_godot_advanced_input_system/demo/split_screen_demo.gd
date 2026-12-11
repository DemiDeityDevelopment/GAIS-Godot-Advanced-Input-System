extends Control

## Split screen demo for GaisLocalPlayers + GaisSplitScreenContainer + GaisLocalPlayerFocus.
## Join: ui_accept (Enter / Space / controller A), also while pause menus are open. Move: up/down/left/right (WASD / D-pad).
## Combos: combo_attack, combo_magic and combo_block make the player flash (white, cyan,
## yellow).
## Pause: Escape / Start opens the pause menu of THAT player in their own view, in three
## columns: the 4 move keys | the 3 combos + "Reset all bindings" | options. Changes apply to
## this player only (saved in the profile player_<n>). Left/right switches the column
## (GaisLocalPlayerFocus.link_columns). The keyboard + mouse player can also use the mouse.
## A disconnected controller opens its player's pause menu.
## Several players can have their menu open at the same time; each one moves an own
## focus frame in the player's color with their own device. Only the player with an open
## menu stands still, the others keep playing (Back, ui_cancel, Escape / Start closes it).
## No get_tree().paused, so the combos can be tried out in the menu: the combo row lights
## up and its bars move like in demo.tscn.
## Leave: Backspace / Back, or "Leave game" in the own pause menu.
## Admin: the player who joined first (GaisLocalPlayers.get_admin_player()) also gets
## "Quit game" in their menu. If the admin leaves, the next player becomes admin.
## Everything is built in code so the scene stays small.

const SPEED: float = 400.0
const WORLD_SIZE := Vector2(2400, 1600)
const MOVE_ACTIONS: Array[String] = ["up", "down", "left", "right"]
const COMBO_ACTIONS: Array[StringName] = [&"combo_attack", &"combo_magic", &"combo_block"]
## Flash color per combo action
const COMBO_COLORS: Dictionary[StringName, Color] = {
	&"combo_attack": Color.WHITE, &"combo_magic": Color.CYAN, &"combo_block": Color.YELLOW,
}

var _split: GaisSplitScreenContainer
var _world: Node2D
var _cameras: Array[Camera2D] = []
## Player index -> body (ColorRect)
var _bodies: Dictionary[int, ColorRect] = {}
var _info: Label
var _was_joining: bool = false
## Player index -> open pause menu (a CanvasLayer in the player's viewport)
var _menus: Dictionary[int, CanvasLayer] = {}
## Player index -> all focus entries of the open menu (rows + buttons, incl. hidden ones)
var _menu_columns: Dictionary[int, Array] = {}
## Player index -> the 3 menu columns (moves, combos + reset, options), for the focus links
var _menu_grid: Dictionary[int, Array] = {}
## Player index -> "Quit game" button (only visible for the admin)
var _quit_buttons: Dictionary[int, Button] = {}
## Player index -> remaining flash time after a combo
var _flash: Dictionary[int, float] = {}
## Player index -> flash color of the last combo
var _flash_colors: Dictionary[int, Color] = {}
## Player index -> "Controller disconnected" label in the open menu
var _device_labels: Dictionary[int, Label] = {}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# Runs while the game is paused so Escape / Start can close the pause menus
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_views()
	_build_world()
	_build_info()
	GaisLocalPlayers.player_joined.connect(_on_player_joined)
	GaisLocalPlayers.player_left.connect(_on_player_left)
	GaisLocalPlayers.player_device_lost.connect(_on_device_lost)
	GaisLocalPlayers.player_device_restored.connect(_on_device_restored)
	GaisLocalPlayers.admin_changed.connect(_on_admin_changed)
	for player: int in GaisLocalPlayers.get_player_indices():
		_on_player_joined(player, GaisLocalPlayers.get_player_device(player))
	_was_joining = GaisLocalPlayers.is_joining()
	GaisLocalPlayers.start_joining()
	_update_info()


func _exit_tree() -> void:
	GaisLocalPlayers.set_joining(_was_joining)


## Has this player their pause menu open? Without a player: is any menu open?
## Only the player with an open menu stands still, the others keep playing.
func is_paused(player: int = -1) -> bool:
	return _menus.has(player) if player >= 0 else not _menus.is_empty()


func _process(delta: float) -> void:
	# The info text would cover the pause menu of the view below it
	_info.visible = not is_paused(_player_at(_info.get_global_rect().get_center()))
	for player: int in _bodies.keys():
		var body: ColorRect = _bodies[player]
		if not is_paused(player):
			# GaisInput applies the player's accessibility options (e.g. "Invert up/down" in the menu)
			var direction: Vector2 = GaisInput.get_vector(&"left", &"right", &"up", &"down", player)
			body.position = (body.position + direction * SPEED * delta).clamp(Vector2.ZERO, WORLD_SIZE - body.size)
			if player < _cameras.size():
				_cameras[player].position = body.position + body.size / 2.0
		# The combo action is pressed only for the player who entered the combo
		for combo: StringName in COMBO_ACTIONS:
			if GaisLocalPlayers.is_action_just_pressed(player, combo):
				_flash[player] = 0.6
				_flash_colors[player] = COMBO_COLORS[combo]
		if _flash.has(player):
			_flash[player] -= delta
			var base: Color = _player_color(player)
			body.color = _flash_colors.get(player, Color.WHITE) if fmod(_flash[player], 0.2) > 0.1 else base
			if _flash[player] <= 0.0:
				_flash.erase(player)
				body.color = base


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo() or not event.is_pressed():
		return
	var is_pause: bool = (event is InputEventKey and event.physical_keycode == KEY_ESCAPE) \
		or (event is InputEventJoypadButton and event.button_index == JOY_BUTTON_START)
	var is_leave: bool = (event is InputEventKey and event.physical_keycode == KEY_BACKSPACE) \
		or (event is InputEventJoypadButton and event.button_index == JOY_BUTTON_BACK)
	var player: int = GaisLocalPlayers.get_player_for_event(event)
	if player == GaisLocalPlayers.NO_PLAYER:
		return
	if is_pause:
		if _menus.has(player):
			_close_menu(player)
		else:
			_open_menu(player)
		get_viewport().set_input_as_handled()
	elif is_leave and not _menus.has(player):
		GaisLocalPlayers.leave(player)
		get_viewport().set_input_as_handled()


# ==============================================================================
# --- PAUSE MENU (per player, in the player's own view) ---
# ==============================================================================

func _open_menu(player: int) -> void:
	var viewport: SubViewport = _split.get_player_viewport(player)
	if viewport == null or _menus.has(player):
		return
	# Joining stays on: other players can still join while a menu is open
	# CanvasLayer: drawn only in this player's viewport (the world is shared, layers are not)
	var layer := CanvasLayer.new()
	layer.name = "PauseMenuP%d" % (player + 1)
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	viewport.add_child(layer)
	_menus[player] = layer
	var background: PanelContainer = _build_menu_panel(player, layer)
	var box: VBoxContainer = background.get_child(0).get_child(0)
	_build_menu_header(player, box)

	# Three columns side by side (wrap below each other in narrow views):
	# the 4 move actions | the 3 combos + "Reset all bindings" | the other buttons
	var columns := HFlowContainer.new()
	columns.add_theme_constant_override(&"h_separation", 40)
	columns.add_theme_constant_override(&"v_separation", 24)
	box.add_child(columns)
	var key_list: GaisInputPromptList = _build_move_column(player, _add_column(columns, "Movement", 240))
	var combo_column: VBoxContainer = _add_column(columns, "Combos", 440)
	var combo_list: GaisComboEditList = _build_combo_column(player, combo_column)
	var reset_all: Button = _add_button(combo_column, "Reset all bindings", func() -> void:
		# Back to the default keys and combos (only this player's profile; the rows rebuild themselves)
		GaisLocalPlayers.reset_all_actions(player)
		GaisComboManager.reset_all_sequences(true, player))
	var options: Array = _build_option_column(player, _add_column(columns, "Options", 260))

	# Own focus for this player (frame in the player's color, moved with their device)
	var cursor := GaisLocalPlayerFocus.new()
	cursor.name = "Focus"
	cursor.player = player
	cursor.menu_root = background
	# Also with one player: otherwise the real focus (and the real option popup) would take
	# ui_up/ui_down/ui_accept from every device, also from controllers that did not join
	cursor.mode = GaisLocalPlayerFocus.Mode.ALWAYS
	cursor.cancel_pressed.connect(_close_menu.bind(player))
	layer.add_child(cursor)

	# The lists build their rows deferred -> then link the three columns (each a closed loop,
	# a list stands for all its rows, hidden buttons such as "Quit" are skipped)
	if not key_list.is_built():
		await key_list.rows_built
	if not combo_list.is_built():
		await combo_list.rows_built
	if not is_instance_valid(layer):
		return
	_menu_grid[player] = [[key_list], [combo_list, reset_all], options]
	_menu_columns[player] = key_list.get_rows() + combo_list.get_rows() + [reset_all] + options
	_relink_menu(player)
	cursor.start_control = GaisLocalPlayerFocus.entry_of(_menu_columns[player][0])
	cursor.focus(cursor.start_control)


## Background in the player's color with a scrolling VBox inside (panel > scroll > box)
func _build_menu_panel(player: int, layer: CanvasLayer) -> PanelContainer:
	var background := PanelContainer.new()
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.06, 0.08, 0.9)
	style.border_color = _player_color(player)
	style.set_border_width_all(4)
	style.set_content_margin_all(16)
	background.add_theme_stylebox_override(&"panel", style)
	layer.add_child(background)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	background.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override(&"separation", 10)
	scroll.add_child(box)
	return background


## Title, hint, "controller disconnected" note and the move hint with icons
func _build_menu_header(player: int, box: VBoxContainer) -> void:
	var title := Label.new()
	title.text = GaisTranslation.translate("Player %d - Pause (profile: %s)") % [player + 1, GaisLocalPlayers.get_player_profile(player)]
	title.add_theme_color_override(&"font_color", _player_color(player))
	box.add_child(title)
	var hint := Label.new()
	hint.text = GaisTranslation.translate("Only P%d's %s can use this menu. Hold ui_cancel to stop rebinding.") % [
		player + 1, GaisTranslation.translate("keyboard") if GaisLocalPlayers.get_player(player).is_keyboard() else GaisTranslation.translate("controller")]
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(hint)
	# Shown while this player's controller is disconnected (see _on_device_lost)
	var device_label := Label.new()
	device_label.add_theme_color_override(&"font_color", Color(1.0, 0.45, 0.4))
	device_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(device_label)
	_device_labels[player] = device_label
	_update_device_label(player)
	# Icons inside the text: always the current binding of THIS player
	var move_hint := RichTextLabel.new()
	move_hint.fit_content = true
	move_hint.text = "Move: [input=up] [input=left] [input=down] [input=right]"
	var move_prompt := GaisInputTextPrompt.new() # uses the parent label and its text
	move_prompt.player_number = player + 1
	move_hint.add_child(move_prompt)
	box.add_child(move_hint)


## One menu column with a title; it wraps below the others when the view is narrower than min_width
func _add_column(columns: HFlowContainer, title: String, min_width: float) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.custom_minimum_size.x = min_width
	column.add_theme_constant_override(&"separation", 12)
	columns.add_child(column)
	var label := Label.new()
	label.text = GaisTranslation.translate(title)
	column.add_child(label)
	return column


## A plain menu button with room (not squeezed); flags e.g. CONNECT_DEFERRED for buttons that
## close or rebuild the menu
func _add_button(column: VBoxContainer, text: String, on_pressed: Callable, flags: int = 0) -> Button:
	var button := Button.new()
	button.text = GaisTranslation.translate(text)
	button.custom_minimum_size.y = 40
	button.pressed.connect(on_pressed, flags)
	column.add_child(button)
	return button


## Rebinding rows for the 4 move actions of this player
func _build_move_column(player: int, column: VBoxContainer) -> GaisInputPromptList:
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override(&"separation", 14)
	column.add_child(rows)
	var key_list := GaisInputPromptList.new()
	key_list.list_container = rows
	key_list.player_number = player + 1
	key_list.specific_actions.assign(MOVE_ACTIONS)
	key_list.action_filter = [""] # skip every other action
	key_list.loop_focus = false
	key_list.loop_row_buttons = false  # the key slot at the row's edge leads to the next column
	column.add_child(key_list)
	return key_list


## The 3 combos of this player
func _build_combo_column(player: int, column: VBoxContainer) -> GaisComboEditList:
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override(&"separation", 18)
	column.add_child(rows)
	var combo_list := GaisComboEditList.new()
	combo_list.list_container = rows
	combo_list.player_number = player + 1
	combo_list.specific_actions = COMBO_ACTIONS.duplicate()
	combo_list.required_prefixes = ["__none__"] # only specific_actions
	combo_list.loop_focus = false
	combo_list.loop_row_buttons = false  # the first / last step leads to the next column
	column.add_child(combo_list)
	return combo_list


## Invert, export / import, language, leave, quit (admin only), back. Returns them top to bottom.
func _build_option_column(player: int, column: VBoxContainer) -> Array:
	# Accessibility option of this player's profile (used by GaisInput.get_vector in _process)
	var invert := CheckButton.new()
	invert.text = GaisTranslation.translate("Invert up/down")
	invert.custom_minimum_size.y = 40
	var invert_option := GaisAccessibilityToggle.new() # uses the parent button
	invert_option.option = GaisAccessibilityToggle.Option.INVERT_AXIS
	invert_option.action = &"up"
	invert_option.positive_action = &"down"
	invert_option.player_number = player + 1
	invert.add_child(invert_option)
	column.add_child(invert)

	# Export / import the bindings of this player's profile (one JSON file)
	var profile: String = GaisLocalPlayers.get_player_profile(player)
	var export_path: String = "user://gais_export_%s.json" % profile
	var file_status := Label.new()
	file_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var export_button: Button = _add_button(column, "Export bindings", func() -> void:
		var error: Error = GaisInputLoader.export_profile(export_path, profile)
		file_status.text = GaisTranslation.translate("Exported to %s") % ProjectSettings.globalize_path(export_path) if error == OK \
			else GaisTranslation.translate("Export failed: %s") % error_string(error))
	var import_button: Button = _add_button(column, "Import bindings", func() -> void:
		var error: Error = GaisInputLoader.import_profile(export_path, profile)
		file_status.text = GaisTranslation.translate("Imported from %s") % ProjectSettings.globalize_path(export_path) if error == OK \
			else GaisTranslation.translate("Import failed: %s") % error_string(error))
	column.add_child(file_status)

	# Language of the whole game (texts from translations/gais_translations.csv)
	var language: Button = _add_button(column, "Language: %s", _switch_language.bind(player), CONNECT_DEFERRED)
	var language_name: String = TranslationServer.get_locale_name(TranslationServer.get_locale()) if GaisTranslation.is_enabled() else "English"
	language.text = language.text % language_name
	# Leave only this player, the others keep playing
	var leave: Button = _add_button(column, "Leave game (P%d)", _leave_player.bind(player), CONNECT_DEFERRED)
	leave.text = leave.text % (player + 1)
	# Admin only: ends the whole game
	var quit: Button = _add_button(column, "Quit game (admin)", _quit_game, CONNECT_DEFERRED)
	quit.visible = GaisLocalPlayers.is_admin(player)
	_quit_buttons[player] = quit
	var back: Button = _add_button(column, "Back (Escape / Start)", _close_menu.bind(player))
	return [invert, export_button, import_button, language, leave, quit, back]


## Links the menu columns again (the quit button comes and goes; hidden ones are skipped):
## up/down inside each column, left/right to the same height in the next column
func _relink_menu(player: int) -> void:
	if _menu_grid.has(player):
		GaisLocalPlayerFocus.link_columns(_menu_grid[player])


func _on_admin_changed(_admin: int) -> void:
	for player: int in _quit_buttons.keys():
		var quit: Button = _quit_buttons[player]
		if is_instance_valid(quit):
			quit.visible = GaisLocalPlayers.is_admin(player)
			_relink_menu(player)
	_update_info()


## Switches between English and German and rebuilds the menu (texts built in code)
func _switch_language(player: int) -> void:
	var next: String = "de" if TranslationServer.get_locale().begins_with("en") else "en"
	TranslationServer.set_locale(next)
	# The GAIS texts are only translated with Gais -> Localization -> Translate Texts (off by default)
	GaisTranslation.set_enabled(true)
	_close_menu(player)
	_open_menu(player)


func _quit_game() -> void:
	get_tree().quit()


func _leave_player(player: int) -> void:
	_close_menu(player)
	GaisLocalPlayers.leave(player)


func _close_menu(player: int) -> void:
	if not _menus.has(player):
		return
	_menus[player].queue_free()
	_menus.erase(player)
	_menu_columns.erase(player)
	_device_labels.erase(player)
	_menu_grid.erase(player)
	_quit_buttons.erase(player)


# ==============================================================================
# --- WORLD ---
# ==============================================================================

func _build_views() -> void:
	_split = GaisSplitScreenContainer.new()
	_split.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_split)
	for i: int in GaisLocalPlayers.get_max_players():
		var view := SubViewportContainer.new()
		view.name = "Player%d" % (i + 1)
		view.stretch = true
		var viewport := SubViewport.new()
		viewport.name = "Viewport"
		view.add_child(viewport)
		var camera := Camera2D.new()
		camera.limit_left = 0
		camera.limit_top = 0
		camera.limit_right = int(WORLD_SIZE.x)
		camera.limit_bottom = int(WORLD_SIZE.y)
		camera.position = WORLD_SIZE / 2.0
		viewport.add_child(camera)
		_cameras.append(camera)
		_split.add_child(view)


func _build_world() -> void:
	# The world lives in player 1's viewport, the others share it (share_world)
	_world = Node2D.new()
	_world.name = "World"
	_split.get_player_viewport(0).add_child(_world)
	var ground := ColorRect.new()
	ground.color = Color(0.13, 0.14, 0.17)
	ground.size = WORLD_SIZE
	_world.add_child(ground)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i: int in 40:
		var block := ColorRect.new()
		block.color = Color(0.22, 0.24, 0.3)
		block.size = Vector2(rng.randf_range(60, 200), rng.randf_range(60, 200))
		block.position = Vector2(rng.randf_range(0, WORLD_SIZE.x - 200), rng.randf_range(0, WORLD_SIZE.y - 200))
		_world.add_child(block)


func _build_info() -> void:
	_info = Label.new()
	_info.position = Vector2(16, 12)
	_info.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_info.add_theme_constant_override(&"outline_size", 6)
	add_child(_info)


## The player whose view is at this screen point (-1 if none)
func _player_at(point: Vector2) -> int:
	for player: int in GaisLocalPlayers.get_player_indices():
		var viewport: SubViewport = _split.get_player_viewport(player)
		if viewport != null and viewport.get_parent() is Control \
				and (viewport.get_parent() as Control).get_global_rect().has_point(point):
			return player
	return -1


func _player_color(player: int) -> Color:
	var local_player: GaisLocalPlayer = GaisLocalPlayers.get_player(player)
	return local_player.color if local_player else GaisLocalPlayer.default_color(player)


func _on_player_joined(player: int, _device: int) -> void:
	if _bodies.has(player):
		return
	var body := ColorRect.new()
	body.size = Vector2(48, 48)
	body.color = _player_color(player)
	body.position = WORLD_SIZE / 2.0 + Vector2(player * 70 - 100, 0)
	var label := Label.new()
	label.text = "P%d" % (player + 1)
	label.position = Vector2(10, 12)
	label.add_theme_color_override(&"font_color", Color.BLACK)
	body.add_child(label)
	_world.add_child(body)
	_bodies[player] = body
	GaisLocalPlayers.vibrate(player, 0.3, 0.6, 0.2)
	_update_info()


func _on_player_left(player: int, _device: int) -> void:
	_close_menu(player)
	if _bodies.has(player):
		_bodies[player].queue_free()
		_bodies.erase(player)
	_update_info()


## The controller of a player was disconnected: open their pause menu (their figure stops)
## until they reconnect and close it again
func _on_device_lost(player: int, _device: int) -> void:
	_update_info()
	if not _menus.has(player):
		_open_menu(player)
	_update_device_label(player)


func _on_device_restored(player: int, _device: int) -> void:
	_update_info()
	_update_device_label(player)


func _update_device_label(player: int) -> void:
	var label: Label = _device_labels.get(player)
	if not is_instance_valid(label):
		return
	var connected: bool = GaisLocalPlayers.has_player(player) and GaisLocalPlayers.get_player(player).connected
	label.text = "" if connected else GaisTranslation.translate("Controller disconnected - reconnect it to continue.")
	label.visible = not connected


func _update_info() -> void:
	var lines: PackedStringArray = [
		"Join: Enter / Space / A   Move: WASD / D-pad   Combos: attack / magic / block (see pause menu)   Pause + rebind: Esc / Start   Leave: Backspace / Back",
		"Players: %d / %d" % [GaisLocalPlayers.get_player_count(), GaisLocalPlayers.get_max_players()],
	]
	for player: GaisLocalPlayer in GaisLocalPlayers.get_players():
		var type_name: String = GaisDeviceThemeMapping.DeviceType.find_key(GaisLocalPlayers.get_device_type(player.index))
		var device_text: String = "Keyboard + mouse" if player.is_keyboard() else "%s (joypad %d)" % [Input.get_joy_name(player.device), player.device]
		lines.append("P%d%s: %s [%s]%s" % [player.get_number(), " (admin)" if GaisLocalPlayers.is_admin(player.index) else "",
			device_text, type_name, "" if player.connected else "  - DISCONNECTED"])
	_info.text = "\n".join(lines)
