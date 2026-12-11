class_name GaisIconThemeTools
extends RefCounted

## Helper functions for building icon themes (used by the Icon Theme Editor in demo/).
## Replaces the old tool buttons in the theme resources. Nothing here is needed at runtime.

## Share of all files that must be "base + suffix" for the suffix to be suggested as a style.
## Keeps direction/part suffixes like "_left", "_up" or "_press" out of the style list.
const STYLE_MIN_SHARE: float = 0.2


## The mapping groups of a theme: which dictionary uses which prefix and style map.
## paired = true for stick axes (two names per entry: negative, positive).
static func get_groups(theme: GaisInputIconTheme) -> Array[Dictionary]:
	var groups: Array[Dictionary] = []
	if theme is GaisControllerIconTheme:
		groups.append({"title": "Buttons", "dict": "buttons", "prefix": "button_prefix", "styles": "button_styles", "paired": false})
		groups.append({"title": "Sticks", "dict": "axes", "prefix": "axis_prefix", "styles": "axis_styles", "paired": true})
		groups.append({"title": "Triggers", "dict": "triggers", "prefix": "trigger_prefix", "styles": "trigger_styles", "paired": false})
	elif theme is GaisVRIconTheme:
		groups.append({"title": "Left hand", "dict": "left_inputs", "prefix": "left_prefix", "styles": "left_input_styles", "paired": false})
		groups.append({"title": "Left hand axes", "dict": "left_axes", "prefix": "left_axis_prefix", "styles": "left_axis_styles", "paired": true})
		groups.append({"title": "Right hand", "dict": "right_inputs", "prefix": "right_prefix", "styles": "right_input_styles", "paired": false})
		groups.append({"title": "Right hand axes", "dict": "right_axes", "prefix": "right_axis_prefix", "styles": "right_axis_styles", "paired": true})
	elif theme is GaisKeyboardIconTheme:
		groups.append({"title": "Keys", "dict": "keys", "prefix": "key_prefix", "styles": "key_styles", "paired": false})
		groups.append({"title": "Mouse buttons", "dict": "mouse_buttons", "prefix": "mouse_prefix", "styles": "mouse_styles", "paired": false})
	return groups


## All icon file names (with extension) in the theme folder that match its data type.
static func list_icon_files(theme: GaisInputIconTheme) -> PackedStringArray:
	var result := PackedStringArray()
	if theme.folder_path == "" or not DirAccess.dir_exists_absolute(theme.folder_path):
		return result
	for file: String in DirAccess.get_files_at(theme.folder_path):
		if file.ends_with(theme.data_type):
			result.append(file)
	return result


# ==============================================================================
# --- STYLE MAPS ---
# ==============================================================================

## Rebuilds every style map from the files in the folder.
## Returns the names that have no file in any style.
static func generate_style_maps(theme: GaisInputIconTheme) -> PackedStringArray:
	var files: PackedStringArray = list_icon_files(theme)
	var missing := PackedStringArray()
	
	for group: Dictionary in get_groups(theme):
		var dict: Dictionary = theme.get(group["dict"])
		var prefix: String = theme.get(group["prefix"])
		var new_map: Dictionary = {}
		for key in dict.keys():
			var names: Array = Array(dict[key]) if group["paired"] else [dict[key]]
			var mapping: Array = []
			# Paired entries are stored interleaved per style: [neg0, pos0, neg1, pos1, ...]
			var any_name: bool = false
			for i in range(theme.styles.size()):
				for icon_name: String in names:
					if icon_name == "":
						if group["paired"]:
							mapping.append(-1)
						continue
					any_name = true
					mapping.append(i if files.has(prefix + icon_name + theme.styles[i] + theme.data_type) else -1)
			if not group["paired"] and not any_name:
				mapping.clear()
			for icon_name: String in names:
				if icon_name != "" and not _has_any_style(theme, files, prefix + icon_name):
					missing.append(prefix + icon_name)
			new_map[key] = mapping
		(theme.get(group["styles"]) as Dictionary).assign(new_map)
	return missing


static func _has_any_style(theme: GaisInputIconTheme, files: PackedStringArray, full_name: String) -> bool:
	for style: String in theme.styles:
		if files.has(full_name + style + theme.data_type):
			return true
	return false


# ==============================================================================
# --- FOLDER ANALYSIS ---
# ==============================================================================

