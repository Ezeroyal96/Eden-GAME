class_name InputHelper
extends RefCounted
## InputHelper - Cross-platform input abstraction prioritizing Android touch
## while providing seamless mouse/keyboard fallback for desktop development.

signal primary_pressed(position: Vector2)
signal primary_released(position: Vector2)
signal back_button_triggered()

static func is_touch_device() -> bool:
	return DisplayServer.is_touchscreen_available() or OS.get_name() in ["Android", "iOS"]

static func handle_unhandled_input(event: InputEvent) -> Dictionary:
	var result: Dictionary = {
		"handled": false,
		"action": "none",
		"position": Vector2.ZERO
	}
	
	# Mobile Back Button / Android Escape
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE):
		result["handled"] = true
		result["action"] = "back"
		return result
	
	# Single-touch / Primary Click
	if event is InputEventScreenTouch:
		result["handled"] = true
		result["position"] = event.position
		result["action"] = "touch_down" if event.pressed else "touch_up"
		return result
	
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		result["handled"] = true
		result["position"] = event.position
		result["action"] = "mouse_down" if event.pressed else "mouse_up"
		return result
		
	return result
