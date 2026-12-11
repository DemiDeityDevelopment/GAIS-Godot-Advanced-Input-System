extends Node
class_name GaisVisualKeyboardAndMouse

# ==============================================================================
# --- KEYBOARD ---
# ==============================================================================
enum KeyboardSize {
	FULL_108,   # 100% with media keys (main, nav, numpad + media)
	FULL_104,   # 100% standard (main, nav, numpad)
	TKL_87,     # Tenkeyless (main, nav - WITHOUT numpad)
	COMPACT_60, # 60% (main only - WITHOUT F keys, nav or numpad)
	MACRO_104,  # 100% + macro column on the far left
	MACRO_108   # 100% + macro column + media keys above the numpad
}

# --- Mouse type ---
enum MouseType {
	NONE,          # Mouse is ignored / hidden completely
	STANDARD,      # 3 buttons + wheel (without side buttons)
	GAMER,         # 5 buttons + wheel (with side buttons)
	GAMER_SWAPPED  # 5 buttons + wheel (side buttons swapped: X1 <-> X2)
}

@export_category("Hardware Setup")
@export var form_factor: KeyboardSize = KeyboardSize.FULL_104
@export var mouse_type: MouseType = MouseType.GAMER

@export_category("Action Highlight Groups")
## Every group marks its actions on keyboard and mouse (color, style, pin with line).
## New group: press "+" and create a new GaisActionHighlightGroup.
@export var highlight_groups: Array[GaisActionHighlightGroup] = []
## Seconds per change for groups with DisplayMode CYCLE
@export var cycle_speed: float = 1.0

const ACTION_GROUP_PIN = preload("uid://bn36a2uaek78m")
## Gap between nested frames (several groups on the same key)
const FRAME_INSET_STEP: int = 5

@export_category("Block References")
@export var block_macro: GaisVisualKeyboardBase
@export var block_main: GaisVisualKeyboardBase
@export var block_nav: GaisVisualKeyboardBase
@export var block_numpad: GaisVisualKeyboardBase
@export var block_mouse: GaisVisualMouse

@export_category("Debug Tools")
@export var debug_hardware_keys: bool = false

var _blocks_to_build: int = 0
var _blocks_finished: int = 0

## Group index -> {action -> array of "families"}; a family = all frame panels of one
## physical key (the Enter key, for example, consists of two panels)
var _grouped_highlight_panels: Dictionary = {}
## Group index -> pin (label in the container)
var _group_pins: Dictionary = {}
## Group index -> all panels of the group (for pulsing)
var _group_panels: Dictionary = {}
var _spawned_panels: Array[Panel] = []
var _cycle_timer: Timer
var _current_cycle_index: int = 0
var _line_overlay: Control
## How many frames already sit on a target: Control -> int
var _frame_counts: Dictionary = {}
var _time: float = 0.0


func _ready() -> void:
	_line_overlay = Control.new()
	_line_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_line_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line_overlay.z_index = 10
	_line_overlay.draw.connect(_draw_connection_lines)
	add_child(_line_overlay)
	
	_setup_and_build_keyboards()


func _process(delta: float) -> void:
	if _grouped_highlight_panels.is_empty():
		return
	_time += delta
	if is_instance_valid(_line_overlay):
		_line_overlay.queue_redraw()
	# Pulse: the opacity of the group panels changes gently
	for index: int in _group_panels.keys():
		var group: GaisActionHighlightGroup = highlight_groups[index]
		var alpha: float = 1.0
		if group.pulse:
			alpha = 0.55 + 0.45 * sin(_time * TAU / maxf(group.pulse_speed, 0.01))
		for panel: Panel in _group_panels[index]:
			if is_instance_valid(panel):
				panel.modulate.a = alpha