## Looks at the folder and returns:
##   files:     number of icon files
##   prefixes:  {"xbox_": 98, ...} first word of the file names, most common first
##   styles:    [{"suffix": "_outline", "count": 40, "share": 0.8}, ...] style candidates, best first
##   unused:    files that no entry of the theme uses (in any style)
static func analyze(theme: GaisInputIconTheme) -> Dictionary:
	var files: PackedStringArray = list_icon_files(theme)
	var names := PackedStringArray()
	for file: String in files:
		names.append(file.trim_suffix(theme.data_type))
	
	# --- Prefixes ---
	var prefix_counts: Dictionary = {}
	for n: String in names:
		if n.contains("_"):
			var p: String = n.get_slice("_", 0) + "_"
			prefix_counts[p] = prefix_counts.get(p, 0) + 1
	var prefix_list: Array = prefix_counts.keys()
	prefix_list.sort_custom(func(a, b): return prefix_counts[a] > prefix_counts[b])
	var prefixes: Dictionary = {}
	for p in prefix_list:
		prefixes[p] = prefix_counts[p]
	
	# --- Style candidates: suffix S where both "X" and "X+S" exist ---
	var name_set: Dictionary = {}
	for n: String in names:
		name_set[n] = true
	var suffix_counts: Dictionary = {}
	for n: String in names:
		var parts: PackedStringArray = n.split("_")
		# try every "_..." ending of the name as a suffix
		for cut in range(1, parts.size()):
			var base: String = "_".join(parts.slice(0, cut))
			if name_set.has(base):
				var suffix: String = n.substr(base.length())
				suffix_counts[suffix] = suffix_counts.get(suffix, 0) + 1
	
	# share = how many of all files are "base + this suffix"
	var total: int = maxi(1, names.size())
	var styles: Array[Dictionary] = []
	for suffix: String in suffix_counts.keys():
		var count: int = suffix_counts[suffix]
		if count < 2:
			continue
		styles.append({"suffix": suffix, "count": count, "share": float(count) / float(total)})
	styles.sort_custom(func(a, b): return a["count"] > b["count"])
	
	# --- Files no entry uses ---
	var used: Dictionary = {}
	for group: Dictionary in get_groups(theme):
		var dict: Dictionary = theme.get(group["dict"])
		var prefix: String = theme.get(group["prefix"])
		for value in dict.values():
			var entry_names: Array = Array(value) if group["paired"] else [value]
			for icon_name: String in entry_names:
				if icon_name == "":
					continue
				for style: String in theme.styles:
					used[prefix + icon_name + style + theme.data_type] = true
	var unused := PackedStringArray()
	for file: String in files:
		if not used.has(file):
			unused.append(file)
	
	return {"files": files.size(), "prefixes": prefixes, "styles": styles, "unused": unused}


## Style list suggested by analyze(): "" plus every suffix with enough share.
static func suggest_styles(analysis: Dictionary) -> Array[String]:
	var result: Array[String] = [""]
	for candidate: Dictionary in analysis["styles"]:
		if candidate["share"] >= STYLE_MIN_SHARE:
			result.append(candidate["suffix"])
	return result


# ==============================================================================
# --- PREFIX: BAKE & EXTRACT ---
# ==============================================================================

## Moves the group prefix into every name ("button_a" + "xbox_" -> "xbox_button_a") and clears the prefix.
static func bake_prefix(theme: GaisInputIconTheme, group: Dictionary) -> String:
	var prefix: String = theme.get(group["prefix"])
	if prefix == "":
		return "Nothing to bake: the prefix is empty."
	var dict: Dictionary = theme.get(group["dict"])
	for key in dict.keys():
		dict[key] = _map_names(dict[key], func(n: String) -> String: return prefix + n)
	theme.set(group["prefix"], "")
	return "Baked '%s' into %s." % [prefix, group["title"]]


## Finds the common start of all names (up to the last "_"), cuts it off and adds it to the prefix.
static func extract_prefix(theme: GaisInputIconTheme, group: Dictionary) -> String:
	var dict: Dictionary = theme.get(group["dict"])
	var all_names: Array[String] = []
	for value in dict.values():
		for n: String in (Array(value) if group["paired"] else [value]):
			if n != "":
				all_names.append(n)
	var common: String = _common_prefix(all_names)
	if common == "":
		return "No common prefix found in %s." % group["title"]
	for key in dict.keys():
		dict[key] = _map_names(dict[key], func(n: String) -> String: return n.trim_prefix(common))
	theme.set(group["prefix"], String(theme.get(group["prefix"])) + common)
	return "Extracted '%s' from %s." % [common, group["title"]]


