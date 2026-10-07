extends Node

# ==============================================================================
# --- THEME DATABASE ---
# ==============================================================================
var theme_db: DeviceThemeMapping = preload("res://addons/advanced_input_system/resources/kennys_device.tres")

const DeviceType = DeviceThemeMapping.DeviceType

signal device_changed(new_device: DeviceType)

# --- DEBUG SETTINGS ---
var debug_device_detection: bool = true
var debug_icon_paths: bool = false
var debug_icon_paths_by_name: bool = false

var current_active_device: 	DeviceType 	= DeviceType.NONE
var is_using_keyboard: 		bool 		= true
var current_device_id: 		int 		= -2 

# ==============================================================================
# --- INITIALIZATION ---
# ==============================================================================

func _ready() -> void:
	# Hört auf Controller, die ein- oder ausgesteckt werden (oder Hardware-Switches nutzen!)
	Input.joy_connection_changed.connect(_on_joy_connection_changed)


func _on_joy_connection_changed(device: int, connected: bool) -> void:
	if debug_device_detection:
		print("[DeviceManager] Controller Verbindung geändert! Device ", device, " | Connected: ", connected)
	
	# Setzt die ID zurück. Der nächste Input erzwingt so eine sofortige Neu-Auswertung!
	current_device_id = -2
	
	# Optional: Wenn der aktive Controller getrennt wird, sofort auf Tastatur wechseln
	if not connected and not is_using_keyboard and device == current_device_id:
		is_using_keyboard = true
		_update_ui_icons(DeviceType.KEYBOARD_MOUSE)

# ==============================================================================
# --- INPUT ERKENNUNG & SIGNALING ---
# ==============================================================================

func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventMouseButton:
		if not is_using_keyboard or current_active_device == DeviceType.NONE:
			is_using_keyboard = true
			current_device_id = -2
			_update_ui_icons(DeviceType.KEYBOARD_MOUSE)
			
	elif event is InputEventJoypadButton or event is InputEventJoypadMotion:
		if event is InputEventJoypadMotion and abs(event.axis_value) < 0.2:
			return
			
		if is_using_keyboard or current_device_id != event.device:
			is_using_keyboard = false
			current_device_id = event.device
			var detected_type: DeviceType = get_controller_family(event.device)
			_update_ui_icons(detected_type)


func _update_ui_icons(detected_type: DeviceType) -> void:
	if current_active_device != detected_type:
		if debug_device_detection:
			var old_name = DeviceType.keys()[DeviceType.values().find(current_active_device)]
			var new_name = DeviceType.keys()[DeviceType.values().find(detected_type)]
			print(">>> [DeviceManager] WECHSEL: ", old_name, " -> ", new_name, " <<<")
			
		current_active_device = detected_type
		device_changed.emit(current_active_device)


func get_controller_family(device_id: int) -> DeviceType:
	var joy_info: Dictionary = Input.get_joy_info(device_id)
	var raw_joy_name: String = Input.get_joy_name(device_id)
	var joy_name: String = raw_joy_name.to_lower()
	
	if debug_device_detection:
		print("\n--- 🎮 Controller Erkennung gestartet ---")
		print("Geräte-ID: ", device_id)
		print("Raw Name:  '", raw_joy_name, "'")
		print("GUID:      ", Input.get_joy_guid(device_id))
	
	# --- GEÄNDERT: Fallback aus der Ressource holen ---
	var current_fallback: DeviceType = DeviceType.GENERIC
	if theme_db != null:
		current_fallback = theme_db.fallback_device
		
	var best_match_type: DeviceType = current_fallback
	var longest_match: int = 0
	
	if theme_db != null and "detection_strings" in theme_db:
		for type: DeviceType in theme_db.detection_strings:
			var identifiers: Array = theme_db.detection_strings[type]
			for id: String in identifiers:
				if id != "" and id in joy_name and id.length() > longest_match:
					longest_match = id.length()
					best_match_type = type
					
	# Fallback für Steam Input API (prüft jetzt gegen das dynamische Fallback)
	if best_match_type == current_fallback and joy_info.has("steam_input_index"):
		if debug_device_detection: print("-> Steam Input API erkannt (Fallback)")
		best_match_type = DeviceType.STEAM_CONTROLLER
		
	if debug_device_detection:
		var detected_name: String = DeviceType.keys()[DeviceType.values().find(best_match_type)]
		print("-> Resultat: ", detected_name)
		if best_match_type == current_fallback:
			print("-> WARNUNG: Der Name '", raw_joy_name, "' enthält keine bekannten Erkennungs-Strings.")
			print("-> LÖSUNG:  Trage z.B. '", joy_name.substr(0, 8), "' in deine DeviceThemeMapping.tres ein!")
		print("-----------------------------------------\n")
		
	return best_match_type

