@tool
extends Resource
class_name InputIconTheme

@export_category("Paths & Config")
@export_dir var folder_path: String = ""
@export var data_type: String = ".svg"

@export_category("Styles & Fallback")
@export var styles: Array[String] = ["", "_outline"]
@export var unknown_icon: String = "unknown"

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
	return get_full_path(unknown_icon, style_index, "")


# ==============================================================================
# --- BASE TOOLS (VERERBT AN CONTROLLER & KEYBOARD) ---
# ==============================================================================

func _get_all_svgs() -> Array[String]:
	if folder_path == "": return []
	var dir := DirAccess.open(folder_path)
	if dir == null: 
		printerr("ThemeBuilder ERROR: Pfad konnte nicht geöffnet werden: ", folder_path)
		return []
		
	var all: Array[String] = []
	var files := DirAccess.get_files_at(folder_path)
	for file in files:
		if file.ends_with(data_type):
			all.append(file)
	if all.size() == 0:
		printerr("ThemeBuilder WARNING: Ordner gefunden, aber keine '", data_type, "' Dateien enthalten!")
	return all


func _analyze_folder() -> void:
	if folder_path == "":
		printerr("ThemeBuilder: Please assign 'folder_path' first!")
		return
		
	var svgs := _get_all_svgs()
	
	# --- 1. PREFIX ANALYSE ---
	var prefix_counts = {}
	for f in svgs:
		var p = f.split("_")[0] + "_"
		prefix_counts[p] = prefix_counts.get(p, 0) + 1
		
	var dominant_prefix = ""
	var max_c = 0
	for p in prefix_counts:
		if prefix_counts[p] > max_c:
			max_c = prefix_counts[p]
			dominant_prefix = p
			
	print("\n=======================================================")
	print("🛠️ 1. FOLDER ANALYSIS: ", self.resource_path.get_file())
	print("=======================================================")
	print("📊 DATA: Found ", svgs.size(), " icons.")
	print("\n🔍 PREFIXES DETECTED:")
	for p in prefix_counts:
		print("   - '", p, "' (", prefix_counts[p], "x found)")
	print("\n💡 RECOMMENDED PREFIX: '", dominant_prefix, "'")
	
	# --- 2. STYLE ANALYSE ---
	var core_names = []
	for f in svgs:
		var c = f.replace(data_type, "")
		if dominant_prefix != "" and c.begins_with(dominant_prefix):
			c = c.substr(dominant_prefix.length())
		core_names.append(c)
		
	var suffix_counts = {}
	for f1 in core_names:
		for f2 in core_names:
			if f1 != f2 and f2.begins_with(f1 + "_"):
				var diff = f2.substr(f1.length())
				suffix_counts[diff] = suffix_counts.get(diff, 0) + 1
				
	var valid_styles = []
	for k in suffix_counts.keys():
		if suffix_counts[k] > 1:
			valid_styles.append(k)
			
	valid_styles.sort_custom(func(a, b): return suffix_counts[a] > suffix_counts[b])
	
	print("\n🎨 STYLES DETECTED:")
	print("   ✅ '\"\"' (Base Style) - Detected")
	for s in valid_styles:
		var count = suffix_counts[s]
		if count < 5:
			print("   ⚠️ '", s, "' (", count, "x) - Warning: < 5 found")
		else:
			print("   ✅ '", s, "' (", count, "x) - Valid Style")
			
	# --- 3. BASE ICONS & SUPPORTED STYLES ---
	var base_icon_to_styles = {}
	for f in core_names:
		var matched_style = ""
		var base_name = f
		
		for s in valid_styles:
			if f.ends_with(s):
				var potential_base = f.substr(0, f.length() - s.length())
				if core_names.has(potential_base):
					if s.length() > matched_style.length():
						matched_style = s
						base_name = potential_base
						
		if not base_icon_to_styles.has(base_name):
			base_icon_to_styles[base_name] = []
			
		var style_str = '""' if matched_style == "" else '"' + matched_style + '"'
		if not base_icon_to_styles[base_name].has(style_str):
			base_icon_to_styles[base_name].append(style_str)
			
	print("\n📦 AVAILABLE BASE ICONS IN FOLDER:")
	var base_keys = base_icon_to_styles.keys()
	base_keys.sort()
	for base in base_keys:
		var slist = base_icon_to_styles[base]
		if slist.has('""'):
			slist.erase('""')
			slist.insert(0, '""')
		print("   - '", base, "' -> ", ", ".join(slist))
		
	print("\n   -> Preview Complete! Click 'Apply & Save' to write changes.")
	print("=======================================================\n")


func _update_styles_from_folder(svgs: Array[String], dominant_prefix: String) -> void:
	var core_names = []
	for f in svgs:
		var c = f.replace(data_type, "")
		if dominant_prefix != "" and c.begins_with(dominant_prefix):
			c = c.substr(dominant_prefix.length())
		core_names.append(c)
		
	var suffix_counts = {}
	for f1 in core_names:
		for f2 in core_names:
			if f1 != f2 and f2.begins_with(f1 + "_"):
				var diff = f2.substr(f1.length())
				suffix_counts[diff] = suffix_counts.get(diff, 0) + 1
				
	var valid_styles = []
	for k in suffix_counts.keys():
		if suffix_counts[k] > 1:
			valid_styles.append(k)
			
	valid_styles.sort_custom(func(a, b): return suffix_counts[a] > suffix_counts[b])
	
	valid_styles.insert(0, "") 
	self.styles.assign(valid_styles)
	print("   [+] Auto-Assigned Styles Array: ", self.styles)
	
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
# --- SHARED HELPERS (TOOLS / MANAGEMENT) ---
# ==============================================================================

