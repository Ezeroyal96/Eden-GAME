extends Node
## SceneManager - Safe scene transitions and loading manager for EDEN.
## Handles screen fades, transition state lock, and graceful error recovery.

var is_transitioning: bool = false
var current_scene_path: String = ""
var _transition_overlay: CanvasLayer
var _fade_rect: ColorRect

func _ready() -> void:
	_create_transition_overlay()
	var current = get_tree().current_scene
	if current != null:
		current_scene_path = current.scene_file_path
	EdenLogger.info("SceneManager", "SceneManager initialized. Current scene: %s" % current_scene_path)
	EventBus.system_initialized.emit("SceneManager")

func _create_transition_overlay() -> void:
	_transition_overlay = CanvasLayer.new()
	_transition_overlay.name = "TransitionOverlay"
	_transition_overlay.layer = 120 # Above all standard UI
	
	_fade_rect = ColorRect.new()
	_fade_rect.name = "FadeRect"
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0.04, 0.05, 0.06, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	_transition_overlay.add_child(_fade_rect)
	add_child(_transition_overlay)

func change_scene(target_path: String, duration: float = 0.25) -> void:
	if is_transitioning:
		EdenLogger.warning("SceneManager", "Transition ignored: already transitioning.")
		return
	
	if not ResourceLoader.exists(target_path):
		EdenLogger.error("SceneManager", "Cannot transition: scene file does not exist: %s" % target_path)
		return
	
	is_transitioning = true
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	EventBus.scene_transition_started.emit(target_path)
	
	var tween = create_tween()
	tween.tween_property(_fade_rect, "color:a", 1.0, duration)
	tween.tween_callback(func(): _load_and_switch_scene(target_path, duration))

func _load_and_switch_scene(target_path: String, duration: float) -> void:
	var error = get_tree().change_scene_to_file(target_path)
	if error != OK:
		EdenLogger.error("SceneManager", "Failed to change scene to %s (Error code: %d)" % [target_path, error])
		_finish_transition(false, target_path, duration)
		return
	
	current_scene_path = target_path
	
	# Wait one frame for the new scene tree to stabilize
	await get_tree().process_frame
	
	var tween = create_tween()
	tween.tween_property(_fade_rect, "color:a", 0.0, duration)
	tween.tween_callback(func(): _finish_transition(true, target_path, duration))

func _finish_transition(success: bool, target_path: String, _duration: float) -> void:
	is_transitioning = false
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if success:
		EventBus.scene_transition_finished.emit(target_path)
		EdenLogger.info("SceneManager", "Scene transition completed: %s" % target_path)
