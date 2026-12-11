extends Label
class_name GaisActionGroupPin

func setup(group_text: String, color: Color) -> void:
	text = group_text
	
	# Build the blueprint style
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.bg_color.a = 0.2 # Slightly transparent
	sb.border_color = color # Bold border
	sb.set_border_width_all(2) # Without a width the border would be invisible
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	
	add_theme_stylebox_override("normal", sb)
	
	# Dynamic font color for good contrast
	if color.get_luminance() > 0.6:
		add_theme_color_override("font_color", Color.BLACK)
	else:
		add_theme_color_override("font_color", Color.WHITE)
