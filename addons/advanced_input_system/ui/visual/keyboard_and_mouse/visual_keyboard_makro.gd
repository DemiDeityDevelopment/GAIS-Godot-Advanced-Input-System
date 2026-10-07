extends VisualKeyboardBase
class_name VisualKeyboardMakro

# ==============================================================================
# --- MACRO LAYOUT ---
# ==============================================================================
# Wir nutzen F13 bis F18, da Gamer diese Tasten in ihrer Software oft auf G1-G6 legen.
const MACRO_LAYOUT: Dictionary = {
	-1: [KEY_F13], # Neben ESC
	0:  [KEY_F14], # Neben Tilde / Zahlenreihe
	1:  [KEY_F15], # Neben Tab
	2:  [KEY_F16], # Neben CapsLock
	3:  [KEY_F17], # Neben Shift
	4:  [KEY_F18]  # Neben Strg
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
			
			# Makro-Tasten haben in der Regel immer das Standard-Gewicht von 1.0
			var pixel_w: float = base_key_size
			var pixel_h: float = base_key_size
			
			if key_enum == KEY_NONE:
				current_x += pixel_w + gap.x
				continue
				
			# Da sich Makro-Tasten international nicht verschieben, 
			# sind Hardware-Code und Visual-Code hier identisch.
			_create_button(key_enum, key_enum, Vector2(current_x, current_y), Vector2(pixel_w, pixel_h), true, self)
			current_x += pixel_w + gap.x
			
		if current_x > max_x: max_x = current_x
		current_y += base_key_size + gap.y

	_resize_container(max_x - gap.x + margin_right, current_y - gap.y + margin_bottom)
	
	# Meldet der Base-Class, dass der Block fertig ist
	_finalize_build()
