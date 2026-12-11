class_name GaisComboContext
extends RefCounted

## The combo states of the single player game (player -1) or of one local player.

var player: int = -1
var states: Dictionary[StringName, GaisComboState] = {}
var cooldown_until_ms: int = 0
