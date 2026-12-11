@tool
extends Resource
class_name GaisInputIconTheme

@export_category("Paths & Config")
@export_dir var folder_path: String = ""
@export var data_type: String = ".svg"

@export_category("Styles & Fallback")
@export var styles: Array[String] = ["", "_outline"]
## Icon for inputs without their own icon (full file name without extension, e.g. "keyboard_question").
## Empty = no icon, the UI then shows the readable name as text.
@export var unknown_icon: String = ""

func get_full_path(icon_name: String, style_index: int, prefix: String = "") -> String:
	if icon_name == "":
		return get_unknown_path(style_index)
		
	var style_suffix: String = ""
	if style_index >= 0 and style_index < styles.size():
		style_suffix = styles[style_index]
	elif styles.size() > 0:
		style_suffix = styles[0]
		
	var clean_folder: String = folder_path
	if not clean_folder.is_empty() and not clean_folder.ends_with("/"):
		clean_folder += "/"
		
	return clean_folder + prefix + icon_name + style_suffix + data_type

func get_unknown_path(style_index: int) -> String:
	# Without unknown_icon there is no path (also prevents endless recursion with get_full_path)
	if unknown_icon == "":
		return ""
	return get_full_path(unknown_icon, style_index, "")


# ==============================================================================
# --- SHARED HELPERS (RUNTIME) ---
# ==============================================================================

func _resolve_style_index(allowed: Array, request_style: int, fallback: bool) -> int:
	if allowed.is_empty(): 
		return -1
		
	var resolved: int = -1
	
	if request_style >= 0 and request_style < allowed.size():
		if allowed[request_style] != -1:
			resolved = request_style
			
	if resolved == -1 and fallback:
		for i in allowed:
			if i != -1:
				resolved = i
				break
				
	return resolved


# ==============================================================================
# --- NAME FORMATTING (RUNTIME) ---
# ==============================================================================

## Overridden by the child classes.
## Empty string = "the theme knows no name", the GaisDeviceManager then uses the name from the OS.
func get_readable_name(event: InputEvent) -> String:
	return ""

## Formats a dictionary string into readable text
func _format_raw_name(raw_name: String, prefix: String) -> String:
	if raw_name == "": 
		return ""
		
	var clean_name: String = raw_name
	
	# If the prefix is baked into the string (global prefix is empty),
	# cut off the first part (e.g. "playstation_").
	if prefix == "" and clean_name.contains("_"):
		clean_name = clean_name.substr(clean_name.find("_") + 1)
		
	# From here on ALWAYS format (whether "button_a" came straight from the dictionary
	# or "playstation_" was just cut off).
	var parts: PackedStringArray = clean_name.split("_")
	var final_words: PackedStringArray = []
	
	for word: String in parts:
		if word.length() == 1:
			final_words.append(word.to_upper())
		else:
			var formatted_word: String = word.substr(0, 1).to_upper() + word.substr(1).to_lower()
			final_words.append(formatted_word)
			
	return " ".join(final_words)
