extends Label
class_name ActionGroupPin

func setup(group_text: String, color: Color) -> void:
	text = group_text
	
	# Blueprint Styling generieren
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.bg_color.a = 0.2 # Leicht transparent
	sb.border_color = color # Fette Kante
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	
	add_theme_stylebox_override("normal", sb)
	
	# Dynamische Schriftfarbe für perfekten Kontrast
	if color.get_luminance() > 0.6:
		add_theme_color_override("font_color", Color.BLACK)
	else:
		add_theme_color_override("font_color", Color.WHITE)
