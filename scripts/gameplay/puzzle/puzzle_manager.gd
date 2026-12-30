extends Node
## PuzzleManager - EDEN campaign level controller and gameplay HUD.
## Patch 1C adds multiple simultaneous resource objectives and progressive difficulty.

@onready var board: Control = $Board
@onready var level_manager: LevelManager = $LevelManager
@onready var level_label: Label = $UI/SafeArea/Content/LevelLabel
@onready var moves_label: Label = $UI/SafeArea/Content/TopBar/MovesLabel
@onready var score_label: Label = $UI/SafeArea/Content/TopBar/ScoreLabel
@onready var objective_label: Label = $UI/SafeArea/Content/ObjectiveLabel
@onready var status_label: Label = $UI/SafeArea/Content/StatusLabel
@onready var back_button: Button = $UI/SafeArea/Content/BackButton
@onready var pause_button: Button = $UI/SafeArea/Content/PauseButton
@onready var pause_overlay: Control = $UI/SafeArea/Content/PauseOverlay
@onready var resume_button: Button = $UI/SafeArea/Content/PauseOverlay/Panel/VBox/ResumeButton
@onready var restart_button: Button = $UI/SafeArea/Content/PauseOverlay/Panel/VBox/RestartButton
@onready var pause_settings_button: Button = $UI/SafeArea/Content/PauseOverlay/Panel/VBox/SettingsButton
@onready var pause_exit_button: Button = $UI/SafeArea/Content/PauseOverlay/Panel/VBox/ExitButton
@onready var pause_settings_panel: Control = $UI/SafeArea/Content/PauseSettingsPanel
@onready var master_slider: HSlider = $UI/SafeArea/Content/PauseSettingsPanel/Panel/VBox/MasterSlider
@onready var music_slider: HSlider = $UI/SafeArea/Content/PauseSettingsPanel/Panel/VBox/MusicSlider
@onready var sfx_slider: HSlider = $UI/SafeArea/Content/PauseSettingsPanel/Panel/VBox/SFXSlider
@onready var haptics_check: CheckBox = $UI/SafeArea/Content/PauseSettingsPanel/Panel/VBox/Haptics
@onready var close_settings_button: Button = $UI/SafeArea/Content/PauseSettingsPanel/Panel/VBox/CloseButton
@onready var result_overlay: Control = $UI/SafeArea/Content/ResultOverlay
@onready var result_title: Label = $UI/SafeArea/Content/ResultOverlay/Panel/VBox/Title
@onready var result_detail: Label = $UI/SafeArea/Content/ResultOverlay/Panel/VBox/Detail
@onready var result_primary_button: Button = $UI/SafeArea/Content/ResultOverlay/Panel/VBox/PrimaryButton
@onready var result_secondary_button: Button = $UI/SafeArea/Content/ResultOverlay/Panel/VBox/SecondaryButton
@onready var powerup_buttons: Array[Button] = [
	$UI/SafeArea/Content/PowerupBar/BuilderHammer,
	$UI/SafeArea/Content/PowerupBar/AncientBomb,
	$UI/SafeArea/Content/PowerupBar/LightningStrike,
	$UI/SafeArea/Content/PowerupBar/WindOfEden,
	$UI/SafeArea/Content/PowerupBar/TreeBlessing,
	$UI/SafeArea/Content/PowerupBar/GuardiansFavor
]

const POWERUP_KEYS: Array[String] = [
	"builder_hammer", "ancient_bomb", "lightning_strike",
	"wind_of_eden", "tree_of_life_blessing", "guardians_favor"
]
const POWERUP_LABELS: Array[String] = [
	"Hammer", "Ancient Bomb", "Lightning", "Wind", "Tree Blessing", "Favor"
]

var _last_move_count: int = 0
var _last_score: int = 0
var _resource_counts: Dictionary = {}
var _objective_progress: Dictionary = {}
var _level_active: bool = false
var _result_is_victory: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	board.move_completed.connect(_on_move_completed)
	board.matches_resolved.connect(_on_matches_resolved)
	board.special_created.connect(_on_special_created)
	board.special_activated.connect(_on_special_activated)
	board.feedback_requested.connect(_on_feedback_requested)
	board.board_reshuffled.connect(_on_board_reshuffled)
	level_manager.level_started.connect(_on_level_started)
	level_manager.level_completed.connect(_on_level_completed)
	level_manager.level_failed.connect(_on_level_failed)
	back_button.pressed.connect(_on_back_pressed)
	pause_button.pressed.connect(_toggle_pause)
	resume_button.pressed.connect(_resume_game)
	restart_button.pressed.connect(_restart_level)
	pause_settings_button.pressed.connect(_open_pause_settings)
	pause_exit_button.pressed.connect(_exit_to_menu)
	close_settings_button.pressed.connect(_close_pause_settings)
	master_slider.value_changed.connect(func(value: float): SettingsManager.set_master_volume(value / 100.0))
	music_slider.value_changed.connect(func(value: float): SettingsManager.set_music_volume(value / 100.0))
	sfx_slider.value_changed.connect(func(value: float): SettingsManager.set_sfx_volume(value / 100.0))
	haptics_check.toggled.connect(func(enabled: bool): SettingsManager.set_haptics(enabled))
	result_primary_button.pressed.connect(_on_result_primary_pressed)
	result_secondary_button.pressed.connect(_on_result_secondary_pressed)
	for index in powerup_buttons.size():
		powerup_buttons[index].pressed.connect(_on_powerup_pressed.bind(index))
	pause_overlay.visible = false
	pause_settings_panel.visible = false
	result_overlay.visible = false
	_refresh_pause_settings()
	_on_level_started(level_manager.current_level_id, level_manager.current_config)
	EdenLogger.info("PuzzleManager", "Patch 1E2 integrated puzzle controller ready.")

