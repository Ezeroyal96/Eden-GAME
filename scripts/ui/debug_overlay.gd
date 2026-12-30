extends CanvasLayer
## DebugOverlay - Technical inspection layer for EDEN developers.
## Displays engine metrics, scene stack, save status, and subsystem health.

@onready var panel: PanelContainer = $Control/PanelContainer
@onready var fps_label: Label = $Control/PanelContainer/MarginContainer/VBoxContainer/FPSLabel
@onready var scene_label: Label = $Control/PanelContainer/MarginContainer/VBoxContainer/SceneLabel
@onready var state_label: Label = $Control/PanelContainer/MarginContainer/VBoxContainer/StateLabel
@onready var save_label: Label = $Control/PanelContainer/MarginContainer/VBoxContainer/SaveLabel
@onready var systems_label: Label = $Control/PanelContainer/MarginContainer/VBoxContainer/SystemsLabel
@onready var toggle_button: Button = $Control/ToggleDebugButton

var _is_expanded: bool = false
var _frame_count: int = 0

func _ready() -> void:
	layer = 100 # Above normal UI, below screen fade
	panel.visible = _is_expanded
	toggle_button.pressed.connect(_toggle_panel)
	_update_metrics()

func _input(event: InputEvent) -> void:
	# Backtick or debug action toggles overlay
	if event.is_action_pressed("ui_debug_toggle"):
		_toggle_panel()

func _toggle_panel() -> void:
	_is_expanded = not _is_expanded
	panel.visible = _is_expanded
	toggle_button.text = "DBG ▲" if _is_expanded else "DBG ▼"
	EventBus.debug_overlay_toggled.emit(_is_expanded)

func _process(_delta: float) -> void:
	_frame_count += 1
	if _frame_count % 15 == 0: # Update 4 times per second to minimize overhead
		_update_metrics()

func _update_metrics() -> void:
	if not _is_expanded:
		return
		
	var fps: int = int(Engine.get_frames_per_second())
	var draw_calls: int = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	fps_label.text = "FPS: %d | Draw Calls: %d" % [fps, draw_calls]
	
	scene_label.text = "Scene: %s" % SceneManager.current_scene_path
	state_label.text = "State: %s (v%s)" % [GameManager.get_state_name(), GameConfig.VERSION]
	
	if SaveManager.has_save():
		if SaveManager.current_save != null:
			var p = SaveManager.current_save.profile
			save_label.text = "Save: Active [%s - %s]" % [p.username, p.player_id]
		else:
			save_label.text = "Save: Exists on disk (Unloaded)"
	else:
		save_label.text = "Save: No save on disk"
	
	var gm_ok: bool = GameManager.is_system_ready
	var sm_ok: bool = SaveManager.is_initialized
	var set_ok: bool = SettingsManager.is_initialized
	var aud_ok: bool = AudioManager.is_initialized
	systems_label.text = "Systems: GM:%s | SM:%s | Set:%s | Aud:%s" % [
		"OK" if gm_ok else "ERR",
		"OK" if sm_ok else "ERR",
		"OK" if set_ok else "ERR",
		"OK" if aud_ok else "ERR"
	]
