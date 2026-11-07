# GAIS – Godot Advanced Input System

> 🇩🇪 [Deutsch](#deutsch) · 🇬🇧 [English](#english)
>
> Status: **in Entwicklung / work in progress** · Plugin-Version 0.9 · Godot 4.7

---

## Deutsch

### Was ist GAIS?

GAIS ist ein Editor-Plugin für **Godot 4**, das sich um alles rund um Eingaben kümmert:
Geräteerkennung, passende Tasten-Icons, frei belegbare Tasten (Rebinding) mit Speicherung,
Kombos (Tastenfolgen) und visuelle Darstellungen von Controller, Tastatur und Maus.

### Funktionen

- **Automatische Geräteerkennung** – erkennt, ob gerade Tastatur/Maus oder ein Controller benutzt wird,
  und welche Controller-Familie (Xbox, PlayStation, Switch, Switch 2, Wii U, GameCube, Steam Controller,
  Steam Deck, generisch). Bei jedem Wechsel wird das Signal `DeviceManager.device_changed` ausgelöst.
- **Passende Eingabe-Icons** – liefert für jedes `InputEvent` den Pfad zum richtigen Icon des aktiven Geräts
  (`DeviceManager.get_icon_path()`), inklusive Stil-Varianten (z. B. normal / Outline) und lesbarem Namen
  (`DeviceManager.get_readable_name()`).
- **Rebinding-Menüs** – `InputPromptList` erzeugt automatisch eine Liste aller Aktionen aus der InputMap
  (mit Filtern), in der Spieler Tasten neu belegen, hinzufügen, löschen und zurücksetzen können.
  Funktioniert mit Maus und vollständiger Controller-Fokus-Navigation.
- **Speichern & Laden** – eigene Belegungen werden in `user://custom_input_settings.cfg` gespeichert
  und beim Start automatisch geladen (`InputLoader`).
- **Kombo-System** – `ComboManager` erkennt Tastenfolgen (z. B. ↑ ↑ ↓) mit Zeitfenster, globalem Cooldown
  und vier Modi (`LOOSE`, `LOOSE_WITH_BREAKERS`, `STRICT`, `STRICT_WITH_IGNORES`).
  Kombos sind im Spiel editierbar (`ComboPromptList`, `ComboEditPrompt`) und werden in
  `user://combo_settings.tres` gespeichert. Ein `ComboHUD` zeigt Fortschritt und Restzeit an.
- **HUD-Prompts** – `SingleInputPrompt` zeigt das Icon einer Aktion an, wechselt automatisch beim
  Gerätewechsel und kann zwischen mehreren Belegungen durchwechseln.
- **Visuelle Geräte** – gezeichnete Controller (Buttons, D-Pad, Sticks), Tastatur (verschiedene Größen und
  Layouts) und Maus, die Eingaben live anzeigen und Aktionsgruppen farbig hervorheben können.
- **Icon-Themes als Ressourcen** – welche Icons für welches Gerät gelten, ist in einer
  `DeviceThemeMapping`-Ressource (`resources/kennys_device.tres`) hinterlegt und lässt sich austauschen.
  Die Theme-Ressourcen haben Editor-Buttons, um einen Icon-Ordner automatisch zu analysieren.

### Installation

1. Den Ordner `addons/advanced_input_system/` in den `addons/`-Ordner deines Projekts kopieren.
2. In Godot unter **Projekt → Projekteinstellungen → Plugins** das Plugin aktivieren.
3. Das Plugin registriert automatisch drei Autoloads: `DeviceManager`, `ComboManager`, `InputLoader`,
   und legt einige Beispiel-Aktionen in der InputMap an (`ui_plus`, `ui_minus`, `ui_delete`, `ui_reset`,
   `up`, `down`, `left`, `right`, `combo_attack`, `combo_magic`, `combo_block`).

### Schnellstart

```gdscript
func _ready() -> void:
    DeviceManager.device_changed.connect(_on_device_changed)
    ComboManager.combo_executed.connect(func(combo): print("Kombo: ", combo))

func _on_device_changed(device: DeviceThemeMapping.DeviceType) -> void:
    var event: InputEvent = InputMap.action_get_events(&"up")[0]
    $Icon.texture = load(DeviceManager.get_icon_path(event, 0))
```

Eine Beispielszene liegt unter `addons/advanced_input_system/test_scene/test.tscn`.

### Ordnerstruktur

| Ordner | Inhalt |
|---|---|
| `core/` | Autoloads: Geräteerkennung, Kombo-System, Laden gespeicherter Belegungen |
| `data/` | Ressourcen-Klassen: Icon-Themes, Gerätezuordnung, Speicherdaten |
| `resources/` | Fertige Ressourcen (Standard-Gerätezuordnung für die Kenney-Icons) |
| `ui/` | Bausteine für Menüs, HUD und visuelle Geräte |
| `test_scene/` | Beispiel- und Testszene |
| `kenney_input-prompts_1.4.1/` | Icon-Paket von Kenney (CC0, siehe unten) |

### Credits & Lizenz

- Plugin-Code: **MIT-Lizenz**, siehe [LICENSE](LICENSE).
- Eingabe-Icons: **[Input Prompts 1.4.1 von Kenney](https://www.kenney.nl)**, veröffentlicht unter
  [CC0 1.0](http://creativecommons.org/publicdomain/zero/1.0/). Eine Namensnennung ist nicht verpflichtend,
  wir nennen Kenney aber gern. Die Original-Lizenzdatei liegt unter
  `addons/advanced_input_system/kenney_input-prompts_1.4.1/License.txt`.
- Die Controller-Symbole zeigen Tastenzeichen von Konsolenherstellern. Marken wie Xbox, PlayStation,
  Nintendo Switch und Steam gehören ihren jeweiligen Inhabern; dieses Projekt steht in keiner Verbindung zu ihnen.

---

## English

### What is GAIS?

GAIS is an editor plugin for **Godot 4** that handles everything around player input:
device detection, matching input icons, runtime key rebinding with persistence,
combos (input sequences) and visual representations of controllers, keyboards and mice.

### Features

- **Automatic device detection** – detects whether keyboard/mouse or a controller is in use, and which
  controller family (Xbox, PlayStation, Switch, Switch 2, Wii U, GameCube, Steam Controller, Steam Deck,
  generic). Emits `DeviceManager.device_changed` on every switch.
- **Matching input icons** – returns the icon path for any `InputEvent` on the active device
  (`DeviceManager.get_icon_path()`), with style variants (e.g. filled / outline) and a readable name
  (`DeviceManager.get_readable_name()`).
- **Rebinding menus** – `InputPromptList` automatically builds a list of all InputMap actions (with filters)
  where players can rebind, add, remove and reset inputs. Works with mouse and full controller focus navigation.
- **Save & load** – custom bindings are stored in `user://custom_input_settings.cfg` and loaded on startup
  (`InputLoader`).
- **Combo system** – `ComboManager` detects input sequences (e.g. ↑ ↑ ↓) with time windows, a global cooldown
  and four modes (`LOOSE`, `LOOSE_WITH_BREAKERS`, `STRICT`, `STRICT_WITH_IGNORES`). Combos are editable in game
  (`ComboPromptList`, `ComboEditPrompt`) and saved to `user://combo_settings.tres`. A `ComboHUD` shows progress
  and remaining time.
- **HUD prompts** – `SingleInputPrompt` shows an action's icon, updates instantly when the device changes and
  can cycle through multiple bindings.
- **Visual devices** – drawn controller (buttons, D-pad, sticks), keyboard (several sizes and layouts) and mouse
  that display input live and can highlight action groups in color.
- **Icon themes as resources** – which icons belong to which device is defined in a `DeviceThemeMapping`
  resource (`resources/kennys_device.tres`) and can be swapped. Theme resources include editor buttons that
  analyze an icon folder automatically.

### Installation

1. Copy `addons/advanced_input_system/` into your project's `addons/` folder.
2. Enable the plugin in **Project → Project Settings → Plugins**.
3. The plugin registers three autoloads (`DeviceManager`, `ComboManager`, `InputLoader`) and adds a few
   example actions to the InputMap (`ui_plus`, `ui_minus`, `ui_delete`, `ui_reset`, `up`, `down`, `left`,
   `right`, `combo_attack`, `combo_magic`, `combo_block`).

### Quick start

```gdscript
func _ready() -> void:
    DeviceManager.device_changed.connect(_on_device_changed)
    ComboManager.combo_executed.connect(func(combo): print("Combo: ", combo))

func _on_device_changed(device: DeviceThemeMapping.DeviceType) -> void:
    var event: InputEvent = InputMap.action_get_events(&"up")[0]
    $Icon.texture = load(DeviceManager.get_icon_path(event, 0))
```

An example scene is located at `addons/advanced_input_system/test_scene/test.tscn`.

### Folder structure

| Folder | Contents |
|---|---|
| `core/` | Autoloads: device detection, combo system, loading saved bindings |
| `data/` | Resource classes: icon themes, device mapping, save data |
| `resources/` | Ready-made resources (default device mapping for the Kenney icons) |
| `ui/` | Building blocks for menus, HUD and visual devices |
| `test_scene/` | Example and test scene |
| `kenney_input-prompts_1.4.1/` | Icon pack by Kenney (CC0, see below) |

### Credits & license

- Plugin code: **MIT License**, see [LICENSE](LICENSE).
- Input icons: **[Input Prompts 1.4.1 by Kenney](https://www.kenney.nl)**, released under
  [CC0 1.0](http://creativecommons.org/publicdomain/zero/1.0/). Attribution is not required, but credit is
  given gladly. The original license file is at
  `addons/advanced_input_system/kenney_input-prompts_1.4.1/License.txt`.
- Controller glyphs depict button symbols of console manufacturers. Trademarks such as Xbox, PlayStation,
  Nintendo Switch and Steam belong to their respective owners; this project is not affiliated with them.