func _setup_and_build_keyboards() -> void:
	if block_macro: block_macro.hide()
	if block_main: block_main.hide()
	if block_nav: block_nav.hide()
	if block_numpad: block_numpad.hide()
	if block_mouse: block_mouse.hide()

	var active_blocks: Array[Node] = []

	match form_factor:
		KeyboardSize.FULL_108:
			if block_main: active_blocks.append(block_main)
			if block_nav: active_blocks.append(block_nav)
			if block_numpad:
				block_numpad.show_top_row_keys = true
				active_blocks.append(block_numpad)
		KeyboardSize.FULL_104:
			if block_main: active_blocks.append(block_main)
			if block_nav: active_blocks.append(block_nav)
			if block_numpad:
				block_numpad.show_top_row_keys = false
				active_blocks.append(block_numpad)
		KeyboardSize.TKL_87:
			if block_main: active_blocks.append(block_main)
			if block_nav: active_blocks.append(block_nav)
		KeyboardSize.COMPACT_60:
			if block_main:
				block_main.show_function_row = false
				block_main.show_top_row_keys = false
				active_blocks.append(block_main)
		KeyboardSize.MACRO_104:
			if block_macro: active_blocks.append(block_macro)
			if block_main: active_blocks.append(block_main)
			if block_nav: active_blocks.append(block_nav)
			if block_numpad:
				block_numpad.show_top_row_keys = false
				active_blocks.append(block_numpad)
		KeyboardSize.MACRO_108:
			if block_macro: active_blocks.append(block_macro)
			if block_main: active_blocks.append(block_main)
			if block_nav: active_blocks.append(block_nav)
			if block_numpad:
				block_numpad.show_top_row_keys = true
				active_blocks.append(block_numpad)

	# --- Mouse setup with swap logic ---
	if block_mouse and mouse_type != MouseType.NONE:
		block_mouse.hide_side_buttons = (mouse_type == MouseType.STANDARD)
		block_mouse.swap_thumb_buttons = (mouse_type == MouseType.GAMER_SWAPPED)
		active_blocks.append(block_mouse)

	_blocks_to_build = active_blocks.size()
	_blocks_finished = 0

	for block in active_blocks:
		block.show()
		block.layout_built.connect(_on_block_finished)
		block._build_block()


func _on_block_finished() -> void:
	_blocks_finished += 1
	if _blocks_finished >= _blocks_to_build:
		call_deferred("_apply_highlights")


# ==============================================================================
# --- HIGHLIGHT GROUPS ---
# ==============================================================================
func _apply_highlights() -> void:
	_grouped_highlight_panels.clear()
	_group_panels.clear()
	
	# Unregister old pins (shared ownership, if the pin supports it)
	for pin in _group_pins.values():
		if is_instance_valid(pin) and pin.has_method("unregister_controller"):
			pin.unregister_controller(self)
	_group_pins.clear()
	
	for p in _spawned_panels:
		if is_instance_valid(p):
			p.queue_free()
	_spawned_panels.clear()
	_frame_counts.clear()
	
	var all_blocks: Array = [block_macro, block_main, block_nav, block_numpad]
	if block_mouse and mouse_type != MouseType.NONE:
		all_blocks.append(block_mouse)
	
	var needs_timer: bool = false
	
	for index in range(highlight_groups.size()):
		var group: GaisActionHighlightGroup = highlight_groups[index]
		if group == null or not group.enabled:
			continue
		
		_grouped_highlight_panels[index] = {}
		_group_panels[index] = [] as Array[Panel]
		_create_pin(index, group)
		
		for action_name: String in group.actions:
			var action := StringName(action_name)
			if action == &"" or not InputMap.has_action(action):
				continue
			# One family per physical key (the same key in several blocks = one family)
			var families: Dictionary = {}
			for block in all_blocks:
				if not is_instance_valid(block) or not block.visible:
					continue
				for key_enum in block.registered_buttons.keys():
					for btn in block.registered_buttons[key_enum]:
						var dict_key: String = _match_button(btn, action)
						if dict_key == "":
							continue
						var new_panels: Array[Panel] = _create_highlight_panels(btn, group)
						if not families.has(dict_key):
							families[dict_key] = [] as Array[Panel]
						families[dict_key].append_array(new_panels)
						(_group_panels[index] as Array[Panel]).append_array(new_panels)
			_grouped_highlight_panels[index][action] = families.values()
		
		match group.display_mode:
			GaisActionHighlightGroup.DisplayMode.ALL:
				_show_families(index, 999999)
			GaisActionHighlightGroup.DisplayMode.FIRST:
				_show_families(index, group.max_visible)
			GaisActionHighlightGroup.DisplayMode.CYCLE:
				needs_timer = true
	
	if needs_timer:
		_setup_cycle_timer()
		_update_cycle_display()
	if debug_hardware_keys:
		_print_debug_hierarchy()


## Key of the physical key if the button belongs to the action, otherwise ""
func _match_button(btn: Variant, action: StringName) -> String:
	if not btn is GaisPromptKeyButton:
		return ""
	var event: InputEvent = btn.input_event
	if event is InputEventKey:
		var btn_key: int = event.physical_keycode
		for bound_event in InputMap.action_get_events(action):
			if bound_event is InputEventKey and (bound_event.physical_keycode == btn_key or bound_event.keycode == btn_key):
				return "key_" + str(btn_key)
	elif event is InputEventMouseButton:
		var btn_idx: int = event.button_index
		for bound_event in InputMap.action_get_events(action):
			if bound_event is InputEventMouseButton and bound_event.button_index == btn_idx:
				return "mouse_" + str(btn_idx)
	return ""


