extends Resource
class_name ComboSettingsResource

const SAVE_PATH: String = "user://combo_settings.tres"

@export var saved_combos: Dictionary = {}

## Holt die gespeicherte Datei oder erstellt eine neue, falls sie noch nicht existiert
static func get_instance() -> ComboSettingsResource:
	if ResourceLoader.exists(SAVE_PATH):
		var res: Resource = load(SAVE_PATH)
		if res is ComboSettingsResource:
			return res as ComboSettingsResource
	return ComboSettingsResource.new()

## Speichert eine Combo-Sequenz
func save_combo(combo_name: StringName, sequence: Array[StringName]) -> void:
	saved_combos[combo_name] = sequence
	ResourceSaver.save(self, SAVE_PATH)

## Lädt eine Combo-Sequenz
func get_combo(combo_name: StringName) -> Array[StringName]:
	if saved_combos.has(combo_name):
		var arr: Array[StringName] = []
		for item: StringName in saved_combos[combo_name]:
			arr.append(item)
		return arr
	return []

## Prüft, ob eine Combo gespeichert wurde
func has_combo(combo_name: StringName) -> bool:
	return saved_combos.has(combo_name)

## Löscht eine gespeicherte Combo
func erase_combo(combo_name: StringName) -> void:
	if saved_combos.has(combo_name):
		saved_combos.erase(combo_name)
		ResourceSaver.save(self, SAVE_PATH)