func _on_level_started(level_id: int, config: Dictionary) -> void:
	_level_active = true
	_result_is_victory = false
	_last_move_count = 0
	_last_score = 0
	_resource_counts.clear()
	_objective_progress.clear()
	var objectives: Array = config.get("objectives", [])
	for objective_variant: Variant in objectives:
		if objective_variant is Dictionary:
			var objective: Dictionary = objective_variant
			var resource_name: String = str(objective.get("resource", "Wood"))
			_resource_counts[resource_name] = 0
			_objective_progress[resource_name] = 0
	level_label.text = "LEVEL %d" % level_id
	status_label.text = "Make matches to restore EDEN."
	result_overlay.visible = false
	pause_overlay.visible = false
	get_tree().paused = false
	board.reset_board()
	_refresh_hud()
	_refresh_powerups()

func _on_move_completed(move_count: int, score: int) -> void:
	_last_move_count = move_count
	_last_score = score
	_refresh_hud()
	_refresh_powerups()
	if not _level_active:
		return
	if _all_objectives_complete():
		_complete_level()
	elif _last_move_count >= _get_move_limit():
		_fail_level()

func _on_matches_resolved(tile_counts: Dictionary, cleared_count: int, cascade_index: int) -> void:
	for key: Variant in tile_counts.keys():
		var resource_name: String = str(key)
		_resource_counts[resource_name] = int(_resource_counts.get(resource_name, 0)) + int(tile_counts[key])
	_update_objective_progress()
	if cascade_index > 1:
		status_label.text = "Cascade x%d! +%d tiles" % [cascade_index, cleared_count]
	else:
		status_label.text = "Matched %d tiles" % cleared_count
	_refresh_hud()
	_refresh_powerups()
	if _level_active and _all_objectives_complete():
		_complete_level()

func _refresh_powerups() -> void:
	var inventory: Dictionary = {}
	if SaveManager.current_save != null:
		inventory = SaveManager.current_save.powerups
	for index in powerup_buttons.size():
		var key := POWERUP_KEYS[index]
		var count := maxi(0, int(inventory.get(key, 0)))
		powerup_buttons[index].text = "%s (%d)" % [POWERUP_LABELS[index], count]
		powerup_buttons[index].disabled = count <= 0 or not _level_active or board.is_busy() or get_tree().paused

func _on_powerup_pressed(index: int) -> void:
	if index < 0 or index >= POWERUP_KEYS.size() or SaveManager.current_save == null:
		return
	var key := POWERUP_KEYS[index]
	var inventory: Dictionary = SaveManager.current_save.powerups
	var count := int(inventory.get(key, 0))
	if count <= 0:
		status_label.text = "%s is not available." % POWERUP_LABELS[index]
		return
	# The master brief establishes these as separate player-controlled
	# power-ups, while exact effects are intentionally deferred until their
	# dedicated power-up design patch. This patch only wires persistence/UI.
	status_label.text = "%s is ready for its dedicated effect." % POWERUP_LABELS[index]
	_on_feedback_requested(status_label.text, 0.5)

func _on_feedback_requested(message: String, intensity: float) -> void:
	status_label.text = message
	status_label.modulate = Color.WHITE
	var tween := create_tween()
	var scale_amount := 1.0 + minf(0.08, intensity * 0.05)
	status_label.scale = Vector2.ONE
	tween.tween_property(status_label, "scale", Vector2(scale_amount, scale_amount), 0.07)
	tween.tween_property(status_label, "scale", Vector2.ONE, 0.14)

func _on_special_created(special_name: String, _cell: Vector2i) -> void:
	status_label.text = "%s created!" % special_name

func _on_special_activated(special_name: String, _cell: Vector2i, cleared_count: int) -> void:
	status_label.text = "%s activated! Cleared %d." % [special_name, cleared_count]

func _on_level_completed(level_id: int, rewards: Dictionary) -> void:
	if status_label != null:
		status_label.text = "Level %d complete. Rewards saved." % level_id

func _on_level_failed(level_id: int) -> void:
	if status_label != null:
		status_label.text = "Level %d failed. Retry available." % level_id

func _on_board_reshuffled() -> void:
	if _level_active:
		status_label.text = "No more moves — board reshuffled."

func _get_objectives() -> Array:
	return level_manager.current_config.get("objectives", [])

func _get_move_limit() -> int:
	return int(level_manager.current_config.get("move_limit", 30))

