extends GaisVisualKeyboardBase
class_name GaisVisualKeyboardMacro

# ==============================================================================
# --- MACRO LAYOUT ---
# ==============================================================================
# F13 to F18 are used, because gamers often map them to G1-G6 in their software.
const MACRO_LAYOUT: Dictionary = {
	-1: [KEY_F13], # Next to Esc
	0:  [KEY_F14], # Next to tilde / number row
	1:  [KEY_F15], # Next to Tab
	2:  [KEY_F16], # Next to Caps Lock
	3:  [KEY_F17], # Next to Shift
	4:  [KEY_F18]  # Next to Ctrl
}

func _ready() -> void:
	super._ready()
	#_build_block()

func _build_block() -> void:
	for child in get_children(): child.queue_free()
		
	var current_y: float = margin_top 
	var max_x: float = margin_left
	
	var active_layout = _prepare_layout(MACRO_LAYOUT)
	
	for row_index: int in active_layout.keys():
		if row_index == -1 and not show_function_row: continue
		if row_index == 0 and show_function_row: current_y += function_row_gap
			
		var current_x: float = margin_left
		var keys_in_row: Array = active_layout[row_index]
		
		for i in range(keys_in_row.size()):
			var key_enum: Key = keys_in_row[i] as Key
			
			# Macro keys usually always have the default weight of 1.0
			var pixel_w: float = base_key_size
			var pixel_h: float = base_key_size
			
			if key_enum == KEY_NONE:
				current_x += pixel_w + gap.x
				continue
				
			# Macro keys do not move between layouts,
			# so hardware code and visual code are identical here.
			_create_button(key_enum, key_enum, Vector2(current_x, current_y), Vector2(pixel_w, pixel_h), true, self)
			current_x += pixel_w + gap.x
			
		if current_x > max_x: max_x = current_x
		current_y += base_key_size + gap.y

	_resize_container(max_x - gap.x + margin_right, current_y - gap.y + margin_bottom)
	
	# Tell the base class that the block is done
	_finalize_build()
