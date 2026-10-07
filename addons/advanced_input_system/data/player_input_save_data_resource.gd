class_name PlayerInputSaveData

# Wir speichern jetzt als saubere .cfg (Config) Datei!
const SAVE_PATH: String = "user://custom_input_settings.cfg"
const SECTION: String = "Keybinds"

var _config: ConfigFile = ConfigFile.new()


static func get_instance() -> PlayerInputSaveData:
	var instance = PlayerInputSaveData.new()
	# Lade die Datei, falls sie existiert
	if FileAccess.file_exists(SAVE_PATH):
		instance._config.load(SAVE_PATH)
	return instance


func save_action(action: StringName, events: Array) -> void:
	# ConfigFile speichert InputEvents automatisch fehlerfrei!
	_config.set_value(SECTION, String(action), events.duplicate())
	_config.save(SAVE_PATH)


func get_saved_action(action: StringName) -> Array:
	# Holt das Array. Wenn die Action noch nicht gespeichert wurde, gibt es [] zurück.
	return _config.get_value(SECTION, String(action), [])


func erase_action(action: StringName) -> void:
	if _config.has_section_key(SECTION, String(action)):
		# In einer ConfigFile löscht man einen Eintrag, indem man ihn auf null setzt
		_config.set_value(SECTION, String(action), null)
		_config.save(SAVE_PATH)