# ==============================================================================
# --- ZENTRALE PFAD- UND NAMENSABFRAGE (FÜR UI & ICONS) ---
# ==============================================================================

func get_icon_path(event: InputEvent, request_style: int, fallback: bool = true, target_device: DeviceType = DeviceType.NONE) -> String:
	var dev: DeviceType = target_device if target_device != DeviceType.NONE else current_active_device
	var result_path: String = ""
	
	if theme_db != null and theme_db.themes.has(dev):
		var theme: InputIconTheme = theme_db.themes[dev]
		if theme != null:
			if event is InputEventKey and theme is KeyboardIconTheme:
				var key_to_check: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
				result_path = theme.get_key_path(key_to_check, request_style, fallback)
			elif event is InputEventMouseButton and theme is KeyboardIconTheme:
				result_path = theme.get_mouse_button_path(event.button_index, request_style, fallback)
			elif event is InputEventJoypadButton and theme is ControllerIconTheme:
				result_path = theme.get_button_path(event.button_index, request_style, fallback)
			elif event is InputEventJoypadMotion and theme is ControllerIconTheme:
				result_path = theme.get_axis_path(event.axis, event.axis_value, request_style, fallback)
				
	if debug_icon_paths:
		var ev_name = event.as_text() if event != null else "Null Event"
		print("[DeviceManager] get_icon_path() -> TargetDev: ", dev, " | Event: '", ev_name, "' | Return: '", result_path, "'")
		
	return result_path


func get_icon_path_by_name(event: InputEvent, style_name: String, fallback: bool = true, target_device: DeviceType = DeviceType.NONE) -> String:
	var dev: DeviceType = target_device if target_device != DeviceType.NONE else current_active_device
	var result_path: String = ""
	
	if theme_db != null and theme_db.themes.has(dev):
		var theme: InputIconTheme = theme_db.themes[dev]
		if theme != null:
			if event is InputEventKey and theme is KeyboardIconTheme:
				var key_to_check: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
				result_path = theme.get_key_path_by_name(key_to_check, style_name, fallback)
			elif event is InputEventMouseButton and theme is KeyboardIconTheme:
				result_path = theme.get_mouse_button_path_by_name(event.button_index, style_name, fallback)
			elif event is InputEventJoypadButton and theme is ControllerIconTheme:
				result_path = theme.get_button_path_by_name(event.button_index, style_name, fallback)
			elif event is InputEventJoypadMotion and theme is ControllerIconTheme:
				result_path = theme.get_axis_path_by_name(event.axis, event.axis_value, style_name, fallback)
				
	if debug_icon_paths_by_name:
		var ev_name = event.as_text() if event != null else "Null Event"
		print("[DeviceManager] get_icon_path_by_name() -> TargetDev: ", dev, " | Style: '", style_name, "' | Return: '", result_path, "'")
		
	return result_path


## Holt den sauberen, lesbaren Namen direkt aus den Ressourcen-Daten!
func get_readable_name(event: InputEvent, target_device: DeviceType = DeviceType.NONE) -> String:
	var dev: DeviceType = target_device if target_device != DeviceType.NONE else current_active_device
	var result_name: String = "Unbekannt"
	
	# 1. Zuerst die Ressource fragen (für spezielle Icons wie Xbox "A" oder "Space")
	if theme_db != null and theme_db.themes.has(dev):
		var theme: InputIconTheme = theme_db.themes[dev]
		if theme != null:
			result_name = theme.get_readable_name(event)
			
	# 2. Wenn die Ressource nichts weiß ("Unbekannt"), machen wir den perfekten Fallback!
	if result_name == "Unbekannt" and event != null:
		if event is InputEventKey:
			var display_key: int = event.keycode
			
			# Wenn eine physische Taste gedrückt wurde, fragen wir das Betriebssystem nach dem echten Zeichen!
			if event.physical_keycode != 0:
				display_key = DisplayServer.keyboard_get_keycode_from_physical(event.physical_keycode)
				
			# Holt den echten String (z.B. "Ü", "Z" oder "Shift")
			result_name = OS.get_keycode_string(display_key)
			
		else:
			# Fallback für Controller/Maus
			result_name = event.as_text().get_slice(" (", 0)
			
	return result_name
