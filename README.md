# GAIS – Godot Advanced Input System

> 🇩🇪 [Deutsch](#deutsch) · 🇬🇧 [English](#english)
>
> Version **1.0.0** · Godot 4.8 (mindestens / minimum 4.8) · MIT

---

## Deutsch

### Was ist GAIS?

GAIS ist ein Editor-Plugin für **Godot 4**, das sich um alles rund um Eingaben kümmert:
Geräteerkennung, passende Tasten-Icons, frei belegbare Tasten (Rebinding) mit Speicherung,
Kombos (Tastenfolgen) und visuelle Darstellungen von Controller, Tastatur und Maus.

### Funktionen

- **Automatische Geräteerkennung** – erkennt, ob gerade Tastatur/Maus oder ein Controller benutzt wird,
  und welche Controller-Familie (Xbox, PlayStation, Switch, Switch 2, Wii U, GameCube, Steam Controller,
  Steam Deck, generisch) sowie VR-Controller (Meta Quest, Valve Index, Steam Frame, erkannt über das
  OpenXR-Interaction-Profile). Bei jedem Wechsel wird das Signal `GaisDeviceManager.device_changed` ausgelöst.
- **Passende Eingabe-Icons** – liefert für jedes `InputEvent` den Pfad zum richtigen Icon des aktiven Geräts
  (`GaisDeviceManager.get_icon_path()`), inklusive Stil-Varianten (z. B. normal / Outline) und lesbarem Namen
  (`GaisDeviceManager.get_readable_name()`).
- **Rebinding-Menüs** – `GaisInputPromptList` erzeugt automatisch eine Liste aller Aktionen aus der InputMap
  (mit Filtern), in der Spieler Tasten neu belegen, hinzufügen, löschen und zurücksetzen können.
  Funktioniert mit Maus und vollständiger Controller-Fokus-Navigation.
- **Speichern & Laden** – eigene Belegungen werden pro Profil in `user://gais/profiles/<name>/` gespeichert
  und beim Start automatisch geladen (`GaisInputLoader`).
- **Lokaler Multiplayer** – `GaisLocalPlayers` ordnet jedem Spieler ein Gerät zu (Controller oder Tastatur + Maus)
  und liest Aktionen pro Spieler; `GaisSplitScreenContainer` teilt den Bildschirm automatisch auf (1–8 Spieler).
- **Kombo-System** – `GaisComboManager` erkennt Tastenfolgen (z. B. ↑ ↑ ↓) mit Zeitfenster, Cooldown,
  Priorität und vier Modi (`LOOSE`, `LOOSE_WITH_BREAKERS`, `STRICT`, `STRICT_WITH_IGNORES`), auch mit Sticks
  und Triggern. Die Kombos stehen in einer `GaisComboLibrary`-Ressource (je Kombo eine `GaisComboDefinition`) und
  sind im Inspector einstellbar. Spieler können sie im Spiel ändern (`GaisComboEditList`, `GaisComboEditPrompt`),
  gespeichert wird im aktiven Profil (`combo_settings.json`). Ein `GaisComboHUD` zeigt Fortschritt und Restzeit an.
- **HUD-Prompts** – `GaisSingleInputPrompt` zeigt das Icon einer Aktion an, wechselt automatisch beim
  Gerätewechsel und kann zwischen mehreren Belegungen durchwechseln. Mit `player_number` (1 = Spieler 1, …)
  zeigt er die Belegung und das Gerät eines lokalen Spielers.
- **Visuelle Geräte** – gezeichnete Controller (Buttons, D-Pad, Sticks), Tastatur (verschiedene Größen und
  Layouts) und Maus (mit Rad-Kippen, Seitentasten und Bewegungsanzeige), die Eingaben live anzeigen.
  `GaisVisualGamepad` (`ui/visual/gamepad/visual_gamepad.tscn`) zeichnet einen kompletten Controller und liest ihn
  direkt aus: gedrückte Tasten leuchten, Sticks bewegen sich, Trigger füllen sich. Form, Beschriftung und Icons
  passen sich dem aktiven Controller an, alle Farben sind einstellbar. Formen: Xbox, PlayStation (Touchpad,
  Lightbar) und Steam Controller 2 (Trackpads, Rücktasten); feste Szenen dafür: `visual_gamepad_xbox.tscn`,
  `visual_gamepad_playstation.tscn`, `visual_gamepad_steam_controller_2.tscn`. Finger auf Touch- und Trackpads
  erscheinen als Punkte (größer bei mehr Druck). Mit `show_motion` neigt sich die Zeichnung mit dem Controller und ein
  Punkt zeigt die Drehgeschwindigkeit des Gyros; die Bewegungssensoren werden dafür nur eingeschaltet, solange die
  Anzeige sichtbar ist (an in den PlayStation- und Steam-Controller-2-Szenen).
  `GaisVisualKeyboardAndMouse` hebt Aktionen farbig hervor: Jede Gruppe ist eine `GaisActionHighlightGroup`-Ressource
  mit Label, Farbe, Aktionen (Auswahlliste), Stil (Rahmen / Füllung / beides), Rahmenstärke, Anzeigemodus
  (alle / erste N / abwechselnd), optionalem Pulsieren und einem Pin mit Linie zur Taste.
- **Eingabe-Kontexte** – Aktionen lassen sich zu Gruppen zusammenfassen (z. B. „gameplay“, „menu“) und per
  `GaisInput.disable_context("gameplay")` oder `switch_to_context("menu")` abschalten, auch pro Spieler. Abgeschaltete
  Aktionen gelten in `GaisInput`, in Kombos und im Input-Buffer als nicht gedrückt.
- **Barrierefreiheit** – pro Profil (also auch pro Spieler): Umschalten statt Halten, invertierte Achsen,
  eigene Stick-Deadzone und benannte Empfindlichkeiten. Fertige Bausteine fürs Optionsmenü:
  `GaisAccessibilityToggle` und `GaisAccessibilityRange` (hängen sich an deine Buttons und Slider).
- **Halten, Doppeltippen, Aufladen** – `GaisActionTrigger`-Ressourcen drücken eine Ziel-Aktion, wenn eine Aktion
  gehalten, doppelt getippt oder aufgeladen und losgelassen wird (`GaisInput.get_charge()`).
- **Icons im Text** – `GaisInputTextPrompt` zeigt „Drücke [input=jump] zum Springen“ mit dem Icon der aktuellen
  Belegung, auch pro Spieler (`player_number`), und aktualisiert sich bei Gerätewechsel, Neubelegung und Sprachwechsel.
- **Übersetzung** – alle Texte des Plugins stehen in `translations/gais_translations.csv` (Englisch, Deutsch) und
  lassen sich in Excel um Sprachen erweitern. Standardmäßig aus (**Gais → Localization → Translate Texts**).
- **Belegungen exportieren / importieren** – `GaisInputLoader.export_profile(pfad)` und `import_profile(pfad)`
  schreiben bzw. lesen Tasten, Kombos und Barrierefreiheit eines Profils als eine JSON-Datei.
- **Icon-Themes als Ressourcen** – welche Icons für welches Gerät gelten, ist in einer
  `GaisDeviceThemeMapping`-Ressource (`resources/kenney_device_mapping.tres`) hinterlegt und lässt sich austauschen.
  Mit dem Icon-Theme-Editor (`demo/icon_theme_preview.tscn`, mit F6 starten) lassen sich Themes ansehen,
  anlegen und bearbeiten: Vorschau aller Icons, Ordner-Analyse, Auto-Map, Duplikat-Warnung und Live-Eingabetest.
- **VR-Icons** – `GaisVRIconTheme` ordnet OpenXR-Aktionsnamen (z. B. `trigger`, `grip`, `ax_button`, `primary`)
  pro Hand einem Icon zu, da VR-Controller keine `InputEvent`s senden. Varianten wie `trigger_click`,
  `trigger_touch` oder `ax_touch` werden automatisch aufgelöst. Fertige Themes: Meta Quest, Valve Index,
  Steam Frame (`resources/icon_themes/kenney_meta_quest.tres`, `kenney_valve_index.tres`, `kenney_steam_frame.tres`).

  Der `GaisDeviceManager` wechselt automatisch auf das VR-Gerät, sobald ein VR-Controller benutzt wird
  (`is_vr_active()`, ohne passendes Profil gilt `vr_fallback_device`), und liefert die Icons des aktiven Geräts:

  ```gdscript
  var hand := GaisVRIconTheme.hand_of($LeftController)
  $Icon.texture = load(GaisDeviceManager.get_vr_icon_path(hand, "trigger_click", 0))
  $Stick.texture = load(GaisDeviceManager.get_vr_vector_icon_path(hand, "primary", stick_value, 0))
  ```

### Bekannte Einschränkungen

- **Touch / Mobile wird nicht unterstützt.** GAIS ist für Tastatur, Maus, Controller und VR gebaut. Es gibt keine
  Bildschirm-Sticks oder -Buttons und keine Touch-Icons.
- **Noch nicht auf echter Hardware getestet:** VR-Controller (Meta Quest, Valve Index, Steam Frame), Trackpads
  und Touchpads, Gyro-Anzeige, Controller-Licht, die Bildschirmdarstellung der Tastatur-, Maus- und Controller-Visuals. Nur automatisch (ohne Fenster)
  getestet sind außerdem: Eingaben aus eigenen Betriebssystem-Fenstern, Buffer pro Spieler, `GaisSingleInputPrompt`
  mit `player_number`, Kombo-Menüs ohne `GaisComboManager`, Icon-Auswahl und Live-Test im Theme-Editor, `GaisInput`
  (Kontexte, Barrierefreiheit, Trigger), `GaisInputTextPrompt`, Export/Import und die Übersetzung.

### Installation

1. Das Plugin aus dem [Godot Asset Store](https://store.godotengine.org) installieren, oder den Ordner
   `addons/gais_godot_advanced_input_system/` in den `addons/`-Ordner deines Projekts kopieren.
2. In Godot unter **Projekt → Projekteinstellungen → Plugins** das Plugin aktivieren.
3. Das Plugin registriert automatisch sechs Autoloads: `GaisDeviceManager`, `GaisComboManager`, `GaisInputLoader`,
   `GaisInputBuffer`, `GaisLocalPlayers`, `GaisInput`, und legt einige Beispiel-Aktionen in der InputMap an (`ui_plus`, `ui_minus`,
   `ui_delete`, `ui_reset`, `up`, `down`, `left`, `right`, `combo_attack`, `combo_magic`, `combo_block`).
4. **Nicht benötigte Teile abschalten:** Unter **Projekt → Projekteinstellungen → Globals → Autoload** kann man
   `GaisComboManager` (Kombos), `GaisInputBuffer`, `GaisLocalPlayers` (lokaler Multiplayer) und `GaisInput` (Kontexte,
   Barrierefreiheit, Trigger) einfach entfernen, wenn das Spiel sie nicht braucht. Der Rest des Plugins läuft ohne
   sie weiter, auch die Kombo-Menüs zeigen dann nur nichts an. `GaisDeviceManager` wird für alle Icons gebraucht und muss
   bleiben. `GaisInputLoader` lädt gespeicherte Belegungen und Profile beim Start; ohne ihn gelten nur die Standard-Tasten.
5. **Updates:** Bringt eine neue Plugin-Version einen neuen Autoload mit, trägt das Plugin ihn beim nächsten
   Editorstart selbst ein (kein Aus- und Einschalten nötig). Es merkt sich dafür in der versteckten Einstellung
   `gais/plugin/known_autoloads`, welche Autoloads es schon kannte: Ein Autoload, den du bewusst entfernt hast, bleibt
   entfernt. Aus- und wieder Einschalten trägt alle sechs wieder ein.
6. **Namen mit `Gais`-Präfix:** Alle globalen Klassen und Autoloads des Plugins beginnen mit `Gais`
   (z. B. `GaisDeviceManager`, `GaisInputPromptList`, `GaisComboLibrary`), damit sie sich nicht mit Namen aus deinem
   Spiel überschneiden. Die Dateinamen haben kein Präfix.

### Schnellstart

```gdscript
func _ready() -> void:
    GaisDeviceManager.device_changed.connect(_on_device_changed)
    GaisComboManager.combo_executed.connect(func(combo): print("Kombo: ", combo))
    # Kombo im Code ändern (wird gespeichert) oder zurücksetzen
    GaisComboManager.set_sequence(&"combo_attack", [&"down", &"down", &"up"])
    GaisComboManager.reset_sequence(&"combo_attack")
    # Pausieren (Zeit bleibt stehen) / weiterlaufen lassen / alle laufenden Kombos abbrechen
    GaisComboManager.pause_combos()
    GaisComboManager.resume_combos()
    GaisComboManager.reset_all_combos()

func _on_device_changed(device: GaisDeviceThemeMapping.DeviceType) -> void:
    var event: InputEvent = InputMap.action_get_events(&"up")[0]
    $Icon.texture = load(GaisDeviceManager.get_icon_path(event, 0))
```

Eine Beispielszene liegt unter `addons/gais_godot_advanced_input_system/demo/demo.tscn`.

### Einstellungen & Hinweise

- **Einstellungen:** Alle Schalter stehen unter **Projekt → Projekteinstellungen → Allgemein → Gais**, mit je
  einem Abschnitt pro Manager:
  - *Device Manager:* Gerätezuordnung (`Device Mapping`), Schwellwerte für den Gerätewechsel, Debug-Ausgaben
    (z. B. `Debug Device Detection`: Name, GUID und Produkt-ID jedes erkannten Controllers).
  - *Combo Manager:* Kombo-Liste (`Combo Library`), Zeitfenster, Modus, Zeitmessung, Cooldown, ob eine ausgelöste
    Kombo die anderen abbricht (`Cancel Others On Trigger`), Eingabequelle,
    Stick-Schwelle, Pause-Verhalten, Ignore-/Breaker-Aktionen, Laden und Speichern geänderter Kombos, Debug.
  - *Input Loader:* gespeicherte Tastenbelegungen beim Start laden und Änderungen speichern (beides Standard an),
    doppelte Belegungen markieren. Beim Deaktivieren des Plugins bleiben die Spielstände (Profile) erhalten;
    nur mit `Delete Saves On Disable` werden sie gelöscht.
  - *Localization:* `Translate Texts` übersetzt die GAIS-Texte (Standard aus).
  - *Gais Input:* Eingabe-Kontexte (`Contexts`, `Contexts Disabled On Start`) und die Trigger-Liste
    (`Trigger Library`).
  - *Debug-Ausgaben:* Jeder Manager hat eigene Debug-Schalter, alle Standard aus: `Debug Device Detection` /
    `Debug Icon Paths` (Device Manager) und `Debug Prints` bei Combo Manager, Input Loader, Local Players, Input Buffer
    und Gais Input. Sie schreiben mit Präfix ins Ausgabefenster, z. B. `[GaisLocalPlayers] P2 joined with joypad 0 …`.
  - *Kombo-Aktion:* Eine ausgelöste Kombo drückt ihre Aktion kurz, bis `_process` **und** `_physics_process` sie
    gesehen haben (`is_action_just_pressed` klappt in beiden). Das Ereignis, das die Kombo abschließt, wird als
    behandelt markiert, damit das Spiel nicht doppelt reagiert (`Consume Final Input`, Standard an).
  - *Eingaben vor dem Spiel:* `GaisDeviceManager`, `GaisInputBuffer` und `GaisLocalPlayers` hören auf das Hauptfenster und
    auf eigene Betriebssystem-Fenster (`window_input`), bevor der Szenenbaum das Ereignis bekommt (ebenso `GaisInput`). Markiert ein Spiel-Node ein Ereignis in `_input()`
    als behandelt, wechselt das Gerät trotzdem, und Buffer und Spieler sehen den Druck.

  Godot (auch 4.8) kann für eigene Projekteinstellungen keine Tooltips anzeigen. Eine Beschreibung jeder Einstellung
  (Englisch) steht deshalb in der Tabelle im englischen Teil und in `data/gais_settings.gd`
  (`GaisSettings.get_description()`). Im Code liest und ändert man die Werte über `GaisSettings`
  (z. B. `GaisSettings.get_float(GaisSettings.COMBO_TIME_WINDOW)`); Änderungen zur Laufzeit gelten bis Spielende.
- **Eigenes Mapping:** `kenney_device_mapping.tres` (Themes, Start- und Fallback-Geräte, Erkennungs-Strings,
  Hersteller-/Produkt-IDs) z. B. nach `res://input/my_device_mapping.tres` kopieren, anpassen und unter
  **Gais → Device Manager → Device Mapping** auswählen. Der Plugin-Ordner bleibt unverändert, Updates überschreiben
  nichts. Ist der Pfad ungültig, wird das Kenney-Mapping benutzt.
- **Eigene Kombos:** Genauso mit `resources/default_combo_library.tres` (Demo-Kombos): kopieren, im Inspector
  Kombos hinzufügen und unter **Gais → Combo Manager → Combo Library** auswählen. Jede Kombo kann Zeitfenster, Modus
  und Cooldown überschreiben und hat eine Priorität: Werden mehrere Kombos mit derselben Eingabe fertig, gewinnt
  die höchste.
- **Eingabequelle (Gais → Combo Manager → Input Source):** `All Input` (Standard) zählt jeden Druck, auch wenn danach
  ein Menü-Button ihn verarbeitet. `Unhandled Only` zählt nur Eingaben, die kein Menü verbraucht hat.
- **Pause:** `pause_combos()` hält alle Kombos an, die Restzeit bleibt stehen; `resume_combos()` lässt sie
  weiterlaufen. Mit `Follow Tree Pause` (Standard an) passiert das automatisch bei `get_tree().paused`.
  Mit `Start Paused` startet der Manager pausiert, z. B. im Hauptmenü, bis das Spiel `resume_combos()` aufruft.
- **Profile:** Belegungen und Kombos werden pro Profil gespeichert, unter
  `user://gais/profiles/<name>/` (`custom_input_settings.json`, `combo_settings.json`, mit Versionsnummer). Die Dateien enthalten nur
  einfache Daten (JSON), damit eine veränderte oder geteilte Speicherdatei keinen Code ausführen kann (ConfigFile und
  `.tres` könnten das). Alte `.cfg`-Dateien werden einmal geprüft und umgewandelt; enthalten sie Skripte oder
  Ressourcen, werden sie nicht geladen, sondern in `.rejected` umbenannt. Es gibt
  immer das Profil `default`; alte Speicherdateien aus `user://` werden beim ersten Start automatisch dorthin
  verschoben. Gespeichert wird nur, was vom Projekt-Standard abweicht: Das Öffnen eines Menüs speichert nichts,
  und „Zurücksetzen“ löscht den Eintrag, damit spätere Änderungen der Standardtasten ankommen. Wechseln mit `GaisInputLoader.switch_profile("Spieler 2")`: setzt die InputMap auf die Projekt-Standards
  zurück, lädt die Belegungen und Kombos des Profils und sendet `GaisInputLoader.profile_changed`; Rebinding- und
  Kombo-Menüs bauen sich dann neu auf. Weitere Funktionen: `list_profiles()`, `create_profile(name, copy_from)`,
  `delete_profile(name)`, `rename_profile(alt, neu)`, `get_current_profile()` (Dateiverwaltung in `GaisProfiles`).
- **Vibration:** `GaisDeviceManager.vibrate(schwach, stark, dauer)` lässt den aktiven Controller vibrieren,
  `stop_vibration()` stoppt. Muster sind `GaisHapticPattern`-Ressourcen aus `GaisHapticStep`s (Motoren, Dauer, Pause,
  Wiederholungen): `GaisDeviceManager.play_haptic(muster)`. VR: `vibrate_vr(hand, stärke, dauer)` und
  `play_haptic_vr(hand, muster)` über OpenXR. Ein-/Ausschalter und globale Stärke unter **Gais → Device Manager**
  (z. B. für einen Vibrations-Regler im Optionsmenü). Muster laufen pro Controller bzw. VR-Hand: ein neues Muster
  auf Controller 2 bricht das von Controller 1 nicht ab.
- **Controller-Licht:** `GaisDeviceManager.set_controller_light(farbe)` färbt die LED eines Controllers (z. B. die
  PlayStation-Lightbar). Im lokalen Multiplayer leuchtet jeder Controller beim Beitreten und Wiederverbinden in der
  Spielerfarbe (**Gais → Local Players → Controller Light**, Standard an; nach Farbwechsel
  `GaisLocalPlayers.refresh_controller_light(spieler)`).
- **Input-Buffer:** Der Autoload `GaisInputBuffer` merkt sich Tastendrücke kurz (Standard 0,15 s). Statt
  `Input.is_action_just_pressed("jump")` fragt das Spiel `if is_on_floor() and GaisInputBuffer.consume(&"jump")`, so zählt
  auch ein Druck kurz vor der Landung. Weitere Funktionen: `is_buffered()`, `get_age()`, `clear()`,
  `buffer_press()`, `clear_all()`. Im lokalen Multiplayer hat jeder Spieler einen eigenen Buffer (sein Gerät, seine
  Belegungen): `GaisInputBuffer.consume(&"jump", -1.0, spieler)`, Signal `player_action_buffered`. Einstellungen unter
  **Gais → Input Buffer**.
- **Lokaler Multiplayer (Split Screen / Couch-Koop):** Godots InputMap kennt keine Spieler,
  `Input.is_action_pressed("jump")` ist wahr, egal welcher Controller drückt. Der Autoload `GaisLocalPlayers` ordnet
  jedem Spieler ein Gerät zu und beantwortet Abfragen pro Spieler:
  `GaisLocalPlayers.start_joining()` (z. B. in der Lobby), dann wird jedes Gerät, das die Join-Aktion drückt
  (Standard `ui_accept`), ein neuer Spieler (Signal `player_joined(spieler, gerät)`). Im Spiel:
  `GaisLocalPlayers.get_vector(spieler, &"left", &"right", &"up", &"down")`, `is_action_pressed(spieler, aktion)`,
  `is_action_just_pressed()`, `is_action_just_released()`, `get_action_strength()`, `get_axis()`. Spieler behalten
  ihren Platz (Index), wenn andere gehen. Weitere Funktionen: `join(gerät)`, `leave(spieler)`, `leave_all()`,
  `stop_joining()`, `get_players()` (`GaisLocalPlayer` mit `index`, `device`, `connected`, `data`),
  `get_player_for_event(event)`, `is_event_for_player(event, spieler)`, `set_player_device()`,
  `vibrate(spieler, …)`, `play_haptic(spieler, muster)`. Wird ein Controller getrennt, bleibt der Platz erhalten
  (`player_device_lost` / `player_device_restored`). Der zuerst beigetretene Spieler ist **Admin**
  (`get_admin_player()`, `is_admin(spieler)`, Signal `admin_changed`), z. B. für Buttons, die nur einer drücken darf.
  Geht der Admin, wird der nächste in Beitritts-Reihenfolge Admin und behält seinen Platz. Icons pro Spieler:
  `GaisDeviceManager.get_icon_path(event, stil, true, GaisLocalPlayers.get_device_type(spieler))`.
  **Split Screen:** `GaisSplitScreenContainer` (Container) mit einem `SubViewportContainer` pro Spieler als Kinder
  (Kind 0 = Spieler 1, jeweils mit `SubViewport` und Kamera). Er ordnet die sichtbaren Ansichten an
  (1 = ganzer Bildschirm, 2 = nebeneinander oder übereinander, 3–4 = 2×2, bis 8), zeigt nur Ansichten von
  beigetretenen Spielern (`follow_local_players`; geht ein Spieler, verschwindet seine Ansicht und die anderen
  teilen sich den Platz; `min_visible` = so viele Ansichten mindestens, z. B. vor dem Beitritt) und lässt alle Ansichten die Welt der ersten zeigen
  (`share_world`). Beispiel: `demo/split_screen_demo.tscn`. Einstellungen unter **Gais → Local Players**.
  *Zwei Spieler auf einer Tastatur:* `GaisLocalPlayers` gibt die ganze Tastatur einem Spieler. Für geteilte Tastaturen
  einfach eigene Aktionen pro Spieler in der InputMap anlegen (z. B. `up_1` = W, `up_2` = I) und wie gewohnt mit
  `Input.is_action_pressed()` abfragen.
  *Eigene Tasten und Kombos pro Spieler:* Jeder beitretende Spieler bekommt ein eigenes Speicherprofil
  `player_<nummer>` (**Gais → Local Players → Profile Prefix**, leer = keine Profile; oder
  `GaisLocalPlayers.set_player_profile(spieler, "Anna")`). Darin liegen seine Tastenbelegungen und Kombos.
  Controller-Belegungen gelten für jeden Controller eines Spielers, auch wenn sie in der InputMap mit „Device 0“
  gespeichert sind (das Gerät des Spielers entscheidet, nicht das der Belegung).
  `GaisInputPromptList`, `GaisMultiInputComboPrompt`, `GaisComboEditList` und `GaisComboEditPrompt` haben dafür die Option
  `player_number` (1 = Spieler 1, 2 = Spieler 2, …, 0 = Einzelspieler; im Code `local_player` = Index ab 0): Die Menüs zeigen dann die Icons seines Geräts, nur sein Gerät
  kann neue Tasten eingeben, und Änderungen gelten nur für ihn (die InputMap bleibt unverändert). Im Code:
  `GaisLocalPlayers.get_action_events()`, `set_action_events()`, `reset_action()`, `reset_all_actions()`,
  Signal `player_bindings_changed`. Der `GaisComboManager` führt für jeden Spieler eigenen Fortschritt und eigene
  Folgen (`get_sequence(kombo, spieler)`, `set_sequence(kombo, folge, speichern, spieler)`, …), erkennt sie mit
  dessen Belegungen und drückt die Kombo-Aktion nur für ihn:
  `GaisLocalPlayers.is_action_just_pressed(spieler, &"combo_attack")`. Signale pro Spieler:
  `player_combo_executed`, `player_combo_progress_updated`, `player_combo_reset` (`GaisComboHUD.player_number` zeigt
  nur den Fortschritt dieses Spielers). Doppelte Belegungen werden pro Spieler gezählt. Solange Spieler beigetreten
  sind, lösen Geräte ohne Spieler keine Kombos aus (auch nicht die Einzelspieler-Kombos). Ändert das Spiel
  InputMap-Belegungen per Code, sehen die Spieler sie ab dem nächsten Frame (Änderungen über die GAIS-Menüs
  sofort). Wer sie im selben Frame braucht, ruft `GaisLocalPlayers.refresh_bindings()` auf.
  *Eigener Menü-Fokus pro Spieler:* Godot hat pro Viewport nur einen Fokus, und `ui_up`/`ui_down`/… jedes Geräts
  bewegen ihn. `GaisLocalPlayerFocus` (Node, `player`, `menu_root`) gibt einem Spieler einen eigenen Fokus: Solange
  2 oder mehr Spieler da sind (`mode`, oder `ALWAYS`), liegt der echte Fokus auf einem unsichtbaren Dummy-Button,
  und der Spieler bewegt mit seinem Gerät und seinen Belegungen einen Rahmen in seiner Farbe (`GaisLocalPlayer.color`)
  entlang der Fokus-Nachbarn. `ui_accept` drückt den Button, `ui_cancel` sendet `cancel_pressed`, `ui_plus`/
  `ui_minus`/`ui_delete`/`ui_reset` gehen an die Rebinding-Zeilen, `ui_accept` auf einem OptionButton
  (Kombo-Schritte) öffnet eine eigene Liste nur für diesen Spieler (das echte Popup würde Eingaben aller Geräte
  nehmen): hoch/runter wählt, `ui_accept` übernimmt, `ui_cancel` schließt.
  Hinweis: Godot (auch 4.8) belegt `ui_cancel` nur mit Escape. Damit Controller-Spieler mit B abbrechen können, B in den
  Projekteinstellungen zu `ui_cancel` hinzufügen. Mehrere Spieler können im selben Menü sein (Rahmen ineinander).
  Maus: Der Tastatur-und-Maus-Spieler klickt sein Menü ganz normal mit der linken Maustaste (sein Rahmen springt auf
  den angeklickten Button); ein Klick auf einen OptionButton öffnet dieselbe eigene Liste (Eintrag anklicken wählt,
  Klick daneben schließt), weil das echte Popup auch die Eingaben anderer Spieler annehmen würde. Klicks in die Menüs
  von Controller-Spielern werden blockiert, das Mausrad scrollt überall.
  `GaisLocalPlayerFocus.link_column([zeile1, zeile2, …, zurück_button])` verbindet Zeilen und Buttons zu einem
  geschlossenen Kreis; `link_columns([spalte1, spalte2, …])` verbindet mehrere Spalten nebeneinander (hoch/runter in der
  Spalte, links/rechts zur gleichen Höhe der Nachbarspalte). Mit `loop_keys` / `loop_steps` = false verlassen die Tasten-
  bzw. Schritt-Buttons am Rand die Zeile seitlich, statt im Kreis zu laufen (für ganze Listen: `loop_row_buttons`).
  Listen dürfen direkt in einer Spalte stehen und gelten als ihre Zeilen, versteckte Buttons werden übersprungen:
  `await liste.rows_built` (oder `is_built()`), dann `link_columns([[tasten_liste], [kombo_liste, reset_button], [zurück_button]])`.
  `get_rows()` gibt die erzeugten Zeilen zurück, `GaisLocalPlayerFocus.entry_of(zeile)` deren Einstiegs-Button (z. B. für `focus()`). In der Demo öffnet Escape / Start das Pause-Menü des Spielers, der gedrückt hat, in seiner
  eigenen Ansicht (Bewegungs-Hinweis mit Icons, darunter drei Spalten: die 4 Bewegungstasten | die drei Kombos (Attack, Magic, Block; der Spieler blinkt weiß, cyan oder gelb) und „Reset all bindings“ (setzt Tasten und Kombos dieses Spielers auf den Standard zurück) | „Invert up/down“, Export/Import,
  Sprache, „Leave game“, beim Admin „Quit game“, Zurück; in schmalen Ansichten rutschen Spalten nach unten; links/rechts wechselt die Spalte); mehrere Spieler können ihr Menü
  gleichzeitig offen haben. „Leave game“ meldet nur diesen Spieler ab, die anderen spielen weiter. Die Demo nutzt `mode = ALWAYS`, damit auch
  mit nur einem Spieler kein nicht angemeldeter Controller sein Menü bedient. Nur der Spieler mit
  offenem Menü bleibt stehen, die anderen spielen weiter (kein `get_tree().paused`, damit man die Kombos im Menü ausprobieren kann). Verliert ein Spieler seinen Controller, öffnet sich sein Pause-Menü mit dem Hinweis „Controller getrennt“ (seine Figur
  bleibt stehen), bis er ihn wieder verbindet und das Menü schließt. Der Fokus-Rahmen des Tastatur-Spielers folgt der Maus
  (`GaisLocalPlayerFocus.follow_mouse`). Neue Spieler können auch beitreten, während Menüs offen sind;
  ändert sich eine Kombo von außen (Reset, Code), zeigt `GaisComboEditPrompt` die neuen Schritte sofort an.
- **GaisInput (Kontexte, Barrierefreiheit, Trigger):** Statt `Input.is_action_pressed("jump")` fragt das Spiel
  `GaisInput.is_action_pressed(&"jump")` (oder `is_action_just_pressed`, `is_action_just_released`,
  `get_action_strength`, `get_axis`, `get_vector`). Der letzte Parameter ist der Spieler: `-1` (Standard) =
  Einzelspieler über `Input`, `0`, `1`, … = lokaler Spieler über `GaisLocalPlayers`. Darauf wirken:
  *Kontexte:* in **Gais → Gais Input → Contexts** als Dictionary, z. B. `{"gameplay": ["up", "down", "jump"],
  "menu": ["ui_*"]}` (`*` am Ende = alle Aktionen mit diesem Anfang), oder im Code `define_context(name, aktionen)`.
  `disable_context()`, `enable_context()`, `switch_to_context("menu")` (alle anderen aus), `enable_all_contexts()`,
  `is_action_enabled()`, Signal `context_changed`; mit Spieler-Index nur für diesen Spieler. Aktionen ohne Kontext
  sind immer aktiv. Abgeschaltete Aktionen zählen auch nicht als Kombo-Schritt und werden nicht gebuffert. `Input`
  selbst ändert GAIS nicht: `Input.is_action_pressed()` sieht die Taste weiterhin.
  *Barrierefreiheit (pro Profil, gespeichert in `accessibility.json`):* `set_toggle_mode(aktion, true)` (ein Druck
  schaltet ein, der nächste aus), `set_axis_inverted(&"look_up", &"look_down", true)`, `set_stick_deadzone(0.25)`
  (`-1` = Deadzone der InputMap), `set_sensitivity("camera", 1.5)` / `get_sensitivity("camera")` (multipliziert das
  Spiel selbst), `reset_accessibility()`, Signal `accessibility_changed`. Fürs Optionsmenü: `GaisAccessibilityToggle`
  (Umschalten oder Invertieren, für jeden Button) und `GaisAccessibilityRange` (Deadzone oder Empfindlichkeit, für jeden
  Slider oder jede SpinBox), je mit `player_number`. Beide sind eigene Nodes mit `target`; ohne `target` nehmen sie
  ihren Parent. Deine Buttons und Slider behalten so ihre eigenen Skripte.
  *Trigger:* eine `GaisActionTriggerLibrary` (Liste von `GaisActionTrigger`) unter **Gais → Gais Input → Trigger Library**
  oder `GaisInput.add_trigger(trigger)`. Typen: `HOLD` (Quell-Aktion `time` Sekunden halten), `DOUBLE_TAP` (zweiter
  Druck innerhalb `time`), `CHARGE` (aufladen, beim Loslassen auslösen, ab `min_charge`; Fortschritt mit
  `get_charge(aktion)`, Signal `charge_released(aktion, ladung, ausgelöst, spieler)`). Beim Auslösen wird die
  Ziel-Aktion wie eine Kombo kurz gedrückt: Steht sie (ohne Tasten) in der InputMap, klappt auch
  `Input.is_action_just_pressed(&"super_jump")`. Signal `trigger_fired`. Mit lokalen Spielern hat jeder eigene Trigger.
- **Icons im Text:** `GaisInputTextPrompt` ist eine eigene Node mit `target` (ein RichTextLabel; ohne `target` der
  Parent). Dein Label behält so sein eigenes Skript. Den Text schreibst du ganz normal ins Label
  (Editor oder `label.text = …` im Code, neue Texte werden automatisch übernommen), z. B.
  `"Drücke [input=jump] zum Springen"`. Jedes Tag wird zum Icon der aktuellen Belegung. Optionen im Tag:
  `player=2` (Belegung und Gerät von Spieler 2), `style=1` (Icon-Stil), `index=2` (zweite Belegung), `text` (Name statt
  Icon), `pressed=1` (dieser Stil, solange die Taste gedrückt ist). Ohne Icon steht der Name in Klammern, z. B.
  `[Leertaste]`. Größe über `icon_height` (0 = Schrifthöhe). Stil fürs ganze Label: `style_index`; Stil beim Drücken:
  `pressed_style_index` (Standard -1 = Icons wechseln nie). Nur Labels mit Drück-Stil prüfen jedes Frame die Tasten
  und bauen den Text nur beim Drücken und Loslassen neu.
  Für eigene RichTextLabels: `text = GaisInputText.to_bbcode("…[input=jump]…")`. Eine Textur zwischen zwei Labels
  ist für Übersetzungen ungeeignet, weil jede Sprache den Satz anders baut; das Tag wandert mit der Übersetzung mit.
- **Übersetzung:** Standardmäßig **aus**, die GAIS-Texte bleiben Englisch. Einschalten mit **Gais → Localization →
  Translate Texts** (oder zur Laufzeit `GaisTranslation.set_enabled(true)`). Alle Texte des Plugins (Menüs, Tooltips, Tastennamen, Demo) stehen in
  `translations/gais_translations.csv`: erste Spalte = Schlüssel (der englische Text), dann eine Spalte pro Sprache
  (`en`, `de`). Die Datei lässt sich in Excel bearbeiten (speichern als „CSV UTF-8“); Godot importiert sie
  automatisch. Das Plugin lädt sie in eine **eigene Übersetzungsdomäne** `gais`, nicht in die Übersetzungen des
  Spiels: Kurze Schlüssel wie „Delete“ oder „Left“ ändern also nie Texte des Spiels. Die Sprache folgt
  `TranslationServer.set_locale()`. `GaisTranslation.translate(text)` sucht zuerst in den GAIS-Texten, dann in den
  Übersetzungen des Spiels (so lassen sich Aktionsnamen wie „Combo Attack“ in der eigenen CSV übersetzen). Neue
  Sprache: eine Spalte (z. B. `fr`) in der CSV ergänzen und `gais_translations.fr.translation` in
  `GaisTranslation.FILES` eintragen, oder eine eigene Übersetzung mit `GaisTranslation.add_translation()` laden.
  Offene Menüs übernehmen eine neue Sprache, wenn sie neu aufgebaut werden; `GaisInputTextPrompt` sofort.
- **Export / Import:** `GaisInputLoader.export_profile("user://meine_tasten.json")` speichert Tasten, Kombos und
  Barrierefreiheit des aktiven Profils (oder `export_profile(pfad, profil)`) in einer Datei,
  `import_profile(pfad, profil)` liest sie ein und wendet sie sofort an (auch für lokale Spieler mit diesem Profil).
  Jeder Wert wird geprüft und neu aufgebaut, eine geteilte Datei kann keinen Code ausführen. Rückgabe `OK` oder ein
  Fehlercode. Wo der Knopf im Spiel liegt (und ob mit `FileDialog`), entscheidet das Spiel; die Split-Screen-Demo hat
  „Export bindings“ / „Import bindings“ im Pause-Menü.
- **Neu belegen abbrechen:** Wartet ein Slot auf eine neue Taste, bricht `ui_cancel` ab und `ui_delete` löscht die
  Belegung. Kommt die Eingabe vom selben Gerätetyp wie der Slot (z. B. Controller-B in einem Controller-Slot), muss
  man sie **gedrückt halten** (Standard 0,5 s, **Gais → Input Loader → Cancel Hold Time**); kurz drücken belegt sie
  wie jede andere Taste. So bleiben B, Escape und Entf belegbar. Vom anderen Gerätetyp (z. B. Escape in einem
  Controller-Slot) wirken sie sofort. `0` = immer sofort.
- **Doppelte Belegungen:** Ist dieselbe Taste in den Rebinding-Menüs mehrfach belegt, bekommen alle diese Slots
  einen roten Rahmen (**Gais → Input Loader → Highlight Duplicate Bindings**, Farbe über `Duplicate Color`).
  Haben zwei aktive Kombos genau dieselbe Folge, werden beide im Kombo-Menü rot markiert
  (**Gais → Combo Manager → Highlight Duplicate Combos**). Im Code: `GaisComboManager.count_same_sequence(name)` und
  `GaisComboManager.get_duplicate_combos()`. Der Tooltip nennt weiterhin die Anzahl.
- **Tastatur-Layouts:** Die virtuelle Tastatur zeigt mit `Auto` (Standard) auf jeder Taste das Zeichen, das das
  Betriebssystem dafür meldet, also jedes Layout (Deutsch, Französisch, Schweiz, Nordisch …). Fest wählbar sind
  QWERTY, QWERTZ (mit ß ´ Ü + Ö Ä # -) und AZERTY (mit ² & é " ' ( - è _ ç à ) ^ $ ù *). Zeichen ohne Kenney-Icon
  werden als Text angezeigt.
- **Steam Input:** Läuft ein Spiel über Steam, kann Steam Input Controller umbelegen. Beim Steam Controller
  und Steam Deck ist das linke Trackpad standardmäßig als D-Pad belegt: Wischen dort kommt im Spiel als echte
  D-Pad-Taste an und lässt sich nicht von ihr unterscheiden. Abhilfe: In Steamworks eine eigene
  Steam-Input-Standardkonfiguration für das Spiel festlegen oder Steam Input für das Spiel deaktivieren.
  Spieler können die Belegung auch selbst in Steam ändern. Steam Input meldet außerdem jeden Valve-Controller
  als „Steam Controller“; GAIS unterscheidet sie deshalb über die Produkt-ID.

### Ordnerstruktur

| Ordner | Inhalt |
|---|---|
| `core/` | Autoloads: Geräteerkennung, Kombo-System, Laden gespeicherter Belegungen, Input-Buffer, lokaler Multiplayer, `GaisInput` |
| `data/` | Ressourcen-Klassen: Icon-Themes, Gerätezuordnung, Speicherdaten, Trigger, Barrierefreiheit |
| `translations/` | `gais_translations.csv` (Plugin-Texte, Englisch + Deutsch) |
| `resources/` | Fertige Ressourcen (Standard-Gerätezuordnung für die Kenney-Icons, Demo-Kombos) |
| `ui/` | Bausteine für Menüs, HUD und visuelle Geräte |
| `demo/` | Beispielszenen (u. a. Split-Screen-Demo) |
| `kenney_input-prompts_1.5/` | Icon-Paket von Kenney (CC0, siehe unten) |

**Kenney-Paket entfernen:** Das komplette Paket liegt als Beispiel bei. Wer eigene Icons nutzt, kann den Ordner
`kenney_input-prompts_1.5/` löschen, sobald ein eigenes Device Mapping eingestellt ist (sonst fehlen die Icons).
Godot exportiert standardmäßig alle Ressourcen; um nur benutzte Icons mitzunehmen, im Export-Preset unter
*Ressourcen* „Ausgewählte Szenen exportieren“ wählen oder den Ordner über einen Ausschlussfilter
(z. B. `addons/gais_godot_advanced_input_system/kenney_input-prompts_1.5/*`) weglassen.

**Tests:** Im Projektordner liegt `tests/` (gehört nicht zum Plugin). `tests/test_runner.tscn` öffnen und mit F6
starten, oder ohne Fenster: `godot --headless --path . res://tests/test_runner.tscn` (Exit-Code 0 = alles grün).
Ein Skriptfehler (SCRIPT ERROR) während eines Tests macht ihn ebenfalls rot, auch wenn alle Asserts davor passten.
Nur die Multiplayer-Tests: `tests/multiplayer_test_runner.tscn`. Einzelne Suites auch per Kommandozeile:
`… res://tests/test_runner.tscn -- --suites=test_local_players,test_player_focus`.
Die Tests prüfen Kombo-Erkennung, Einstellungen, Speicherdateien (die echten Spielstände werden gesichert und
wiederhergestellt), Icon-Themes inklusive vorhandener Icon-Dateien, Tastatur-Layouts, Doppel-Markierung, Abbrechen beim Neubelegen, Profile, Input-Buffer, Vibration, lokalen Multiplayer, Kontexte, Barrierefreiheit, Trigger, Icons im Text,
Export/Import und Übersetzung.

### Credits & Lizenz

- Plugin-Code: kostenlos unter der **MIT-Lizenz** (© 2026 DemiDeityDevelopment), siehe [LICENSE](LICENSE). Eine Kopie
  liegt auch im Plugin-Ordner (`addons/gais_godot_advanced_input_system/LICENSE`), damit sie bei einer Weitergabe nur
  des Plugin-Ordners (z. B. Asset Store) dabei ist. Die MIT-Lizenz erlaubt Nutzung, Änderung und Weitergabe, auch
  kommerziell; nur der Lizenztext muss erhalten bleiben.
- Eingabe-Icons: **[Input Prompts 1.5 von Kenney](https://www.kenney.nl)**, veröffentlicht unter
  [CC0 1.0](http://creativecommons.org/publicdomain/zero/1.0/). Eine Namensnennung ist nicht verpflichtend,
  wir nennen Kenney aber gern. Die Original-Lizenzdatei liegt unter
  `addons/gais_godot_advanced_input_system/kenney_input-prompts_1.5/License.txt`.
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
  generic), plus VR controllers (Meta Quest, Valve Index, Steam Frame, detected via the OpenXR interaction
  profile). Emits `GaisDeviceManager.device_changed` on every switch.
- **Matching input icons** – returns the icon path for any `InputEvent` on the active device
  (`GaisDeviceManager.get_icon_path()`), with style variants (e.g. filled / outline) and a readable name
  (`GaisDeviceManager.get_readable_name()`).
- **Rebinding menus** – `GaisInputPromptList` automatically builds a list of all InputMap actions (with filters)
  where players can rebind, add, remove and reset inputs. Works with mouse and full controller focus navigation.
- **Save & load** – custom bindings are stored per profile in `user://gais/profiles/<name>/` and loaded on startup
  (`GaisInputLoader`).
- **Local multiplayer** – `GaisLocalPlayers` gives every player one device (a controller or keyboard + mouse) and
  reads actions per player; `GaisSplitScreenContainer` splits the screen automatically (1–8 players).
- **Combo system** – `GaisComboManager` detects input sequences (e.g. ↑ ↑ ↓) with time windows, cooldowns,
  priorities and four modes (`LOOSE`, `LOOSE_WITH_BREAKERS`, `STRICT`, `STRICT_WITH_IGNORES`), sticks and
  triggers included. Combos live in a `GaisComboLibrary` resource (one `GaisComboDefinition` per combo) and are edited in
  the inspector. Players can change them in game (`GaisComboEditList`, `GaisComboEditPrompt`); they are saved to
  the active profile (`combo_settings.json`). A `GaisComboHUD` shows progress and remaining time.
- **HUD prompts** – `GaisSingleInputPrompt` shows an action's icon, updates instantly when the device changes and
  can cycle through multiple bindings. With `player_number` (1 = player 1, …) it shows a local player's binding
  and device.
- **Visual devices** – drawn controller (buttons, D-pad, sticks), keyboard (several sizes and layouts) and mouse
  (with wheel tilt, side buttons and a movement indicator) that display input live.
  `GaisVisualGamepad` (`ui/visual/gamepad/visual_gamepad.tscn`) draws a complete controller and reads it directly:
  pressed buttons light up, sticks move, triggers fill. Shape, labels and icons follow the active controller
  and every color is configurable. Shapes: Xbox, PlayStation (touchpad, light bar) and Steam Controller 2
  (trackpads, back buttons); fixed scenes: `visual_gamepad_xbox.tscn`, `visual_gamepad_playstation.tscn`,
  `visual_gamepad_steam_controller_2.tscn`. Fingers on touchpads and trackpads show as dots (bigger with more
  pressure). With `show_motion` the drawing tilts with the controller and a dot shows the gyro's rotation speed; the
  motion sensors are only switched on while the visual is shown (on in the PlayStation and Steam Controller 2 scenes).
  `GaisVisualKeyboardAndMouse` highlights actions in color: each group is an `GaisActionHighlightGroup` resource with
  label, color, actions (picked from a list), style (frame / fill / both), frame width, display mode
  (all / first N / cycle), optional pulsing and a pin with a line to the key.
- **Input contexts** – group actions (e.g. "gameplay", "menu") and switch them off with
  `GaisInput.disable_context("gameplay")` or `switch_to_context("menu")`, also per player. Switched-off actions read as
  not pressed in `GaisInput`, in combos and in the input buffer.
- **Accessibility** – per profile (so also per player): toggle instead of hold, inverted axes, own stick deadzone
  and named sensitivities. Ready-made options menu parts: `GaisAccessibilityToggle` and `GaisAccessibilityRange` (attach to your buttons and sliders).
- **Hold, double tap, charge** – `GaisActionTrigger` resources press a target action when an action is held, tapped
  twice or charged and released (`GaisInput.get_charge()`).
- **Icons in text** – `GaisInputTextPrompt` shows "Press [input=jump] to jump" with the icon of the current binding,
  also per player (`player_number`), and updates on device switch, rebinding and language change.
- **Translation** – all plugin texts live in `translations/gais_translations.csv` (English, German) and can be
  extended with more languages in Excel. Off by default (**Gais → Localization → Translate Texts**).
- **Export / import bindings** – `GaisInputLoader.export_profile(path)` and `import_profile(path)` write / read a
  profile's keys, combos and accessibility options as one JSON file.
- **Icon themes as resources** – which icons belong to which device is defined in a `GaisDeviceThemeMapping`
  resource (`resources/kenney_device_mapping.tres`) and can be swapped. The icon theme editor
  (`demo/icon_theme_preview.tscn`, run with F6) shows, creates and edits themes: preview of every icon, folder
  analysis, auto-map, duplicate warning and a live input test.
- **VR icons** – `GaisVRIconTheme` maps OpenXR action names (e.g. `trigger`, `grip`, `ax_button`, `primary`) to icons
  per hand, because VR controllers send no `InputEvent`s. Variants like `trigger_click`, `trigger_touch` or
  `ax_touch` are resolved automatically. Ready-made themes: Meta Quest, Valve Index, Steam Frame
  (`resources/icon_themes/kenney_meta_quest.tres`, `kenney_valve_index.tres`, `kenney_steam_frame.tres`).

  `GaisDeviceManager` switches to the VR device as soon as a VR controller is used (`is_vr_active()`; without a
  matching profile `vr_fallback_device` is used) and returns the icons of the active device:

  ```gdscript
  var hand := GaisVRIconTheme.hand_of($LeftController)
  $Icon.texture = load(GaisDeviceManager.get_vr_icon_path(hand, "trigger_click", 0))
  $Stick.texture = load(GaisDeviceManager.get_vr_vector_icon_path(hand, "primary", stick_value, 0))
  ```

### Known limitations

- **Touch / mobile is not supported.** GAIS is built for keyboard, mouse, controllers and VR. There are no
  on-screen sticks or buttons and no touch icons.
- **Not tested on real hardware yet:** VR controllers (Meta Quest, Valve Index, Steam Frame), trackpads and
  touchpads, the gyro display, the controller light, how the keyboard, mouse and controller visuals look on screen. Only tested automatically (without a
  window): input from native OS windows, per-player buffer, `GaisSingleInputPrompt` with `player_number`, combo menus
  without `GaisComboManager`, icon picker and live test in the theme editor, `GaisInput` (contexts, accessibility,
  triggers), `GaisInputTextPrompt`, export/import and the translation.

### Installation

1. Install the plugin from the [Godot Asset Store](https://store.godotengine.org), or copy
   `addons/gais_godot_advanced_input_system/` into your project's `addons/` folder.
2. Enable the plugin in **Project → Project Settings → Plugins**.
3. The plugin registers six autoloads (`GaisDeviceManager`, `GaisComboManager`, `GaisInputLoader`, `GaisInputBuffer`,
   `GaisLocalPlayers`, `GaisInput`) and adds a few example actions to the InputMap (`ui_plus`, `ui_minus`, `ui_delete`, `ui_reset`,
   `up`, `down`, `left`, `right`, `combo_attack`, `combo_magic`, `combo_block`).
4. **Turn off parts you don't need:** in **Project → Project Settings → Globals → Autoload** you can simply remove
   `GaisComboManager` (combos), `GaisInputBuffer`, `GaisLocalPlayers` (local multiplayer) and `GaisInput` (contexts,
   accessibility, triggers) if the game doesn't use them. The rest of the plugin keeps working; the combo menus then
   just show nothing. `GaisDeviceManager` is needed for all icons and must stay. `GaisInputLoader` loads saved bindings and
   profiles on start; without it only the default keys apply.
5. **Updates:** if a new plugin version brings a new autoload, the plugin adds it itself on the next editor start
   (no disable/enable needed). It remembers which autoloads it already knew in the hidden setting
   `gais/plugin/known_autoloads`, so an autoload you removed on purpose stays removed. Disabling and enabling the
   plugin adds all six again.
6. **Names with the `Gais` prefix:** every global class and autoload of the plugin starts with `Gais`
   (e.g. `GaisDeviceManager`, `GaisInputPromptList`, `GaisComboLibrary`) so it can't clash with names from your game.
   File names have no prefix.

### Quick start

```gdscript
func _ready() -> void:
    GaisDeviceManager.device_changed.connect(_on_device_changed)
    GaisComboManager.combo_executed.connect(func(combo): print("Combo: ", combo))
    # Change a combo from code (saved) or reset it
    GaisComboManager.set_sequence(&"combo_attack", [&"down", &"down", &"up"])
    GaisComboManager.reset_sequence(&"combo_attack")
    # Pause (time stands still) / resume / cancel all running combos
    GaisComboManager.pause_combos()
    GaisComboManager.resume_combos()
    GaisComboManager.reset_all_combos()

func _on_device_changed(device: GaisDeviceThemeMapping.DeviceType) -> void:
    var event: InputEvent = InputMap.action_get_events(&"up")[0]
    $Icon.texture = load(GaisDeviceManager.get_icon_path(event, 0))
```

An example scene is located at `addons/gais_godot_advanced_input_system/demo/demo.tscn`.

### Settings & notes

- **Settings:** all switches live in **Project → Project Settings → General → Gais**, one section per manager
  (Device Manager, Combo Manager, Input Loader, Local Players, Input Buffer, Gais Input, Localization). Godot (still in 4.8) cannot show tooltips for custom project settings, so
  they are described here (and in `data/gais_settings.gd`, `GaisSettings.get_description()`). In code, read and
  change them via `GaisSettings` (e.g. `GaisSettings.get_float(GaisSettings.COMBO_TIME_WINDOW)`); changes at
  runtime last until the game ends.
  Every manager has its own debug switches, all off by default (`Debug Device Detection` / `Debug Icon Paths` in the
  Device Manager, `Debug Prints` in all others). They print with a prefix, e.g. `[GaisLocalPlayers] P2 joined with joypad 0 …`.

| Section | Setting | Default | Description |
|---|---|---|---|
| Device Manager | Device Mapping | `Kenney mapping` | GaisDeviceThemeMapping resource with icon themes and controller detection. Falls back to the bundled Kenney mapping if the path is invalid. |
| Device Manager | Joypad Switch Deadzone | `0.2` | How far a stick/trigger must move before the active device switches to the controller (ignores stick drift). |
| Device Manager | VR Activity Threshold | `0.5` | How far a VR trigger/stick must move before the active device switches to VR. |
| Device Manager | Release Flash Ms | `200` | How long the virtual keyboard lights up keys that Windows only reports on release (Print Screen). |
| Device Manager | Debug Device Detection | `false` | Print name, GUID, vendor/product ID and result of every controller detection. |
| Device Manager | Debug Icon Paths | `false` | Print every get_icon_path() call. |
| Device Manager | Debug Icon Paths By Name | `false` | Print every get_icon_path_by_name() call. |
| Device Manager | Vibration Enabled | `true` | Allow controller vibration and VR haptics (vibrate(), play_haptic(), vibrate_vr()). Turn off for an in-game 'vibration off' option. |
| Device Manager | Vibration Strength | `1.0` | Global vibration strength, every vibration is multiplied by it (e.g. a player's vibration slider). |
| Device Manager | VR Haptic Action | `haptic` | Name of the haptic output action in your OpenXR action map (Godot's default map calls it 'haptic'). |
| Combo Manager | Combo Library | `demo library` | GaisComboLibrary resource with all combos. Falls back to the bundled demo library if the path is invalid. |
| Combo Manager | Default Time Window | `2.0` | Time window in seconds for combos without their own time window. |
| Combo Manager | Default Mode | `Strict With Ignores` | What a wrong input does for combos without their own mode. Loose ignores it, Loose With Breakers only breaks on breaker actions, Strict always breaks, Strict With Ignores breaks except on ignored actions. |
| Combo Manager | Timing Mode | `Per Step` | Per Step = the time window restarts with every correct step. Whole Combo = the whole combo must be done within the time window. |
| Combo Manager | Global Cooldown | `0.5` | After a combo fires, combos are blocked for this long (combos can override it). With Cancel Others On Trigger off, only the fired combo is blocked. |
| Combo Manager | Cancel Others On Trigger | `true` | When a combo fires, all other running combos are reset. Off = they keep their progress, e.g. W,W,W fires and W,W,A can still finish with A. |
| Combo Manager | Consume Final Input | `true` | The input event that completes a combo is marked as handled, so GUI and _unhandled_input() don't see it (only the combo action fires). Polling with Input.is_action_pressed() still sees the key. Off = the event goes on as usual. |
| Combo Manager | Input Source | `All Input` | All Input counts every press, even if a focused menu button uses it too. Unhandled Only counts only input no menu has used. |
| Combo Manager | Axis Threshold | `0.5` | How far a stick/trigger must move to count as one combo step. |
| Combo Manager | Start Paused | `false` | Start paused (e.g. in the main menu). Call GaisComboManager.resume_combos() when gameplay starts. |
| Combo Manager | Follow Tree Pause | `true` | Pause all combos automatically while get_tree().paused is true; remaining time is frozen. |
| Combo Manager | Ignored Actions | `[]` | Actions that never break a combo in Strict With Ignores mode. |
| Combo Manager | Ignore Prefixes | `["ui_"]` | Every action whose name starts with one of these is ignored too (Strict With Ignores). |
| Combo Manager | Breaker Actions | `[]` | Actions that break a running combo in Loose With Breakers mode. |
| Combo Manager | Load Saved Combos | `true` | Load combos the player changed (combo_settings.json in the active profile) on start. |
| Combo Manager | Save Changed Combos | `true` | Save combos the player changes to combo_settings.json in the active profile. |
| Combo Manager | Highlight Duplicate Combos | `true` | Mark combos in the combo menus (GaisComboEditPrompt) with Duplicate Color when another enabled combo has exactly the same sequence. |
| Combo Manager | Duplicate Color | `red` | Color of the duplicate marker in the combo menus. |
| Combo Manager | Debug Prints | `false` | Print a message for every combo that fires. |
| Input Loader | Load Saved Bindings | `true` | Load the player's key bindings (custom_input_settings.json in the active profile) on start and apply them to the InputMap. |
| Input Loader | Save Changed Bindings | `true` | Save key bindings the player changes in the rebinding menus to custom_input_settings.json in the active profile. |
| Input Loader | Highlight Duplicate Bindings | `true` | Mark key/button slots in the rebinding menus with Duplicate Color when the same input is bound more than once. |
| Input Loader | Duplicate Color | `red` | Color of the duplicate marker in the rebinding menus. |
| Input Loader | Cancel Hold Time | `0.5` | While a slot waits for a new input, ui_cancel/ui_delete of the same device type must be held this long to cancel/delete; a short press binds them (so e.g. controller B or Escape stay bindable). 0 = instant (those inputs can't be bound). |
| Input Loader | Delete Saves On Disable | `false` | Delete all save profiles (user://gais/) of this project on the developer's PC when the plugin is disabled in the editor. Off = the saves stay. |
| Input Loader | Debug Prints | `false` | Print loaded bindings, profile changes (switch, create, delete, rename) and export / import results. |
| Local Players | Max Players | `4` | Maximum number of local players (split screen / couch co-op). |
| Local Players | Join Action | `ui_accept` | While joining is on (start_joining()), a controller or the keyboard that presses this action becomes a new player. |
| Local Players | Leave Action | `` | A joined player who presses this action leaves. Empty = players only leave when the game calls leave(). |
| Local Players | Keyboard Can Join | `true` | Keyboard + mouse can join as one player (off = controllers only). |
| Local Players | Join On Start | `false` | Joining is on from the start. Off = the game calls start_joining() (e.g. in the lobby). |
| Local Players | Profile Prefix | `player_` | A joining player gets the save profile <prefix><number> (e.g. player_2) for own key bindings and combos. Empty = no profile (players use the InputMap, nothing is saved; the game can call set_player_profile()). |
| Local Players | Controller Light | `true` | Controllers with an LED light (e.g. PlayStation light bar) light up in the player's color (GaisLocalPlayer.color) when joining or reconnecting. Call refresh_controller_light(player) after changing the color. |
| Local Players | Debug Prints | `false` | Print joins, leaves, disconnects / reconnects, admin changes, joining on/off and binding changes per player. |
| Input Buffer | Enabled | `true` | Remember action presses for a short time, so GaisInputBuffer.consume(action) still sees a press made slightly too early (e.g. jump before landing). |
| Input Buffer | Buffer Time | `0.15` | How long a press stays buffered when is_buffered()/consume() are called without their own window. |
| Input Buffer | Buffered Actions | `[]` | Actions that are buffered. Empty = all actions of the InputMap. |
| Input Buffer | Debug Prints | `false` | Print every buffered press and every consumed press. |
| Gais Input | Contexts | `{}` | Input contexts. Key = context name (e.g. "menu"), value = array of action names (an entry ending in * matches a prefix, e.g. "ui_*"). A switched-off context makes its actions read as not pressed in GaisInput, combos and the input buffer. Actions in no context are always active. |
| Gais Input | Contexts Disabled On Start | `[]` | Contexts that are switched off when the game starts. |
| Gais Input | Trigger Library | `` | GaisActionTriggerLibrary with hold / double tap / charge triggers. Empty = none (GaisInput.add_trigger() still works). |
| Gais Input | Debug Prints | `false` | Print context changes, accessibility changes, fired triggers and released charges. |
| Localization | Translate Texts | `false` | Translate the GAIS texts (menus, tooltips, key names) with translations/gais_translations.csv into the language of TranslationServer.get_locale(). Off = the GAIS texts stay English. |

- **Combo action:** a fired combo presses its action briefly, until `_process` **and** `_physics_process` have seen
  it (`is_action_just_pressed` works in both). The event that completes the combo is marked as handled so the game
  doesn't react twice (`Consume Final Input`, default on). Disabling the plugin keeps the saves (profiles); only
  `Delete Saves On Disable` removes them.
- **Input before the game:** `GaisDeviceManager`, `GaisInputBuffer` and `GaisLocalPlayers` listen to the main window and to
  native OS windows (`window_input`) before the scene tree gets the event (so does `GaisInput`). If a game node marks an event as handled in `_input()`,
  the device still switches and the buffer and the players still see the press.
- **Custom mapping:** copy `kenney_device_mapping.tres` (themes, start and fallback devices, detection strings,
  vendor/product IDs), e.g. to `res://input/my_device_mapping.tres`, adjust it and select it in
  **Gais → Device Manager → Device Mapping**. The plugin folder stays untouched, updates overwrite nothing. If the
  path is invalid, the Kenney mapping is used.
- **Custom combos:** same with `resources/default_combo_library.tres` (demo combos): copy it, add combos in the
  inspector and select it in **Gais → Combo Manager → Combo Library**. Each combo can override time window, mode and
  cooldown and has a priority: if several combos complete on the same input, the highest one wins.
- **Input source (Gais → Combo Manager → Input Source):** `All Input` (default) counts every press, even if a menu
  button handles it afterwards. `Unhandled Only` only counts input no menu has used.
- **Pause:** `pause_combos()` stops all combos and freezes their remaining time; `resume_combos()` continues
  them. With `Follow Tree Pause` (on by default) this happens automatically while `get_tree().paused` is true.
  With `Start Paused` the manager starts paused, e.g. in the main menu, until the game calls `resume_combos()`.
- **Profiles:** bindings and combos are saved per profile in `user://gais/profiles/<name>/`
  (`custom_input_settings.json`, `combo_settings.json`, with a version number). The files hold plain data (JSON) only,
  so a changed or shared save file cannot run code (ConfigFile and `.tres` could). Old `.cfg` files are checked and
  converted once; if they contain scripts or resources they are not loaded but renamed to `.rejected`. The profile
  `default` always exists; old save files in `user://` are moved there automatically on the first start. Only what
  differs from the project defaults is saved: opening a menu saves nothing, and "reset" deletes the entry, so later
  changes of the default keys reach the player. Switch with
  `GaisInputLoader.switch_profile("Player 2")`: it resets the InputMap to the project defaults, applies the profile's
  bindings and combos and emits `GaisInputLoader.profile_changed`; rebinding and combo menus rebuild themselves. More:
  `list_profiles()`, `create_profile(name, copy_from)`, `delete_profile(name)`, `rename_profile(old, new)`,
  `get_current_profile()` (file handling in `GaisProfiles`).
- **Vibration:** `GaisDeviceManager.vibrate(weak, strong, duration)` vibrates the active controller, `stop_vibration()`
  stops it. Patterns are `GaisHapticPattern` resources made of `GaisHapticStep`s (motors, duration, pause, repeat):
  `GaisDeviceManager.play_haptic(pattern)`. VR: `vibrate_vr(hand, amplitude, duration)` and `play_haptic_vr(hand, pattern)`
  via OpenXR. On/off switch and global strength under **Gais → Device Manager** (e.g. for a vibration slider).
  Patterns run per controller or VR hand: a new pattern on controller 2 does not cancel the one on controller 1.
- **Controller light:** `GaisDeviceManager.set_controller_light(color)` colors a controller's LED (e.g. the
  PlayStation light bar). In local multiplayer every controller lights up in the player's color on join and reconnect
  (**Gais → Local Players → Controller Light**, default on; after changing the color call
  `GaisLocalPlayers.refresh_controller_light(player)`).
- **Input buffer:** the `GaisInputBuffer` autoload remembers presses for a short time (default 0.15 s). Instead of
  `Input.is_action_just_pressed("jump")` the game asks `if is_on_floor() and GaisInputBuffer.consume(&"jump")`, so a press
  shortly before landing still counts. More: `is_buffered()`, `get_age()`, `clear()`, `buffer_press()`, `clear_all()`.
  In local multiplayer every player has an own buffer (their device and bindings):
  `GaisInputBuffer.consume(&"jump", -1.0, player)`, signal `player_action_buffered`. Settings under
  **Gais → Input Buffer**.
- **Local multiplayer (split screen / couch co-op):** Godot's InputMap knows no players,
  `Input.is_action_pressed("jump")` is true whichever controller presses it. The `GaisLocalPlayers` autoload gives every
  player one device and answers per player: call `GaisLocalPlayers.start_joining()` (e.g. in the lobby), then every
  device that presses the join action (default `ui_accept`) becomes a new player (signal
  `player_joined(player, device)`). In the game: `GaisLocalPlayers.get_vector(player, &"left", &"right", &"up", &"down")`,
  `is_action_pressed(player, action)`, `is_action_just_pressed()`, `is_action_just_released()`,
  `get_action_strength()`, `get_axis()`. Players keep their slot (index) when others leave. More: `join(device)`,
  `leave(player)`, `leave_all()`, `stop_joining()`, `get_players()` (`GaisLocalPlayer` with `index`, `device`,
  `connected`, `data`), `get_player_for_event(event)`, `is_event_for_player(event, player)`, `set_player_device()`,
  `vibrate(player, …)`, `play_haptic(player, pattern)`. A disconnected controller keeps its slot
  (`player_device_lost` / `player_device_restored`). The player who joined first is the **admin**
  (`get_admin_player()`, `is_admin(player)`, signal `admin_changed`), e.g. for buttons only one player may press.
  If the admin leaves, the next player in join order becomes admin and keeps their slot. Icons per player:
  `GaisDeviceManager.get_icon_path(event, style, true, GaisLocalPlayers.get_device_type(player))`.
  **Split screen:** `GaisSplitScreenContainer` (a Container) with one `SubViewportContainer` per player as children
  (child 0 = player 1, each with a `SubViewport` and a camera). It arranges the visible views (1 = full screen,
  2 = side by side or stacked, 3–4 = 2×2, up to 8), shows only views of joined players (`follow_local_players`;
  when a player leaves, their view disappears and the others share the space; `min_visible` = minimum number of
  views, e.g. before anyone joined)
  and lets all views show the world of the first one (`share_world`). Example: `demo/split_screen_demo.tscn`.
  Settings under **Gais → Local Players**.
  *Two players on one keyboard:* `GaisLocalPlayers` gives the whole keyboard to one player. For a shared keyboard, simply
  create separate actions per player in the InputMap (e.g. `up_1` = W, `up_2` = I) and read them with
  `Input.is_action_pressed()` as usual.
  *Own keys and combos per player:* every joining player gets an own save profile `player_<number>`
  (**Gais → Local Players → Profile Prefix**, empty = no profiles; or `GaisLocalPlayers.set_player_profile(player, "Anna")`)
  that stores the player's key bindings and combos. Controller bindings work for every player's controller, also when
  the InputMap stores them with "Device 0" (the player's device decides, not the binding's). `GaisInputPromptList`, `GaisMultiInputComboPrompt`, `GaisComboEditList` and
  `GaisComboEditPrompt` have the option `player_number` (1 = player 1, 2 = player 2, …, 0 = single player; in code `local_player` = index from 0): the menus then show the icons
  of the player's device, only that device can enter new keys, and changes only apply to that player (the InputMap
  stays unchanged). In code: `GaisLocalPlayers.get_action_events()`, `set_action_events()`, `reset_action()`,
  `reset_all_actions()`, signal `player_bindings_changed`. The `GaisComboManager` keeps own progress and own sequences per
  player (`get_sequence(combo, player)`, `set_sequence(combo, sequence, save, player)`, …), detects them with the
  player's bindings and presses the combo action only for that player:
  `GaisLocalPlayers.is_action_just_pressed(player, &"combo_attack")`. Per-player signals: `player_combo_executed`,
  `player_combo_progress_updated`, `player_combo_reset` (`GaisComboHUD.player_number` shows only this player's progress).
  Duplicate bindings are counted per player. While players have joined, devices without a player fire no combos
  (not even the single player combos). If the game changes InputMap bindings by code, players see them from the
  next frame on (changes through the GAIS menus at once). If you need them in the same frame, call
  `GaisLocalPlayers.refresh_bindings()`.
  *Own menu focus per player:* Godot has one focus per viewport, and `ui_up`/`ui_down`/… of every device move it.
  `GaisLocalPlayerFocus` (a Node with `player`, `menu_root`) gives a player an own focus: while 2 or more players have
  joined (`mode`, or `ALWAYS`), the real focus stays on an invisible dummy button and the player moves a frame in
  their color (`GaisLocalPlayer.color`) along the focus neighbors, with their own device and bindings. `ui_accept`
  presses the button, `ui_cancel` emits `cancel_pressed`, `ui_plus`/`ui_minus`/`ui_delete`/`ui_reset` go to the
  rebinding rows, `ui_accept` on an OptionButton (combo steps) opens an own list for
  this player only (the real popup would take input from every device): up/down selects, `ui_accept` picks,
  `ui_cancel` closes. Note: Godot (also 4.8) binds `ui_cancel` to Escape only; add B to `ui_cancel` in the project
  settings so controller players can cancel with B. Several players can share
  one menu (nested frames). Mouse: the keyboard + mouse player clicks their menu as usual with the left mouse button
  (their frame jumps to the clicked button); a click on an OptionButton opens the same own list (click an item to pick
  it, click outside to close), because the real popup would also take input from other players. Clicks into the menus
  of controller players are blocked, the mouse wheel scrolls everywhere. `GaisLocalPlayerFocus.link_column([row1, row2, …, back_button])` links rows and buttons into a
  closed loop; `link_columns([column1, column2, …])` links several columns side by side (up/down inside a column,
  left/right to the same height in the neighboring column). With `loop_keys` / `loop_steps` = false the key / step buttons
  at the edge leave the row sideways instead of going around (for whole lists: `loop_row_buttons`). Lists may stand
  directly in a column and count as their rows, hidden buttons are skipped: `await list.rows_built` (or `is_built()`),
  then `link_columns([[key_list], [combo_list, reset_button], [back_button]])`. `get_rows()` returns the generated rows, `GaisLocalPlayerFocus.entry_of(row)` their entry button (e.g. for `focus()`). In the demo, Escape / Start opens the pause menu of the player who pressed it in their own view
  (move hint with icons, then three columns: the 4 move keys | the three combos (attack, magic, block; the player flashes white, cyan or yellow) and "Reset all bindings" (resets this player's keys and combos to the default) | "Invert up/down", export/import, language, "Leave game",
  "Quit game" for the admin, Back; columns wrap below in narrow views; left/right switches the column); several players can have their menu open at the same time.
  "Leave game" logs out only this player, the others keep playing. The demo uses `mode = ALWAYS`, so even with one player a controller that did not
  join can't use the menu. Only the player with an open menu
  stands still, the others keep playing (no `get_tree().paused`, so the combos can be tried out in the menu). If a player's controller disconnects, their pause menu opens with "Controller disconnected" (their figure stops) until
  they reconnect and close it. The keyboard player's focus frame follows the mouse (`GaisLocalPlayerFocus.follow_mouse`).
  New players can also join while menus are open; when a combo
  changes from outside (reset, code), `GaisComboEditPrompt` shows the new steps right away.
- **GaisInput (contexts, accessibility, triggers):** instead of `Input.is_action_pressed("jump")` the game asks
  `GaisInput.is_action_pressed(&"jump")` (or `is_action_just_pressed`, `is_action_just_released`,
  `get_action_strength`, `get_axis`, `get_vector`). The last parameter is the player: `-1` (default) = single player
  via `Input`, `0`, `1`, … = a local player via `GaisLocalPlayers`. On top of that:
  *Contexts:* in **Gais → Gais Input → Contexts** as a dictionary, e.g. `{"gameplay": ["up", "down", "jump"],
  "menu": ["ui_*"]}` (`*` at the end = every action starting with it), or in code `define_context(name, actions)`.
  `disable_context()`, `enable_context()`, `switch_to_context("menu")` (all others off), `enable_all_contexts()`,
  `is_action_enabled()`, signal `context_changed`; with a player index only for that player. Actions in no context
  are always active. Switched-off actions also don't count as combo steps and are not buffered. GAIS does not change
  `Input` itself: `Input.is_action_pressed()` still sees the key.
  *Accessibility (per profile, saved in `accessibility.json`):* `set_toggle_mode(action, true)` (one press switches
  on, the next one off), `set_axis_inverted(&"look_up", &"look_down", true)`, `set_stick_deadzone(0.25)` (`-1` = the
  InputMap deadzone), `set_sensitivity("camera", 1.5)` / `get_sensitivity("camera")` (the game multiplies with it),
  `reset_accessibility()`, signal `accessibility_changed`. For the options menu: `GaisAccessibilityToggle` (toggle
  mode or invert, for any button) and `GaisAccessibilityRange` (deadzone or sensitivity, for any slider or spin box),
  each with `player_number`. Both are separate nodes with `target`; without `target` they use their parent. Your buttons
  and sliders keep their own scripts.
  *Triggers:* an `GaisActionTriggerLibrary` (list of `GaisActionTrigger`) in **Gais → Gais Input → Trigger Library** or
  `GaisInput.add_trigger(trigger)`. Types: `HOLD` (hold the source action for `time` seconds), `DOUBLE_TAP` (second
  press within `time`), `CHARGE` (charge, fire on release from `min_charge` on; progress with `get_charge(action)`,
  signal `charge_released(action, charge, fired, player)`). When a trigger fires, the target action is pressed
  briefly like a combo: if it is in the InputMap (without keys), `Input.is_action_just_pressed(&"super_jump")` works
  too. Signal `trigger_fired`. With local players every player has own triggers.
- **Icons in text:** `GaisInputTextPrompt` is a separate node with `target` (a RichTextLabel; without `target` the
  parent), so your label keeps its own script. Write the text into the label as usual (editor or
  `label.text = …` in code; new texts are picked up automatically), e.g.
  `"Press [input=jump] to jump"`. Every tag becomes the icon of the current binding. Tag options: `player=2`
  (binding and device of player 2), `style=1` (icon style), `index=2` (second binding), `text` (name instead of the
  icon), `pressed=1` (this style while the key is held). Without an icon the name is shown in brackets, e.g. `[Space]`.
  Size via `icon_height` (0 = font height). Style for the whole label: `style_index`; style while pressed:
  `pressed_style_index` (default -1 = icons never switch). Only labels with a pressed style check the keys every frame,
  and they rebuild the text only on press and release.
  For your own RichTextLabels: `text = GaisInputText.to_bbcode("…[input=jump]…")`. A texture between two labels does
  not work well with translations because every language builds the sentence differently; the tag moves with the
  translation.
- **Translation:** **off** by default, the GAIS texts stay English. Switch it on with **Gais → Localization →
  Translate Texts** (or at runtime `GaisTranslation.set_enabled(true)`). All plugin texts (menus, tooltips, key names, demo) live in `translations/gais_translations.csv`:
  first column = key (the English text), then one column per language (`en`, `de`). Edit it in Excel (save as
  "CSV UTF-8"); Godot imports it automatically. The plugin loads it into its **own translation domain** `gais`, not
  into the game's translations, so short keys like "Delete" or "Left" never change texts of the game. The language
  follows `TranslationServer.set_locale()`. `GaisTranslation.translate(text)` looks in the GAIS texts first, then in
  the game's translations (so action names like "Combo Attack" can be translated in your own CSV). New language: add
  a column (e.g. `fr`) to the CSV and `gais_translations.fr.translation` to `GaisTranslation.FILES`, or load an own
  translation with `GaisTranslation.add_translation()`. Open menus pick up a new language when they are rebuilt;
  `GaisInputTextPrompt` right away.
- **Export / import:** `GaisInputLoader.export_profile("user://my_keys.json")` saves keys, combos and accessibility of
  the active profile (or `export_profile(path, profile)`) into one file, `import_profile(path, profile)` reads it and
  applies it at once (also for local players using that profile). Every value is checked and rebuilt, a shared file
  cannot run code. Returns `OK` or an error code. Where the button sits in the game (and whether it uses a
  `FileDialog`) is up to the game; the split screen demo has "Export bindings" / "Import bindings" in the pause menu.
- **Cancelling a rebind:** while a slot waits for a new input, `ui_cancel` cancels and `ui_delete` clears the
  binding. If the input comes from the same device type as the slot (e.g. controller B in a controller slot), it
  must be **held** (default 0.5 s, **Gais → Input Loader → Cancel Hold Time**); a short press binds it like any other
  input, so B, Escape and Delete stay bindable. From the other device type (e.g. Escape in a controller slot) they
  act at once. `0` = always instant.
- **Duplicate bindings:** if the same input is bound more than once in the rebinding menus, all those slots get a
  red frame (**Gais → Input Loader → Highlight Duplicate Bindings**, color via `Duplicate Color`). If two enabled
  combos have exactly the same sequence, both are marked red in the combo menu
  (**Gais → Combo Manager → Highlight Duplicate Combos**). In code: `GaisComboManager.count_same_sequence(name)` and
  `GaisComboManager.get_duplicate_combos()`. The tooltip still shows the count.
- **Keyboard layouts:** with `Auto` (default) every key of the virtual keyboard shows the character the OS reports
  for it, so any layout works (German, French, Swiss, Nordic, ...). Fixed choices are QWERTY, QWERTZ (with ß ´ Ü + Ö Ä
  # -) and AZERTY (with ² & é " ' ( - è _ ç à ) ^ $ ù *). Characters without a Kenney icon are shown as text.
- **Steam Input:** when a game runs through Steam, Steam Input can remap controllers. On the Steam Controller
  and Steam Deck the left trackpad is mapped to the D-pad by default: swiping there reaches the game as a real
  D-pad press and cannot be told apart from it. Fix: set a default Steam Input configuration for your game in
  Steamworks or disable Steam Input for the game. Players can also change the binding in Steam. Steam Input
  also reports every Valve controller as "Steam Controller"; GAIS tells them apart by product ID.

### Folder structure

| Folder | Contents |
|---|---|
| `core/` | Autoloads: device detection, combo system, loading saved bindings, input buffer, local multiplayer, `GaisInput` |
| `data/` | Resource classes: icon themes, device mapping, save data, triggers, accessibility |
| `translations/` | `gais_translations.csv` (plugin texts, English + German) |
| `resources/` | Ready-made resources (default device mapping for the Kenney icons, demo combos) |
| `ui/` | Building blocks for menus, HUD and visual devices |
| `demo/` | Example scenes (incl. split screen demo) |
| `kenney_input-prompts_1.5/` | Icon pack by Kenney (CC0, see below) |

**Removing the Kenney pack:** the full pack is included as an example. If you use your own icons, you can delete
the `kenney_input-prompts_1.5/` folder once your own device mapping is selected (otherwise icons are missing).
Godot exports all resources by default; to ship only used icons, choose "Export selected scenes" under
*Resources* in the export preset, or exclude the folder with a filter
(e.g. `addons/gais_godot_advanced_input_system/kenney_input-prompts_1.5/*`).

**Tests:** the project folder contains `tests/` (not part of the plugin). Open `tests/test_runner.tscn` and press F6,
or run without a window: `godot --headless --path . res://tests/test_runner.tscn` (exit code 0 = all green).
A script error (SCRIPT ERROR) during a test also fails it, even if all asserts before it passed.
Only the multiplayer tests: `tests/multiplayer_test_runner.tscn`. Single suites from the command line:
`… res://tests/test_runner.tscn -- --suites=test_local_players,test_player_focus`.
The tests cover combo detection, settings, save files (the real save files are backed up and restored), icon themes
including the icon files on disk, keyboard layouts, duplicate marking, cancelling a rebind, profiles, input buffer,
vibration, local multiplayer, contexts, accessibility, triggers, icons in text, export/import and translation.

### Credits & license

- Plugin code: free under the **MIT License** (© 2026 DemiDeityDevelopment), see [LICENSE](LICENSE). A copy also
  lives in the plugin folder (`addons/gais_godot_advanced_input_system/LICENSE`), so it is included when only the plugin
  folder is shared (e.g. Asset Store). MIT allows use, modification and redistribution, also commercially; only the
  license text must be kept.
- Input icons: **[Input Prompts 1.5 by Kenney](https://www.kenney.nl)**, released under
  [CC0 1.0](http://creativecommons.org/publicdomain/zero/1.0/). Attribution is not required, but credit is
  given gladly. The original license file is at
  `addons/gais_godot_advanced_input_system/kenney_input-prompts_1.5/License.txt`.
- Controller glyphs depict button symbols of console manufacturers. Trademarks such as Xbox, PlayStation,
  Nintendo Switch and Steam belong to their respective owners; this project is not affiliated with them.