static func _map_names(value: Variant, change: Callable) -> Variant:
	if value is String:
		return change.call(value) if value != "" else value
	var arr := PackedStringArray(value)
	for i in range(arr.size()):
		if arr[i] != "":
			arr[i] = change.call(arr[i])
	return arr


static func _common_prefix(strings: Array[String]) -> String:
	if strings.is_empty():
		return ""
	var common: String = strings[0]
	for s: String in strings:
		while not s.begins_with(common) and common.length() > 0:
			common = common.left(-1)
	# Only cut at a word border ("xbox_button_" not "xbox_butt")
	var last: int = common.rfind("_")
	return common.substr(0, last + 1) if last >= 0 else ""


# ==============================================================================
# --- AUTO-MAP ---
# ==============================================================================

## Name parts that are tried in order for each controller input. A file matches when its name
## (without prefix and style) is exactly the part or ends with "_" + part ("xbox_button_a" ~ "button_a").
## JOY_BUTTON_A/B/X/Y are the POSITIONS bottom/right/left/top (Xbox layout).
const BUTTON_CANDIDATES: Dictionary = {
	JOY_BUTTON_A: ["button_a", "button_cross", "cross"],
	JOY_BUTTON_B: ["button_b", "button_circle", "circle"],
	JOY_BUTTON_X: ["button_x", "button_square", "square"],
	JOY_BUTTON_Y: ["button_y", "button_triangle", "triangle"],
	JOY_BUTTON_BACK: ["button_view", "view", "button_back", "back", "button_create", "create", "button_select", "select", "button_minus", "minus", "button_share"],
	JOY_BUTTON_GUIDE: ["guide", "button_guide", "button_home", "home"],
	JOY_BUTTON_START: ["button_menu", "menu", "button_options", "options", "button_start", "start", "button_plus", "plus"],
	JOY_BUTTON_LEFT_STICK: ["stick_l_press", "button_l3", "l3", "ls"],
	JOY_BUTTON_RIGHT_STICK: ["stick_r_press", "button_r3", "r3", "rs"],
	JOY_BUTTON_LEFT_SHOULDER: ["lb", "button_lb", "button_l1", "trigger_l1", "l1", "button_l"],
	JOY_BUTTON_RIGHT_SHOULDER: ["rb", "button_rb", "button_r1", "trigger_r1", "r1", "button_r"],
	JOY_BUTTON_DPAD_UP: ["dpad_up"],
	JOY_BUTTON_DPAD_DOWN: ["dpad_down"],
	JOY_BUTTON_DPAD_LEFT: ["dpad_left"],
	JOY_BUTTON_DPAD_RIGHT: ["dpad_right"],
	JOY_BUTTON_MISC1: ["button_share", "share", "button_mute", "mute", "button_capture", "capture", "button_quickaccess"],
	JOY_BUTTON_PADDLE1: ["elite_paddle_top_right", "paddle_top_right", "button_r4", "r4"],
	JOY_BUTTON_PADDLE2: ["elite_paddle_top_left", "paddle_top_left", "button_l4", "l4"],
	JOY_BUTTON_PADDLE3: ["elite_paddle_bottom_right", "paddle_bottom_right", "button_r5", "r5"],
	JOY_BUTTON_PADDLE4: ["elite_paddle_bottom_left", "paddle_bottom_left", "button_l5", "l5"],
	JOY_BUTTON_TOUCHPAD: ["touchpad", "button_touchpad"],
}
## [negative direction candidates, positive direction candidates]
const AXIS_CANDIDATES: Dictionary = {
	JOY_AXIS_LEFT_X: [["stick_l_left", "l_left"], ["stick_l_right", "l_right"]],
	JOY_AXIS_LEFT_Y: [["stick_l_up", "l_up"], ["stick_l_down", "l_down"]],
	JOY_AXIS_RIGHT_X: [["stick_r_left", "r_left"], ["stick_r_right", "r_right"]],
	JOY_AXIS_RIGHT_Y: [["stick_r_up", "r_up"], ["stick_r_down", "r_down"]],
}
const TRIGGER_CANDIDATES: Dictionary = {
	JOY_AXIS_TRIGGER_LEFT: ["lt", "button_lt", "trigger_l2", "button_l2", "l2", "button_zl", "zl"],
	JOY_AXIS_TRIGGER_RIGHT: ["rt", "button_rt", "trigger_r2", "button_r2", "r2", "button_zr", "zr"],
}
const MOUSE_CANDIDATES: Dictionary = {
	MOUSE_BUTTON_LEFT: ["left"], MOUSE_BUTTON_RIGHT: ["right"], MOUSE_BUTTON_MIDDLE: ["scroll", "middle"],
	MOUSE_BUTTON_WHEEL_UP: ["scroll_up"], MOUSE_BUTTON_WHEEL_DOWN: ["scroll_down"],
	MOUSE_BUTTON_WHEEL_LEFT: ["scroll_left", "horizontal"], MOUSE_BUTTON_WHEEL_RIGHT: ["scroll_right", "horizontal"],
	MOUSE_BUTTON_XBUTTON1: ["side_back"], MOUSE_BUTTON_XBUTTON2: ["side_forward"],
}


