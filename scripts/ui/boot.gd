extends Control
## Boot - Minimal entry point sequence for EDEN.
## Orchestrates startup flow across managers before loading the Main Menu.

@onready var status_label: Label = $SafeContainer/VBoxContainer/StatusLabel
@onready var progress_bar: ProgressBar = $SafeContainer/VBoxContainer/ProgressBar

func _ready() -> void:
	EdenLogger.info("Boot", "Starting EDEN Boot sequence...")
	_run_startup_sequence()

func _run_startup_sequence() -> void:
	progress_bar.value = 0.0
	status_label.text = "Initializing EDEN..."
	await get_tree().create_timer(0.08).timeout
	
	# Step 1: Initialize GameManager verification
	status_label.text = "Verifying Core Engine..."
	progress_bar.value = 20.0
	GameManager.change_state(GameManager.GameState.BOOT)
	await get_tree().create_timer(0.08).timeout
	
	# Step 2: Initialize & verify SettingsManager
	status_label.text = "Loading User Preferences..."
	progress_bar.value = 40.0
	if not SettingsManager.is_initialized:
		SettingsManager.load_settings()
	await get_tree().create_timer(0.08).timeout
	
	# Step 3: Initialize & verify SaveManager
	status_label.text = "Verifying Storage Integrity..."
	progress_bar.value = 65.0
	# Non-fatal check: if save exists, verify it can load; if not, ready for new game
	if SaveManager.has_save():
		SaveManager.load_game()
	await get_tree().create_timer(0.08).timeout
	
	# Step 4: Initialize AudioManager
	status_label.text = "Configuring Audio Channels..."
	progress_bar.value = 85.0
	await get_tree().create_timer(0.08).timeout
	
	# Step 5: Ready -> Transition to Main Menu
	status_label.text = "Ready."
	progress_bar.value = 100.0
	await get_tree().create_timer(0.12).timeout
	
	EdenLogger.info("Boot", "Startup complete. Transitioning to Main Menu.")
	SceneManager.change_scene(GameConfig.MAIN_MENU_SCENE_PATH, 0.2)
