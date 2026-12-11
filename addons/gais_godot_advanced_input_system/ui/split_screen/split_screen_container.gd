@tool
class_name GaisSplitScreenContainer
extends Container

## Splits the screen between local players.
## Add one SubViewportContainer per player as children (child 0 = player 1), each
## with a SubViewport and a camera. The container arranges the visible children:
## 1 = full screen, 2 = side by side or stacked, 3-4 = 2x2, 5-6 = 3x2, 7-8 = 4x2.
## With follow_local_players, child i is only visible while player i has joined.
## With share_world, all viewports show the world of the first one
## (the game world lives in viewport 0, the others only need a camera).

enum TwoPlayerLayout { SIDE_BY_SIDE, STACKED }

signal layout_changed(visible_count: int)

## How two players split the screen
@export var two_player_layout: TwoPlayerLayout = TwoPlayerLayout.SIDE_BY_SIDE:
	set(value):
		two_player_layout = value
		queue_sort()
## Three players: player 3 gets the whole bottom row instead of a quarter
@export var three_player_wide_bottom: bool = false:
	set(value):
		three_player_wide_bottom = value
		queue_sort()
## Gap between the views in pixels
@export var separation: int = 4:
	set(value):
		separation = maxi(0, value)
		queue_sort()
## Show child i only while GaisLocalPlayers has player i (always all in the editor)
@export var follow_local_players: bool = true:
	set(value):
		follow_local_players = value
		_update_visibility()
## Minimum number of visible views: with fewer joined players the first free views are
## shown too (e.g. 1 = one view in the menu before anyone joined). A player who leaves
## frees their view, the others take the space.
@export_range(0, 8) var min_visible: int = 1:
	set(value):
		min_visible = value
		_update_visibility()
## All viewports render the world (2D and 3D) of the first viewport.
## Off = every view has its own world (e.g. separate scenes per player).
@export var share_world: bool = true:
	set(value):
		share_world = value
		_update_worlds()


func _ready() -> void:
	child_entered_tree.connect(_on_child_changed)
	child_exiting_tree.connect(_on_child_changed)
	var local_players: Node = _local_players()
	if local_players and not Engine.is_editor_hint():
		local_players.player_joined.connect(_on_players_changed)
		local_players.player_left.connect(_on_players_changed)
	_update_visibility()
	_update_worlds()


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		_sort()


## View containers in player order (all children that are SubViewportContainers)
func get_views() -> Array[SubViewportContainer]:
	var result: Array[SubViewportContainer] = []
	for child: Node in get_children():
		if child is SubViewportContainer:
			result.append(child)
	return result


## SubViewport of a player (null if there is none)
func get_player_viewport(player: int) -> SubViewport:
	var views: Array[SubViewportContainer] = get_views()
	if player < 0 or player >= views.size():
		return null
	for child: Node in views[player].get_children():
		if child is SubViewport:
			return child
	return null


## Screen rectangle (in this container) of each visible view, in player order
func get_view_rects(count: int, area: Vector2) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	if count <= 0:
		return rects
	var cols: int
	var rows: int
	if count == 1:
		cols = 1; rows = 1
	elif count == 2:
		cols = 2 if two_player_layout == TwoPlayerLayout.SIDE_BY_SIDE else 1
		rows = 1 if two_player_layout == TwoPlayerLayout.SIDE_BY_SIDE else 2
	else:
		rows = 2
		cols = ceili(count / 2.0)
	var sep: float = separation
	var cell := Vector2((area.x - sep * (cols - 1)) / cols, (area.y - sep * (rows - 1)) / rows)
	for i: int in count:
		var col: int = i % cols
		@warning_ignore("integer_division")
		var row: int = i / cols
		var rect := Rect2(Vector2(col * (cell.x + sep), row * (cell.y + sep)), cell)
		# 3 players: the last one may use the whole bottom row
		if count == 3 and i == 2 and three_player_wide_bottom:
			rect = Rect2(Vector2(0, rect.position.y), Vector2(area.x, cell.y))
		rects.append(rect)
	return rects


func _sort() -> void:
	var visible_views: Array[SubViewportContainer] = []
	for view: SubViewportContainer in get_views():
		if view.visible:
			visible_views.append(view)
	var rects: Array[Rect2] = get_view_rects(visible_views.size(), size)
	for i: int in visible_views.size():
		visible_views[i].stretch = true
		fit_child_in_rect(visible_views[i], rects[i])
	layout_changed.emit(visible_views.size())


func _update_visibility() -> void:
	if not is_inside_tree():
		return
	var views: Array[SubViewportContainer] = get_views()
	var local_players: Node = _local_players()
	var follow: bool = follow_local_players and not Engine.is_editor_hint() and local_players != null
	var shown: Array[bool] = []
	var shown_count: int = 0
	for i: int in views.size():
		var is_shown: bool = local_players.has_player(i) if follow else true
		shown.append(is_shown)
		shown_count += int(is_shown)
	# Fill up to min_visible with the first free views
	for i: int in views.size():
		if shown_count >= min_visible:
			break
		if not shown[i]:
			shown[i] = true
			shown_count += 1
	for i: int in views.size():
		var is_shown: bool = shown[i]
		views[i].visible = is_shown
		# Hidden views don't need to render
		var viewport: SubViewport = get_player_viewport(i)
		if viewport:
			viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if is_shown else SubViewport.UPDATE_DISABLED
	queue_sort()


func _update_worlds() -> void:
	if not is_inside_tree() or Engine.is_editor_hint():
		return
	var first: SubViewport = get_player_viewport(0)
	if first == null:
		return
	for i: int in range(1, get_views().size()):
		var viewport: SubViewport = get_player_viewport(i)
		if viewport == null:
			continue
		if share_world:
			viewport.world_2d = first.world_2d
			viewport.world_3d = first.find_world_3d()
		elif viewport.world_2d == first.world_2d:
			# Sharing switched off at runtime: give the view its own empty worlds again
			viewport.world_2d = World2D.new()
			viewport.world_3d = World3D.new()


func _on_child_changed(_node: Node) -> void:
	if is_inside_tree():
		_update_visibility.call_deferred()
		_update_worlds.call_deferred()


func _on_players_changed(_player: int, _device: int) -> void:
	_update_visibility()


func _local_players() -> Node:
	return get_node_or_null(^"/root/GaisLocalPlayers") if is_inside_tree() else null