## VR: candidates per action name. {side} = "left"/"right", {s} = "l"/"r".
## A value can also be {"left": [...], "right": [...]} when the hands differ (Quest: X/Y left, A/B right).
const VR_INPUT_CANDIDATES: Dictionary = {
	"trigger": ["trigger_{side}", "button_{s}2", "{s}t", "trigger"],
	"grip": ["grip_{side}", "{s}g", "grip_{s}", "grip"],
	"bumper": ["button_{s}1", "{s}b", "bumper"],
	"ax_button": {"left": ["button_x", "button_a"], "right": ["button_a"]},
	"by_button": {"left": ["button_y", "button_b"], "right": ["button_b"]},
	"x_button": ["button_x"],
	"y_button": ["button_y"],
	"menu_button": {"left": ["button_menu", "button_view"], "right": ["button_options"]},
	"system": ["button_meta", "button_oculus", "button_system", "icon", "button"],
	"primary": ["stick_{s}"],
	"primary_click": ["stick_{s}_press"],
	"secondary": ["track_{s}", "track"],
	"secondary_click": ["track_{s}_press", "track_press"],
	"dpad_up": ["dpad_up"], "dpad_down": ["dpad_down"], "dpad_left": ["dpad_left"], "dpad_right": ["dpad_right"],
}
## [negative, positive]; OpenXR Y is positive UP, so Y = [down, up]
const VR_AXIS_CANDIDATES: Dictionary = {
	"primary_x": [["stick_{s}_left"], ["stick_{s}_right"]],
	"primary_y": [["stick_{s}_down"], ["stick_{s}_up"]],
	"secondary_x": [["track_{s}_left", "track_left"], ["track_{s}_right", "track_right"]],
	"secondary_y": [["track_{s}_down", "track_down"], ["track_{s}_up", "track_up"]],
}


## Fills EMPTY entries with matching files from the folder. Never overwrites a name.
## nintendo_layout: A/B and X/Y are swapped (on Nintendo pads the bottom button is labelled "B").
## Returns one {dict, key, sub, name} per filled entry, so the editor can mark them for review.
static func auto_map(theme: GaisInputIconTheme, nintendo_layout: bool = false) -> Array[Dictionary]:
	var filled: Array[Dictionary] = []
	var bases: PackedStringArray = list_base_names(theme)
	
	if theme is GaisControllerIconTheme:
		var t := theme as GaisControllerIconTheme
		var button_candidates: Dictionary = BUTTON_CANDIDATES.duplicate()
		if nintendo_layout:
			button_candidates[JOY_BUTTON_A] = BUTTON_CANDIDATES[JOY_BUTTON_B]
			button_candidates[JOY_BUTTON_B] = BUTTON_CANDIDATES[JOY_BUTTON_A]
			button_candidates[JOY_BUTTON_X] = BUTTON_CANDIDATES[JOY_BUTTON_Y]
			button_candidates[JOY_BUTTON_Y] = BUTTON_CANDIDATES[JOY_BUTTON_X]
		_auto_fill(t.buttons, "buttons", button_candidates, bases, t.button_prefix, filled)
		_auto_fill(t.triggers, "triggers", TRIGGER_CANDIDATES, bases, t.trigger_prefix, filled)
		for axis in AXIS_CANDIDATES.keys():
			var pair := PackedStringArray(t.axes.get(axis, PackedStringArray(["", ""])))
			while pair.size() < 2:
				pair.append("")
			var changed: bool = false
			for sub in range(2):
				if pair[sub] != "":
					continue
				var found: String = _find_match(AXIS_CANDIDATES[axis][sub], bases, t.axis_prefix)
				if found != "":
					pair[sub] = found
					changed = true
					filled.append({"dict": "axes", "key": axis, "sub": sub, "name": found})
			if changed:
				t.axes[axis] = pair
	
	elif theme is GaisVRIconTheme:
		for side: String in ["left", "right"]:
			var inputs: Dictionary = theme.get(side + "_inputs")
			var prefix: String = theme.get(side + "_prefix")
			var candidates: Dictionary = {}
			for key in VR_INPUT_CANDIDATES.keys():
				var entry = VR_INPUT_CANDIDATES[key]
				candidates[key] = _vr_parts(entry[side] if entry is Dictionary else entry, side)
			_auto_fill(inputs, side + "_inputs", candidates, bases, prefix, filled)
			
			var axes: Dictionary = theme.get(side + "_axes")
			var axis_prefix: String = theme.get(side + "_axis_prefix")
			for axis in VR_AXIS_CANDIDATES.keys():
				if not axes.has(axis):
					continue
				var pair := PackedStringArray(axes[axis])
				while pair.size() < 2:
					pair.append("")
				var changed: bool = false
				for sub in range(2):
					if pair[sub] != "":
						continue
					var found: String = _find_match(_vr_parts(VR_AXIS_CANDIDATES[axis][sub], side), bases, axis_prefix)
					if found != "":
						pair[sub] = found
						changed = true
						filled.append({"dict": side + "_axes", "key": axis, "sub": sub, "name": found})
				if changed:
					axes[axis] = pair
	
	elif theme is GaisKeyboardIconTheme:
		var t := theme as GaisKeyboardIconTheme
		var key_candidates: Dictionary = {}
		for key in t.keys.keys():
			var key_name: String = OS.get_keycode_string(key).to_lower().replace(" ", "_")
			if key_name != "":
				key_candidates[key] = [key_name]
		_auto_fill(t.keys, "keys", key_candidates, bases, t.key_prefix, filled)
		_auto_fill(t.mouse_buttons, "mouse_buttons", MOUSE_CANDIDATES, bases, t.mouse_prefix, filled)
	return filled


