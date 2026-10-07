@tool
extends Resource
class_name DeviceThemeMapping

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
	STEAM_DECK 			= 10
}

@export var fallback_device: DeviceType = DeviceType.GENERIC

@export var themes: Dictionary[DeviceType, InputIconTheme] = {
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
	DeviceType.STEAM_DECK: null
}

@export var detection_strings: Dictionary[DeviceType, Array] = {
	DeviceType.NONE: [] as Array[String],
	DeviceType.KEYBOARD_MOUSE: [] as Array[String],
	DeviceType.GENERIC: [] as Array[String],
	DeviceType.NINTENDO_GAMECUBE: ["gamecube"] as Array[String],
	DeviceType.NINTENDO_WII_U: ["wii u", "wiiu", "wii u pro"] as Array[String],
	DeviceType.NINTENDO_SWITCH_2: ["switch 2", "nintendo next", "super switch"] as Array[String],
	DeviceType.NINTENDO_SWITCH: ["switch", "nintendo", "joy-con"] as Array[String],
	DeviceType.PLAYSTATION: ["ps", "playstation", "dualsense", "dualshock"] as Array[String],
	DeviceType.XBOX: ["xbox", "xinput"] as Array[String],
	DeviceType.STEAM_DECK: ["steam deck", "steamdeck", "deck"] as Array[String],
	DeviceType.STEAM_CONTROLLER_2: ["controller 2", "v2", "ibex", "triton"] as Array[String],
	DeviceType.STEAM_CONTROLLER: ["steam"] as Array[String]
}