func _create_pin(index: int, group: GaisActionHighlightGroup) -> void:
	var container: BoxContainer = group.resolve_container(self)
	if not is_instance_valid(container):
		return
	var pin_name: String = "SharedPin_Group_%d" % index
	var pin: Node = container.get_node_or_null(NodePath(pin_name))
	if not is_instance_valid(pin):
		pin = ACTION_GROUP_PIN.instantiate()
		pin.name = pin_name
		container.add_child(pin)
	pin.setup(group.label if group.label != "" else "Group %d" % index, group.color)
	if pin.has_method("register_controller"):
		pin.register_controller(self)
	_group_pins[index] = pin


## Shows the first count keys per action
func _show_families(index: int, count: int) -> void:
	for action in _grouped_highlight_panels[index].keys():
		var families: Array = _grouped_highlight_panels[index][action]
		for i in range(mini(count, families.size())):
			for p: Panel in families[i]:
				p.show()


func _setup_cycle_timer() -> void:
	if _cycle_timer == null:
		_cycle_timer = Timer.new()
		add_child(_cycle_timer)
		_cycle_timer.timeout.connect(_update_cycle_display)
	_cycle_timer.wait_time = cycle_speed
	_cycle_timer.start()


func _update_cycle_display() -> void:
	for index: int in _grouped_highlight_panels.keys():
		if highlight_groups[index].display_mode != GaisActionHighlightGroup.DisplayMode.CYCLE:
			continue
		for action in _grouped_highlight_panels[index].keys():
			var families: Array = _grouped_highlight_panels[index][action]
			if families.is_empty():
				continue
			for family in families:
				for p: Panel in family:
					p.hide()
			for p: Panel in families[_current_cycle_index % families.size()]:
				p.show()
	_current_cycle_index += 1


# ==============================================================================
# --- FRAME / FILL (Enter key made of two parts, mouse buttons in body shape) ---
# ==============================================================================
func _create_highlight_panels(btn: Control, group: GaisActionHighlightGroup) -> Array[Panel]:
	var panels: Array[Panel] = []
	var w: int = group.frame_width
	var is_enter: bool = false
	var is_dummy: bool = false
	var is_mouse: bool = false
	
	if btn is GaisPromptKeyButton:
		if btn.input_event is InputEventKey:
			if btn.input_event.physical_keycode == KEY_ENTER:
				is_enter = true
				var base_h: float = block_main.base_key_size if block_main else 48.0
				is_dummy = btn.size.y < (base_h * 1.5)
		elif btn.input_event is InputEventMouseButton:
			is_mouse = true
	
	if is_enter and is_dummy:
		# Left part of the L-shaped Enter key: open on the right
		var rect := _create_rect(group, w, 0, w, w, 4, 0, 0, 4)
		_attach_frame(rect, btn, btn, 0)
		panels.append(rect)
	
	elif is_enter and not is_dummy:
		var base_h: float = block_main.base_key_size if block_main else 48.0
		var rect_top := _create_rect(group, 0, w, w, 0, 0, 4, 0, 0)
		_attach_frame(rect_top, btn, btn, 0)
		rect_top.offset_bottom = -(btn.size.y - base_h)
		panels.append(rect_top)
		
		var rect_bottom := _create_rect(group, w, w, 0, w, 0, 0, 4, 4)
		_attach_frame(rect_bottom, btn, btn, 0)
		rect_bottom.offset_top = base_h - w
		panels.append(rect_bottom)
	
	elif is_mouse:
		# Frame in the shape of the mouse button (left area, wheel, side button ...) instead of just around the icon
		var target: Control = btn
		var radii: Array[int] = [8, 8, 8, 8]
		if is_instance_valid(block_mouse):
			var part: Panel = block_mouse.get_part_for_button(btn.input_event.button_index)
			if part != null:
				target = part
				var part_style := part.get_theme_stylebox("panel") as StyleBoxFlat
				if part_style != null:
					radii = [part_style.corner_radius_top_left, part_style.corner_radius_top_right,
						part_style.corner_radius_bottom_right, part_style.corner_radius_bottom_left]
		var inset: int = _next_inset(target, w)
		var rect := _create_rect(group, w, w, w, w,
			maxi(0, radii[0] - inset), maxi(0, radii[1] - inset), maxi(0, radii[2] - inset), maxi(0, radii[3] - inset))
		_attach_frame(rect, target, btn, inset)
		panels.append(rect)
	
	else:
		var inset: int = _next_inset(btn, w)
		var rect := _create_rect(group, w, w, w, w, 4, 4, 4, 4)
		_attach_frame(rect, btn, btn, inset)
		panels.append(rect)
	
	return panels