static func _vr_parts(parts: Array, side: String) -> Array:
	return parts.map(func(p: String) -> String: return p.replace("{side}", side).replace("{s}", side.left(1)))


static func _auto_fill(dict: Dictionary, dict_name: String, candidates: Dictionary, bases: PackedStringArray, prefix: String, filled: Array[Dictionary]) -> void:
	for key in candidates.keys():
		if not dict.has(key) or dict[key] != "":
			continue
		var found: String = _find_match(candidates[key], bases, prefix)
		if found != "":
			dict[key] = found
			filled.append({"dict": dict_name, "key": key, "sub": -1, "name": found})


## First candidate that matches wins; among several files for one candidate the shortest name wins.
## Returns the name WITHOUT the prefix (files that don't start with the prefix are ignored).
static func _find_match(candidates: Array, bases: PackedStringArray, prefix: String) -> String:
	for part: String in candidates:
		var best: String = ""
		for base: String in bases:
			if not base.begins_with(prefix):
				continue
			var short_name: String = base.substr(prefix.length())
			if short_name == part or short_name.ends_with("_" + part):
				if best == "" or short_name.length() < best.length():
					best = short_name
		if best != "":
			return best
	return ""


## File names in the folder without extension and without style suffix (unique).
static func list_base_names(theme: GaisInputIconTheme) -> PackedStringArray:
	var result := PackedStringArray()
	for file: String in list_icon_files(theme):
		var base: String = file.trim_suffix(theme.data_type)
		var best_style: String = ""
		for style: String in theme.styles:
			if style != "" and base.ends_with(style) and style.length() > best_style.length():
				best_style = style
		base = base.trim_suffix(best_style)
		if not result.has(base):
			result.append(base)
	return result


# ==============================================================================
# --- DUPLICATES ---
# ==============================================================================

## Full file names (prefix + name) that are used by more than one entry: {"xbox_button_a": ["buttons:0:-1", "buttons:1:-1"]}
static func find_duplicates(theme: GaisInputIconTheme) -> Dictionary:
	var users: Dictionary = {}
	for group: Dictionary in get_groups(theme):
		var dict: Dictionary = theme.get(group["dict"])
		var prefix: String = theme.get(group["prefix"])
		for key in dict.keys():
			var entry_names: Array = Array(dict[key]) if group["paired"] else [dict[key]]
			for sub in range(entry_names.size()):
				var icon_name: String = entry_names[sub]
				if icon_name == "":
					continue
				var id: String = "%s:%s:%d" % [group["dict"], key, sub if group["paired"] else -1]
				if not users.has(prefix + icon_name):
					users[prefix + icon_name] = []
				users[prefix + icon_name].append(id)
	var result: Dictionary = {}
	for full_name: String in users.keys():
		if users[full_name].size() > 1:
			result[full_name] = users[full_name]
	return result
