class_name GaisLocalPlayer
extends RefCounted

## One local player (split screen / couch co-op), managed by GaisLocalPlayers.

## Device id of the keyboard + mouse player (same id GaisDeviceManager uses)
const KEYBOARD: int = -2
## Default player colors (focus highlight in menus, demo), by slot
const DEFAULT_COLORS: Array[Color] = [
	Color(0.95, 0.35, 0.3), Color(0.3, 0.6, 0.95), Color(0.35, 0.85, 0.4), Color(0.95, 0.8, 0.25),
	Color(0.8, 0.4, 0.9), Color(0.3, 0.9, 0.9), Color(0.95, 0.55, 0.2), Color(0.85, 0.85, 0.85),
]

## Slot of the player (0 = player 1). Stays the same while others join or leave.
var index: int = -1
## Joypad device id, or KEYBOARD
var device: int = KEYBOARD
## Color of the player, e.g. for the menu focus highlight (GaisLocalPlayerFocus). Default by slot.
var color: Color = Color.WHITE
## false while the player's controller is disconnected (the slot is kept)
var connected: bool = true
## Save profile of the player (own key bindings and combos, see GaisProfiles).
## "" = no profile: the player uses the InputMap and nothing is saved.
var profile: String = ""
## Own key bindings: action -> events. Actions not in here use the InputMap.
var bindings: Dictionary[StringName, Array] = {}
## Join order (counts up with every join). The player with the lowest value is the admin
## (GaisLocalPlayers.get_admin_player()).
var join_order: int = 0
## Free storage for the game (name, color, character, ...)
var data: Dictionary = {}


func _init(p_index: int = -1, p_device: int = KEYBOARD) -> void:
	index = p_index
	device = p_device
	color = default_color(p_index)


static func default_color(p_index: int) -> Color:
	return DEFAULT_COLORS[maxi(p_index, 0) % DEFAULT_COLORS.size()]


func is_keyboard() -> bool:
	return device == KEYBOARD


## Player number for UI texts (index + 1)
func get_number() -> int:
	return index + 1