func _update_objective_progress() -> void:
	for objective_variant: Variant in _get_objectives():
		if objective_variant is Dictionary:
			var objective: Dictionary = objective_variant
			var resource_name: String = str(objective.get("resource", "Wood"))
			_objective_progress[resource_name] = int(_resource_counts.get(resource_name, 0))

func _all_objectives_complete() -> bool:
	var objectives: Array = _get_objectives()
	if objectives.is_empty():
		return false
	for objective_variant: Variant in objectives:
		if objective_variant is Dictionary:
			var objective: Dictionary = objective_variant
			var resource_name: String = str(objective.get("resource", "Wood"))
			var target: int = int(objective.get("target", 1))
			if int(_objective_progress.get(resource_name, 0)) < target:
				return false
	return true

func _format_objective_progress() -> String:
	var lines: Array[String] = []
	for objective_variant: Variant in _get_objectives():
		if objective_variant is Dictionary:
			var objective: Dictionary = objective_variant
			var resource_name: String = str(objective.get("resource", "Wood"))
			var target: int = int(objective.get("target", 1))
			var progress: int = mini(int(_objective_progress.get(resource_name, 0)), target)
			lines.append("%s: %d / %d" % [resource_name, progress, target])
	return "OBJECTIVES\n" + "\n".join(lines)

func _refresh_hud() -> void:
	if level_manager.current_config.is_empty():
		return
	moves_label.text = "Moves: %d / %d" % [_last_move_count, _get_move_limit()]
	score_label.text = "Score: %d" % _last_score
	objective_label.text = _format_objective_progress()

func _build_reward_detail(rewards: Dictionary) -> String:
	var lines: Array[String] = []
	lines.append("Level %d restored another piece of EDEN." % level_manager.current_level_id)
	lines.append("+%d XP" % int(rewards.get("xp", 0)))
	var reward_resources: Dictionary = rewards.get("resources", {})
	for resource_name: Variant in reward_resources.keys():
		lines.append("+%d %s" % [int(reward_resources[resource_name]), str(resource_name)])
	return "\n".join(lines)

func _complete_level() -> void:
	if not _level_active:
		return
	_level_active = false
	_result_is_victory = true
	var rewards: Dictionary = level_manager.complete_current_level()
	get_tree().paused = true
	GameManager.change_state(GameManager.GameState.PAUSED)
	result_overlay.visible = true
	result_title.text = "LEVEL COMPLETE"
	result_detail.text = _build_reward_detail(rewards)
	result_primary_button.text = "Next Level"
	result_secondary_button.text = "Back to Menu"

func _fail_level() -> void:
	if not _level_active:
		return
	_level_active = false
	_result_is_victory = false
	level_manager.fail_current_level()
	get_tree().paused = true
	GameManager.change_state(GameManager.GameState.PAUSED)
	result_overlay.visible = true
	result_title.text = "TRY AGAIN"
	result_detail.text = "You reached the move limit.\nYour progress is safe."
	result_primary_button.text = "Retry Level"
	result_secondary_button.text = "Back to Menu"

func _toggle_pause() -> void:
	if not _level_active and not result_overlay.visible:
		return
	if result_overlay.visible:
		return
	var paused: bool = not get_tree().paused
	get_tree().paused = paused
	pause_overlay.visible = paused
	GameManager.change_state(GameManager.GameState.PAUSED if paused else GameManager.GameState.IN_GAME)

func _resume_game() -> void:
	get_tree().paused = false
	pause_overlay.visible = false
	GameManager.change_state(GameManager.GameState.IN_GAME)

func _restart_level() -> void:
	get_tree().paused = false
	pause_overlay.visible = false
	_level_active = true
	level_manager.restart_current_level()

func _open_pause_settings() -> void:
	pause_overlay.visible = false
	pause_settings_panel.visible = true
	_refresh_pause_settings()

func _close_pause_settings() -> void:
	pause_settings_panel.visible = false
	pause_overlay.visible = true

func _refresh_pause_settings() -> void:
	if SettingsManager.settings == null:
		return
	master_slider.value = SettingsManager.settings.master_volume * 100.0
	music_slider.value = SettingsManager.settings.music_volume * 100.0
	sfx_slider.value = SettingsManager.settings.sfx_volume * 100.0
	haptics_check.button_pressed = SettingsManager.settings.haptics_enabled

func _on_result_primary_pressed() -> void:
	get_tree().paused = false
	result_overlay.visible = false
	if _result_is_victory:
		if level_manager.current_level_id < LevelManager.MAX_LEVEL:
			level_manager.start_level(level_manager.current_level_id + 1)
		else:
			status_label.text = "You have completed all 500 levels."
			_level_active = false
	else:
		level_manager.restart_current_level()

func _on_result_secondary_pressed() -> void:
	_exit_to_menu()

func _exit_to_menu() -> void:
	get_tree().paused = false
	pause_overlay.visible = false
	pause_settings_panel.visible = false
	result_overlay.visible = false
	_level_active = false
	SceneManager.change_scene(GameConfig.MAIN_MENU_SCENE_PATH)

func _on_back_pressed() -> void:
	if get_tree().paused:
		return
	_exit_to_menu()
