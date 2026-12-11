@tool
class_name GaisTranslation
extends RefCounted

## Translations of the GAIS texts (rebinding menus, key names, demo).
## Off by default: switch on with Gais -> Localization -> Translate Texts.
## The texts live in translations/gais_translations.csv (key = English text, one column per
## language; edit it in Excel and save as CSV UTF-8). Godot imports it into one .translation file
## per language.
##
## The plugin loads them into its OWN translation domain "gais", not into the game's translations,
## so short keys like "Delete" or "Left" never change texts of the game.
## GaisTranslation.translate(text): first the "gais" domain, then the game's own translations
## (so action names like "Combo Attack" can be translated in the game's CSV).
## Add a language: add a column (e.g. "fr") to the CSV and its .translation file to FILES,
## or add your own Translation with GaisTranslation.add_translation().

const DOMAIN: StringName = &"gais"
## Imported from translations/gais_translations.csv (one file per language column)
const FILES: Array[String] = [
	"res://addons/gais_godot_advanced_input_system/translations/gais_translations.en.translation",
	"res://addons/gais_godot_advanced_input_system/translations/gais_translations.de.translation",
]

static var _loaded: bool = false


## Translated text (current locale of the TranslationServer). Placeholders like %s stay.
## Returns the text unchanged while Gais -> Localization -> Translate Texts is off (default).
static func translate(text: String) -> String:
	if text == "" or not is_enabled():
		return text
	_load()
	var result: String = String(TranslationServer.get_or_add_domain(DOMAIN).translate(text))
	if result == text:
		result = String(TranslationServer.translate(text))
	return result


## Gais -> Localization -> Translate Texts (can be switched at runtime with set_enabled)
static func is_enabled() -> bool:
	return GaisSettings.get_bool(GaisSettings.TRANSLATE_TEXTS)


## Switches the translation of the GAIS texts on or off until the game ends
static func set_enabled(enabled: bool) -> void:
	GaisSettings.set_value(GaisSettings.TRANSLATE_TEXTS, enabled)


## Adds an own Translation (e.g. another language) to the GAIS domain
static func add_translation(translation: Translation) -> void:
	_load()
	if translation != null:
		TranslationServer.get_or_add_domain(DOMAIN).add_translation(translation)


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	var domain: TranslationDomain = TranslationServer.get_or_add_domain(DOMAIN)
	for path: String in FILES:
		if ResourceLoader.exists(path):
			var translation: Translation = load(path) as Translation
			if translation != null:
				domain.add_translation(translation)