## Next free inset on this target: 0 for the first frame, then moved inwards
func _next_inset(target: Control, frame_width: int) -> int:
	var count: int = _frame_counts.get(target, 0)
	_frame_counts[target] = count + 1
	return count * maxi(FRAME_INSET_STEP, frame_width + 2)


## Attaches a (hidden) frame to the target, moved inset pixels inwards
func _attach_frame(rect: Panel, target: Control, source_btn: Control, inset: int) -> void:
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.offset_left = inset
	rect.offset_top = inset
	rect.offset_right = -inset
	rect.offset_bottom = -inset
	# Draw above the icons and neighboring parts
	rect.z_index = 2
	# For debug output: which key the frame belongs to (the target is not always the button)
	rect.set_meta("source_button", source_btn)
	rect.hide()
	target.add_child(rect)
	_spawned_panels.append(rect)


## Frame and/or fill depending on the group's style
func _create_rect(group: GaisActionHighlightGroup, b_left: int, b_right: int, b_top: int, b_bottom: int, c_tl: int, c_tr: int, c_br: int, c_bl: int) -> Panel:
	var rect := Panel.new()
	var sb := StyleBoxFlat.new()
	var with_frame: bool = group.style != GaisActionHighlightGroup.HighlightStyle.FILL
	var with_fill: bool = group.style != GaisActionHighlightGroup.HighlightStyle.FRAME
	sb.bg_color = Color(group.color, group.fill_alpha) if with_fill else Color.TRANSPARENT
	sb.border_color = group.color
	sb.border_width_left = b_left if with_frame else 0
	sb.border_width_right = b_right if with_frame else 0
	sb.border_width_top = b_top if with_frame else 0
	sb.border_width_bottom = b_bottom if with_frame else 0
	sb.corner_radius_top_left = c_tl
	sb.corner_radius_top_right = c_tr
	sb.corner_radius_bottom_right = c_br
	sb.corner_radius_bottom_left = c_bl
	rect.add_theme_stylebox_override("panel", sb)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


# ==============================================================================
# --- LINES FROM THE PIN TO THE KEY ---
# ==============================================================================
func _draw_connection_lines() -> void:
	for index: int in _grouped_highlight_panels.keys():
		var group: GaisActionHighlightGroup = highlight_groups[index]
		if not group.show_line or not _group_pins.has(index):
			continue
		var pin: Control = _group_pins[index]
		if not is_instance_valid(pin) or not pin.is_inside_tree():
			continue
		
		var color: Color = Color(group.color, group.line_alpha)
		var pin_rect := Rect2(pin.global_position, pin.size)
		var pin_center: Vector2 = pin_rect.get_center()
		
		for action in _grouped_highlight_panels[index].keys():
			for family in _grouped_highlight_panels[index][action]:
				var combined_rect := Rect2()
				var has_visible_panel: bool = false
				for p: Panel in family:
					if is_instance_valid(p) and p.visible:
						var r := Rect2(p.global_position, p.size)
						combined_rect = r if not has_visible_panel else combined_rect.merge(r)
						has_visible_panel = true
				if not has_visible_panel:
					continue
				var start_global: Vector2 = _get_closest_edge_midpoint(pin_rect, combined_rect.get_center())
				var end_global: Vector2 = _get_closest_edge_midpoint(combined_rect, pin_center)
				# With a single frame with rounded corners the edge midpoint may lie in a
				# corner outside the visible line -> pull the point onto the corner arc
				if family.size() == 1 and is_instance_valid(family[0]):
					end_global = _snap_to_rounded_outline(family[0], combined_rect, end_global)
				_line_overlay.draw_line(start_global - _line_overlay.global_position, end_global - _line_overlay.global_position, color, group.line_width, true)


func _get_closest_edge_midpoint(rect: Rect2, target: Vector2) -> Vector2:
	var center = rect.get_center()
	var half_size = rect.size / 2.0
	
	if half_size.x == 0 or half_size.y == 0:
		return center
		
	var rel = target - center
	var rel_norm = Vector2(rel.x / half_size.x, rel.y / half_size.y)
	
	if abs(rel_norm.x) > abs(rel_norm.y):
		if rel.x > 0:
			return Vector2(rect.end.x, center.y)
		else:
			return Vector2(rect.position.x, center.y)
	else:
		if rel.y > 0:
			return Vector2(center.x, rect.end.y)
		else:
			return Vector2(center.x, rect.position.y)


