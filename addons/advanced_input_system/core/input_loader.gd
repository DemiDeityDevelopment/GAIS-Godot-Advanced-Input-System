extends Node

func _ready() -> void:
	_load_saved_inputs()

func _load_saved_inputs() -> void:
	# Nutzt jetzt den neuen, sicheren Klassennamen
	var res: PlayerInputSaveData = PlayerInputSaveData.get_instance()
	
	var all_actions: Array[StringName] = InputMap.get_actions()
	
	for action: StringName in all_actions:
		var saved_events: Array = res.get_saved_action(action)
		
		var has_valid_events = false
		for event in saved_events:
			# Prüft, ob es nicht null ist UND wirklich ein InputEvent ist
			if event != null and event is InputEvent:
				has_valid_events = true
				break
				
		if has_valid_events:
			# 1. Alte Standard-Events aus dem Speicher werfen
			InputMap.action_erase_events(action)
			
			# 2. Die gespeicherten Events des Spielers einfügen
			for event in saved_events:
				if event != null and event is InputEvent:
					InputMap.action_add_event(action, event)
