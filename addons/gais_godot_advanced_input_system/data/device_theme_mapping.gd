@tool
extends Resource
class_name GaisDeviceThemeMapping

## Which GaisDeviceThemeMapping resource the GaisDeviceManager loads is set under
## Project -> Project Settings -> Gais -> Device Manager -> Device Mapping (GaisSettings.DEVICE_MAPPING).
## Thresholds and debug switches are under Gais -> Device Manager.
## Bundled mapping (Kenney icons), used if the setting is missing or invalid
const DEFAULT_PATH: String = "res://addons/gais_godot_advanced_input_system/resources/kenney_device_mapping.tres"

enum DeviceType {
	NONE 				=-1,
	KEYBOARD_MOUSE 		= 0,
	GENERIC 				= 1,
	NINTENDO_GAMECUBE 	= 2,
	NINTENDO_WII_U 		= 3,
	NINTENDO_SWITCH 		= 4,
	NINTENDO_SWITCH_2 	= 5,
	PLAYSTATION 			= 6,
	XBOX 				= 7,
	STEAM_CONTROLLER 	= 8,
	STEAM_CONTROLLER_2 	= 9,
	STEAM_DECK 			= 10,
	# --- VR (detected via the OpenXR interaction profile, not via joypads) ---
	META_QUEST 			= 11,
	VALVE_INDEX 			= 12,
	STEAM_FRAME 			= 13
}

## VR device types. They send no InputEvents, their themes are GaisVRIconTheme resources.
const VR_DEVICES: Array[DeviceType] = [DeviceType.META_QUEST, DeviceType.VALVE_INDEX, DeviceType.STEAM_FRAME]

## Device for a controller whose name contains no detection string.
## Only applies to controllers (keyboard/mouse is always KEYBOARD_MOUSE).
@export var controller_fallback_device: DeviceType = DeviceType.GENERIC

## Device the game starts with if no controller is connected at start.
## Example: for an Xbox-only game, set XBOX here.
@export var default_device: DeviceType = DeviceType.KEYBOARD_MOUSE

## VR device if the controller's OpenXR profile contains no detection string.
## Meta Quest fits best, because almost every runtime offers the Touch profile as a fallback.
@export var vr_fallback_device: DeviceType = DeviceType.META_QUEST

@export var themes: Dictionary[DeviceType, GaisInputIconTheme] = {
	DeviceType.KEYBOARD_MOUSE: null,
	DeviceType.GENERIC: null,
	DeviceType.NINTENDO_GAMECUBE: null,
	DeviceType.NINTENDO_WII_U: null,
	DeviceType.NINTENDO_SWITCH: null,
	DeviceType.NINTENDO_SWITCH_2: null,
	DeviceType.PLAYSTATION: null,
	DeviceType.XBOX: null,
	DeviceType.STEAM_CONTROLLER: null,
	DeviceType.STEAM_CONTROLLER_2: null,
	DeviceType.STEAM_DECK: null,
	DeviceType.META_QUEST: null,
	DeviceType.VALVE_INDEX: null,
	DeviceType.STEAM_FRAME: null
}

@export var detection_strings: Dictionary[DeviceType, Array] = {
	DeviceType.NONE: [] as Array[String],
	DeviceType.KEYBOARD_MOUSE: [] as Array[String],
	DeviceType.GENERIC: [] as Array[String],
	DeviceType.NINTENDO_GAMECUBE: ["gamecube"] as Array[String],
	DeviceType.NINTENDO_WII_U: ["wii u", "wiiu", "wii u pro"] as Array[String],
	DeviceType.NINTENDO_SWITCH_2: ["switch 2", "nintendo next", "super switch"] as Array[String],
	DeviceType.NINTENDO_SWITCH: ["switch", "nintendo", "joy-con"] as Array[String],
	DeviceType.PLAYSTATION: ["ps3", "ps4", "ps5", "ps controller", "playstation", "dualsense", "dualshock"] as Array[String],
	DeviceType.XBOX: ["xbox", "xinput"] as Array[String],
	DeviceType.STEAM_DECK: ["steam deck", "steamdeck", "deck"] as Array[String],
	DeviceType.STEAM_CONTROLLER_2: ["controller 2", "v2", "ibex", "triton"] as Array[String],
	DeviceType.STEAM_CONTROLLER: ["steam controller"] as Array[String],
	# VR: compared with the OpenXR interaction profile (e.g. "/interaction_profiles/valve/index_controller")
	DeviceType.META_QUEST: ["oculus", "meta/", "facebook", "touch_controller"] as Array[String],
	DeviceType.VALVE_INDEX: ["index_controller"] as Array[String],
	DeviceType.STEAM_FRAME: ["frame_controller"] as Array[String]
}


## Detection via USB vendor and product ID ("vendor:product" in hex, e.g. "28de:1302").
## Checked BEFORE the names and more reliable: Steam Input reports e.g. every Valve controller
## as "Steam Controller", but passes on the real product ID.
## The GaisDeviceManager prints a controller's IDs with Gais -> Device Manager -> Debug Device Detection.
@export var product_ids: Dictionary[DeviceType, Array] = {
	DeviceType.STEAM_CONTROLLER: ["28de:1102", "28de:1142"] as Array[String],
	DeviceType.STEAM_CONTROLLER_2: ["28de:1302"] as Array[String],
	DeviceType.STEAM_DECK: ["28de:1205"] as Array[String]
}

static func is_vr_device(type: DeviceType) -> bool:
	return type in VR_DEVICES
