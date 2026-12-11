extends GaisVisualKeyboardBase
class_name GaisVisualKeyboardNumpad

var numpad_layout: Dictionary[int, Array] = {
	-1: [KEY_MEDIAPREVIOUS, KEY_MEDIAPLAY, KEY_MEDIASTOP, KEY_MEDIANEXT] as Array[Key],
	0:  [KEY_NUMLOCK, KEY_KP_DIVIDE, KEY_KP_MULTIPLY, KEY_KP_SUBTRACT] as Array[Key],
	1:  [KEY_KP_7, KEY_KP_8, KEY_KP_9, KEY_KP_ADD] as Array[Key],
	2:  [KEY_KP_4, KEY_KP_5, KEY_KP_6, KEY_KP_ADD] as Array[Key], 
	3:  [KEY_KP_1, KEY_KP_2, KEY_KP_3, KEY_KP_ENTER] as Array[Key],
	4:  [KEY_KP_0, KEY_KP_PERIOD, KEY_KP_ENTER] as Array[Key]     
}

func _ready() -> void:
	super._ready()
	#_build_block()

func _build_block() -> void:
	for child in get_children(): child.queue_free()
		
	var current_y: float = margin_top
	var max_x: float = margin_left
	
	var active_layout = _prepare_layout(numpad_layout)
	
	for row_index: int in active_layout.keys():
		if row_index == -1 and not show_function_row: continue
		if row_index == 0 and show_function_row: current_y += function_row_gap
			
		var current_x: float = margin_left
		var keys_in_row: Array[Key] = active_layout[row_index]
		
		for i in range(keys_in_row.size()):
			var key_enum: Key = keys_in_row[i]
			var weight: float = key_weights.get(key_enum, 1.0)
			var height: float = 1.0
			
			if (row_index == 2 and key_enum == KEY_KP_ADD) or (row_index == 4 and key_enum == KEY_KP_ENTER):
				continue
				
			if key_enum == KEY_KP_ADD or key_enum == KEY_KP_ENTER:
				height = 2.0 
			
			var pixel_w: float = (weight * base_key_size) + ((weight - 1.0) * gap.x)
			var pixel_h: float = (height * base_key_size) + ((height - 1.0) * gap.y)
			
			if key_enum == KEY_NONE:
				current_x += pixel_w + gap.x
				continue
				
			_create_button(key_enum, key_enum, Vector2(current_x, current_y), Vector2(pixel_w, pixel_h), true, self)
			current_x += pixel_w + gap.x
			
		if current_x > max_x: max_x = current_x
		current_y += base_key_size + gap.y

	_resize_container(max_x - gap.x + margin_right, current_y - gap.y + margin_bottom)
	_finalize_build()
