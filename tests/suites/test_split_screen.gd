extends GaisTestCase

## GaisSplitScreenContainer: layout, visibility per player, shared world.

var split: GaisSplitScreenContainer


func before_each() -> void:
	split = GaisSplitScreenContainer.new()
	split.follow_local_players = false
	split.separation = 0
	split.size = Vector2(800, 600)
	for i: int in 4:
		var view := SubViewportContainer.new()
		view.add_child(SubViewport.new())
		split.add_child(view)
	tree.root.add_child(split)
	split.size = Vector2(800, 600)
	await tree.process_frame


func after_each() -> void:
	split.free()


func test_rects_for_player_counts() -> void:
	var area := Vector2(800, 600)
	assert_eq(split.get_view_rects(1, area), [Rect2(0, 0, 800, 600)] as Array[Rect2])
	assert_eq(split.get_view_rects(2, area), [Rect2(0, 0, 400, 600), Rect2(400, 0, 400, 600)] as Array[Rect2])
	split.two_player_layout = GaisSplitScreenContainer.TwoPlayerLayout.STACKED
	assert_eq(split.get_view_rects(2, area), [Rect2(0, 0, 800, 300), Rect2(0, 300, 800, 300)] as Array[Rect2])
	assert_eq(split.get_view_rects(3, area)[2], Rect2(0, 300, 400, 300))
	split.three_player_wide_bottom = true
	assert_eq(split.get_view_rects(3, area)[2], Rect2(0, 300, 800, 300))
	assert_eq(split.get_view_rects(4, area)[3], Rect2(400, 300, 400, 300))
	var six: Array[Rect2] = split.get_view_rects(6, Vector2(900, 600))
	assert_eq(six[2], Rect2(600, 0, 300, 300), "3 columns")
	assert_eq(six[5], Rect2(600, 300, 300, 300))
	assert_eq(split.get_view_rects(0, area).size(), 0)


func test_separation() -> void:
	split.separation = 4
	var rects: Array[Rect2] = split.get_view_rects(2, Vector2(804, 600))
	assert_eq(rects[1], Rect2(404, 0, 400, 600))


func test_layout_is_applied() -> void:
	split.get_views()[2].visible = false
	split.get_views()[3].visible = false
	await tree.process_frame
	var view: SubViewportContainer = split.get_views()[1]
	assert_eq(view.position, Vector2(400, 0))
	assert_eq(view.size, Vector2(400, 600))
	assert_true(view.stretch, "views stretch their viewport")


func test_player_viewport_and_shared_world() -> void:
	var first: SubViewport = split.get_player_viewport(0)
	assert_true(first != null)
	assert_eq(split.get_player_viewport(9), null)
	assert_eq(split.get_player_viewport(2).world_2d, first.world_2d, "views share the world")


func test_follows_local_players() -> void:
	var pm: Node = tree.root.get_node_or_null(^"GaisLocalPlayers")
	if pm == null:
		skip("GaisLocalPlayers autoload not registered")
		return
	if pm.get_player_count() > 0:
		skip("players already joined")
		return
	var saved_prefix: Variant = GaisSettings.get_value(GaisSettings.PLAYERS_PROFILE_PREFIX)
	GaisSettings.set_value(GaisSettings.PLAYERS_PROFILE_PREFIX, "")
	split.follow_local_players = true
	var views: Array[SubViewportContainer] = split.get_views()
	assert_eq([views[0].visible, views[1].visible], [true, false], "min_visible keeps player 1's view")
	pm.join(GaisLocalPlayer.KEYBOARD)
	pm.join(5)
	pm.join(6)
	assert_eq([views[1].visible, views[2].visible, views[3].visible], [true, true, false])
	pm.leave(1)
	assert_false(views[1].visible)
	assert_eq(split.get_player_viewport(1).render_target_update_mode, SubViewport.UPDATE_DISABLED, "hidden views don't render")
	# Player 1 leaves: their view disappears, the others take the space
	pm.leave(0)
	assert_eq([views[0].visible, views[2].visible], [false, true], "P1's view is gone")
	pm.leave(2)
	assert_eq([views[0].visible, views[1].visible, views[2].visible], [true, false, false], "min_visible shows a view again")
	pm.leave_all()
	GaisSettings.set_value(GaisSettings.PLAYERS_PROFILE_PREFIX, saved_prefix)