func _get_dominant_prefix(svgs: Array[String]) -> String:
	var prefix_counts = {}
	for f in svgs:
		var p = f.split("_")[0] + "_"
		prefix_counts[p] = prefix_counts.get(p, 0) + 1
		
	var dominant = ""
	var max_c = 0
	for p in prefix_counts:
		if prefix_counts[p] > max_c:
			max_c = prefix_counts[p]
			dominant = p
			
	return dominant


func _generate_basic_map(source_dict: Dictionary, prefix: String, svgs: Array[String]) -> Dictionary:
	var new_styles: Dictionary = {}
	for k in source_dict:
		var mapping: Array[int] = []
		var val: String = source_dict[k]
		var found_strings: Array[String] = []
		var any_found: bool = false
		
		if val != "":
			for i in range(styles.size()):
				var expected = prefix + val + styles[i] + data_type
				if svgs.has(expected):
					mapping.append(i)
					found_strings.append('"' + expected + '"')
					any_found = true
				else:
					mapping.append(-1)
					
			if not any_found:
				print("   ⚠️ WARNING: No file found for '", val, "'")
			else:
				print("   - '", val, "' -> ", ", ".join(found_strings))
				
		new_styles[k] = mapping
	return new_styles


# ==============================================================================
# --- SHARED HELPERS (BAKE & EXTRACT) ---
# ==============================================================================

## Backt ein Prefix sicher in ein Dictionary (unterstützt Strings und Arrays)
func _shared_bake_prefix(dict: Dictionary, prefix: String, type_name: String) -> String:
	if prefix == "": return ""
	if not prefix.ends_with("_"):
		print("   ⚠️ ERROR: ", type_name, " Prefix '", prefix, "' must end with '_'. Baking skipped!")
		return prefix
		
	for k in dict.keys():
		var val = dict[k]
		if typeof(val) == TYPE_STRING:
			if val != "": dict[k] = prefix + val
		elif typeof(val) == TYPE_PACKED_STRING_ARRAY or typeof(val) == TYPE_ARRAY:
			for i in range(val.size()):
				if val[i] != "": val[i] = prefix + val[i]
			dict[k] = val
			
	print("   [+] Baked '", prefix, "' into ", type_name, ".")
	return "" # Gibt einen leeren String zurück, um das Editor-Feld zu leeren


## Extrahiert das häufigste Prefix aus einem Dictionary (unterstützt Strings und Arrays)
func _shared_extract_prefix(dict: Dictionary, type_name: String) -> String:
	var all_strings: Array[String] = []
	
	# Sammle alle existierenden Strings (egal ob flach oder im Array)
	for val in dict.values():
		if typeof(val) == TYPE_STRING:
			if val != "": all_strings.append(val)
		elif typeof(val) == TYPE_PACKED_STRING_ARRAY or typeof(val) == TYPE_ARRAY:
			for s in val:
				if typeof(s) == TYPE_STRING and s != "": all_strings.append(s)
				
	var pref = _find_common_prefix(all_strings)
	
	# Wenn ein Prefix gefunden wurde, aus allen Elementen herausschneiden
	if pref != "":
		for k in dict.keys():
			var val = dict[k]
			if typeof(val) == TYPE_STRING:
				if val != "": dict[k] = val.trim_prefix(pref)
			elif typeof(val) == TYPE_PACKED_STRING_ARRAY or typeof(val) == TYPE_ARRAY:
				for i in range(val.size()):
					if val[i] != "": val[i] = val[i].trim_prefix(pref)
				dict[k] = val
		print("   [+] Extracted '", pref, "' from ", type_name, ".")
		
	return pref


func _find_common_prefix(strings: Array[String]) -> String:
	if strings.is_empty(): return ""
	
	var common = strings[0]
	for s in strings:
		while not s.begins_with(common) and common.length() > 0:
			common = common.substr(0, common.length() - 1)
			
	if common.contains("_"):
		common = common.substr(0, common.rfind("_") + 1)
	else:
		common = "" 
		
	return common


# ==============================================================================
# --- NAME FORMATTING (RUNTIME) ---
# ==============================================================================

## Wird von den Child-Klassen überschrieben
func get_readable_name(event: InputEvent) -> String:
	return unknown_icon

## Formatiert einen Dictionary-String in schönen Text
func _format_raw_name(raw_name: String, prefix: String) -> String:
	if raw_name == "": 
		return unknown_icon
		
	var clean_name: String = raw_name
	
	# Wenn das Prefix fest in den String eingebacken ist (globales Prefix ist leer),
	# schneiden wir den ersten Teil (z.B. "playstation_") ab.
	if prefix == "" and clean_name.contains("_"):
		clean_name = clean_name.substr(clean_name.find("_") + 1)
		
	# Ab hier wird IMMER formatiert (egal ob "button_a" direkt aus dem Dictionary kam
	# oder wir gerade "playstation_" abgeschnitten haben).
	var parts: PackedStringArray = clean_name.split("_")
	var final_words: PackedStringArray = []
	
	for word: String in parts:
		if word.length() == 1:
			final_words.append(word.to_upper())
		else:
			var formatted_word: String = word.substr(0, 1).to_upper() + word.substr(1).to_lower()
			final_words.append(formatted_word)
			
	return " ".join(final_words)
