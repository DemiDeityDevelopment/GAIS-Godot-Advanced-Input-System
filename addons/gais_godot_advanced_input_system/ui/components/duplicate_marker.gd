@tool
class_name GaisDuplicateMarker
extends RefCounted

## Marks a Control as "duplicate" with a colored frame and a light fill on top of it.
## Used by the rebinding menus (same input bound more than once) and the combo menus
## (two combos with the same sequence). Settings: Gais -> Input Loader / Combo Manager.

const NODE_NAME: StringName = &"GaisDuplicateMarker"
const BORDER_WIDTH: int = 3
const FILL_ALPHA: float = 0.18


## Shows or hides the marker on target. Safe to call often (the node is reused).
static func set_marked(target: Control, marked: bool, color: Color) -> void:
	if target == null:
		return
	var marker: Panel = target.get_node_or_null(NodePath(NODE_NAME)) as Panel
	if not marked:
		if marker != null:
			marker.visible = false
		return
	if marker == null:
		marker = Panel.new()
		marker.name = NODE_NAME
		marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marker.focus_mode = Control.FOCUS_NONE
		marker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		target.add_child(marker, false, Node.INTERNAL_MODE_BACK)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(color, FILL_ALPHA)
	style.border_color = color
	style.set_border_width_all(BORDER_WIDTH)
	style.set_corner_radius_all(4)
	marker.add_theme_stylebox_override(&"panel", style)
	marker.visible = true


static func is_marked(target: Control) -> bool:
	if target == null:
		return false
	var marker: Node = target.get_node_or_null(NodePath(NODE_NAME))
	return marker != null and marker.visible