## If point lies in a rounded corner of the panel, it is moved onto the visible corner arc.
## The radii are reduced like in StyleBoxFlat when two corners together are longer than the side.
func _snap_to_rounded_outline(panel: Panel, rect: Rect2, point: Vector2) -> Vector2:
	var sb := panel.get_theme_stylebox("panel") as StyleBoxFlat
	if sb == null:
		return point
	var scale_factor: Vector2 = panel.get_global_transform().get_scale()
	# Order: top left, top right, bottom right, bottom left
	var raw: Array[float] = [sb.corner_radius_top_left * scale_factor.x, sb.corner_radius_top_right * scale_factor.x,
		sb.corner_radius_bottom_right * scale_factor.x, sb.corner_radius_bottom_left * scale_factor.x]
	var radii: Array[float] = raw.duplicate()
	# Sides: top (0,1), right (1,2), bottom (2,3), left (3,0)
	var sides: Array = [[0, 1, rect.size.x], [1, 2, rect.size.y], [2, 3, rect.size.x], [3, 0, rect.size.y]]
	for side: Array in sides:
		var a: int = side[0]
		var b: int = side[1]
		var length: float = side[2]
		if raw[a] + raw[b] > length and raw[a] + raw[b] > 0.0:
			var factor: float = length / (raw[a] + raw[b])
			radii[a] = minf(radii[a], raw[a] * factor)
			radii[b] = minf(radii[b], raw[b] * factor)
	
	var corners: Array[Vector2] = [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	var inward: Array[Vector2] = [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]
	for i in range(4):
		var r: float = radii[i]
		if r <= 0.5:
			continue
		var center: Vector2 = corners[i] + inward[i] * r
		var offset: Vector2 = point - center
		# Only if the point is in the corner square outside the arc center
		if offset.x * inward[i].x <= 0.0 and offset.y * inward[i].y <= 0.0:
			if offset.length() > r:
				return center + offset.normalized() * r
	return point


func _get_closest_point_on_rect(rect: Rect2, target: Vector2) -> Vector2:
	return Vector2(
		clampf(target.x, rect.position.x, rect.end.x),
		clampf(target.y, rect.position.y, rect.end.y)
	)

# ==============================================================================
# --- HARDWARE DEBUGGER (KEYS + MOUSE) ---
# ==============================================================================
func _input(event: InputEvent) -> void:
	if not debug_hardware_keys:
		return
	
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		var phys_code: int = event.physical_keycode
		var log_code: int = event.keycode
		print("=====================================================")
		print("🔍 KEYBOARD DEBUGGER")
		print("🖲️ Physical (plastic) : ", OS.get_keycode_string(phys_code) if phys_code != 0 else "NONE", " (Code: ", phys_code, ")")
		print("🧠 Logical (OS/layout): ", OS.get_keycode_string(log_code) if log_code != 0 else "NONE", " (Code: ", log_code, ")")
		_print_debug_hierarchy()
	
	elif event is InputEventMouseButton and event.is_pressed():
		print("=====================================================")
		print("🔍 MOUSE DEBUGGER")
		print("🖲️ Physical button code : ", event.button_index)


func _print_debug_hierarchy() -> void:
	print("-----------------------------------------------------")
	if _grouped_highlight_panels.is_empty():
		print("   No groups marked as active.")
	else:
		for index: int in _grouped_highlight_panels.keys():
			var group: GaisActionHighlightGroup = highlight_groups[index]
			print("   📦 Group ", index, " '", group.label, "' (", GaisActionHighlightGroup.DisplayMode.keys()[group.display_mode], ")")
			for action in _grouped_highlight_panels[index].keys():
				var mapped_inputs: PackedStringArray = []
				for family in _grouped_highlight_panels[index][action]:
					if family.is_empty():
						continue
					var first_panel: Panel = family[0]
					var btn = first_panel.get_meta("source_button", first_panel.get_parent()) as GaisPromptKeyButton
					if not is_instance_valid(btn):
						continue
					if btn.input_event is InputEventKey:
						var e_code: int = btn.input_event.physical_keycode
						if e_code == 0:
							e_code = btn.input_event.keycode
						mapped_inputs.append(OS.get_keycode_string(e_code))
					elif btn.input_event is InputEventMouseButton:
						mapped_inputs.append("MouseBtn: " + str(btn.input_event.button_index))
				print("     └─ ['", action, "'] -> Hardware: ", ", ".join(mapped_inputs))
	print("=====================================================")
