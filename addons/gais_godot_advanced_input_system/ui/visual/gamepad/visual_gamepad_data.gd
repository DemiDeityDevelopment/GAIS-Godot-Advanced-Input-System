@tool
class_name GaisVisualGamepadData
extends RefCounted

## Data and input reading for GaisVisualGamepad, kept out of the drawing script:
## part coordinates per layout and the touchpad fingers (Godot 4.8 API).


# ==============================================================================
# --- LAYOUT (coordinates without scaling) ---
# ==============================================================================

## Optional parts: "touchpad", "lightbar", "misc1" (Share / Mute / Quick Access), "trackpad_l/r", "paddles"
static func layout(style: int) -> Dictionary:
	var l: Dictionary = {
		"lt": Rect2(78, 6, 84, 44), "rt": Rect2(358, 6, 84, 44),
		"lb": Rect2(62, 50, 128, 24), "rb": Rect2(330, 50, 128, 24),
		"grip_l": [Vector2(152, 170), Vector2(118, 290)], "grip_r": [Vector2(368, 170), Vector2(402, 290)],
		"grip_radius": 52.0,
		"body": Rect2(80, 64, 360, 190), "body_radius": 80.0,
		"stick_radius": 36.0, "cap_radius": 25.0,
		"face_spacing": 32.0, "face_radius": 17.0,
		"dpad_arm": 24.0, "dpad_width": 22.0,
	}
	match style:
		GaisVisualGamepad.LayoutStyle.PLAYSTATION:
			l["grip_l"] = [Vector2(150, 176), Vector2(110, 298)]
			l["grip_r"] = [Vector2(370, 176), Vector2(410, 298)]
			l["grip_radius"] = 50.0
			l["body_radius"] = 70.0
			l["dpad"] = Vector2(158, 140)
			l["face"] = Vector2(362, 140)
			l["stick_l"] = Vector2(208, 216)
			l["stick_r"] = Vector2(312, 216)
			l["touchpad"] = Rect2(198, 70, 124, 70)
			l["lightbar"] = [Vector2(194, 76), Vector2(194, 134), Vector2(326, 76), Vector2(326, 134)]
			l["back"] = Rect2(176, 80, 12, 26)
			l["start"] = Rect2(332, 80, 12, 26)
			l["guide"] = Vector2(260, 160)
			l["guide_radius"] = 12.0
			l["misc1"] = Rect2(249, 178, 22, 8)
		GaisVisualGamepad.LayoutStyle.STEAM_CONTROLLER_2:
			l["lt"] = Rect2(64, 6, 84, 44)
			l["rt"] = Rect2(372, 6, 84, 44)
			l["lb"] = Rect2(48, 50, 130, 24)
			l["rb"] = Rect2(342, 50, 130, 24)
			l["grip_l"] = [Vector2(130, 190), Vector2(112, 292)]
			l["grip_r"] = [Vector2(390, 190), Vector2(408, 292)]
			l["grip_radius"] = 56.0
			l["body"] = Rect2(52, 64, 416, 200)
			l["body_radius"] = 76.0
			l["stick_radius"] = 32.0
			l["cap_radius"] = 22.0
			l["dpad"] = Vector2(118, 126)
			l["face"] = Vector2(402, 126)
			l["face_spacing"] = 29.0
			l["face_radius"] = 15.0
			l["stick_l"] = Vector2(204, 124)
			l["stick_r"] = Vector2(316, 124)
			l["trackpad_l"] = Rect2(158, 172, 92, 80)
			l["trackpad_r"] = Rect2(270, 172, 92, 80)
			l["back"] = Rect2(236, 152, 12, 12)
			l["start"] = Rect2(272, 152, 12, 12)
			l["guide"] = Vector2(260, 98)
			l["guide_radius"] = 14.0
			l["misc1"] = Rect2(254, 176, 12, 12)
			# PADDLE1/3 right hand (top/bottom), PADDLE2/4 left hand
			l["paddles"] = {
				JOY_BUTTON_PADDLE2: Rect2(82, 228, 34, 14), JOY_BUTTON_PADDLE4: Rect2(86, 258, 34, 14),
				JOY_BUTTON_PADDLE1: Rect2(404, 228, 34, 14), JOY_BUTTON_PADDLE3: Rect2(400, 258, 34, 14),
			}
		_:
			l["stick_l"] = Vector2(158, 140)
			l["face"] = Vector2(362, 140)
			l["dpad"] = Vector2(208, 214)
			l["stick_r"] = Vector2(312, 214)
			l["back"] = Rect2(214, 128, 24, 16)
			l["start"] = Rect2(282, 128, 24, 16)
			l["guide"] = Vector2(260, 98)
			l["guide_radius"] = 16.0
			l["misc1"] = Rect2(250, 132, 20, 12)
	return l


# ==============================================================================
# --- TOUCHPADS (Godot 4.8) ---
# ==============================================================================

## All fingers: [{"pad": touchpad index, "pos": Vector2 0..1 (top left = 0,0), "pressure": 0..1}]
static func touch_points(device: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if device < 0:
		return result
	for pad: int in Input.get_joy_num_touchpads(device):
		for finger: int in Input.get_joy_touchpad_fingers(device, pad):
			var pos: Vector2 = Input.get_joy_touchpad_finger_position(device, finger, pad)
			if pos.x < 0.0:
				continue  # finger lifted between the two calls
			result.append({"pad": pad, "pos": pos, "pressure": maxf(Input.get_joy_touchpad_finger_pressure(device, finger, pad), 0.0)})
	return result


# ==============================================================================
# --- MOTION SENSORS (Godot 4.8) ---
# ==============================================================================

## Tilt to the side (roll) in radians from the accelerometer's gravity: 0 = held level,
## positive = right side down. 0 without motion sensors (or while they are off).
static func roll_from_gravity(gravity: Vector3) -> float:
	if gravity.length() < 1.0:
		return 0.0
	# Held in front of you gravity points to -Y; tilting moves it into X (+X = left)
	return atan2(-gravity.x, -gravity.y)
