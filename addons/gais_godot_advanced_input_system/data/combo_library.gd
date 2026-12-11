@tool
extends Resource
class_name GaisComboLibrary

## The combos of a project (one GaisComboDefinition per combo).
## Which library is loaded: Project -> Project Settings -> Gais -> Combo Manager -> Combo Library.
## Time window, mode, cooldown, pause etc. are under Gais -> Combo Manager (see GaisSettings).

## Bundled demo library, used if the setting is missing or invalid
const DEFAULT_PATH: String = "res://addons/gais_godot_advanced_input_system/resources/default_combo_library.tres"

enum ComboMode {
	LOOSE,               ## Ignores all wrong keys (button mashing allowed)
	LOOSE_WITH_BREAKERS, ## Ignores wrong keys, unless they are breaker actions
	STRICT,              ## Every wrong key press breaks the combo
	STRICT_WITH_IGNORES, ## Strict, except on ignored actions
}

## What the time window applies to
enum TimingMode {
	PER_STEP,    ## Time between two steps (restarts with every correct step)
	WHOLE_COMBO, ## Time for the whole combo from the first step
}

## Which input is counted
enum InputSource {
	ALL_INPUT,      ## All input (_input), even input a menu button handles afterwards
	UNHANDLED_ONLY, ## Only input no Control/menu has consumed (_unhandled_input)
}

## The combos
@export var combos: Array[GaisComboDefinition] = []


## Combo with this action name (or null)
func get_definition(action: StringName) -> GaisComboDefinition:
	for definition: GaisComboDefinition in combos:
		if definition != null and definition.action == action:
			return definition
	return null


## Loads the library from the project setting, otherwise the bundled one
static func load_from_settings() -> GaisComboLibrary:
	var path: String = str(GaisSettings.get_value(GaisSettings.COMBO_LIBRARY))
	var library: GaisComboLibrary = null
	if path != "" and ResourceLoader.exists(path):
		library = load(path) as GaisComboLibrary
	if library == null:
		if path != DEFAULT_PATH:
			push_warning("GAIS: Combo library '%s' not found or not a GaisComboLibrary resource. Using the default library." % path)
		library = load(DEFAULT_PATH) as GaisComboLibrary
	if library == null:
		library = GaisComboLibrary.new()
	return library
