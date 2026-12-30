extends Control
## MainMenu - Responsive primary landing interface for EDEN (Patch 0).

@onready var continue_button: Button = $SafeContainer/Content/CenterContainer/MenuLayout/Buttons/ContinueButton
@onready var new_game_button: Button = $SafeContainer/Content/CenterContainer/MenuLayout/Buttons/NewGameButton
@onready var settings_button: Button = $SafeContainer/Content/CenterContainer/MenuLayout/Buttons/SettingsButton
@onready var exit_button: Button = $SafeContainer/Content/CenterContainer/MenuLayout/Buttons/ExitButton
@onready var save_info_label: Label = $SafeContainer/Content/CenterContainer/MenuLayout/SaveInfoLabel
@onready var version_label: Label = $SafeContainer/Content/BottomBar/VersionLabel

func _ready() -> void:
	GameManager.change_state(GameManager.GameState.MAIN_MENU)
	version_label.text = GameManager.get_version_string()
	
	continue_button.pressed.connect(_on_continue_pressed)
	new_game_button.pressed.connect(_on_new_game_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	exit_button.pressed.connect(_on_exit_pressed)
	
	_update_save_state_ui()
	
	# Listen for save events
	EventBus.save_created.connect(func(_id): _update_save_state_ui())
	EventBus.save_deleted.connect(func(): _update_save_state_ui())

func _update_save_state_ui() -> void:
	var save_present: bool = SaveManager.has_save()
	continue_button.disabled = not save_present
	
	if save_present:
		if SaveManager.current_save == null:
			SaveManager.load_game()
		
		if SaveManager.current_save != null:
			var profile = SaveManager.current_save.profile
			save_info_label.text = "Active Save: %s (%s)" % [profile.username, profile.player_id]
		else:
			save_info_label.text = "Save file found on device"
	else:
		save_info_label.text = "No existing save data. Tap New Game to start."

func _on_continue_pressed() -> void:
	EdenLogger.info("MainMenu", "Continue button pressed.")
	if SaveManager.has_save():
		var ok = SaveManager.load_game()
		if ok:
			save_info_label.text = "Loaded: %s. Starting EDEN..." % SaveManager.current_save.profile.username
			SceneManager.change_scene(GameConfig.PUZZLE_SCENE_PATH)
		else:
			save_info_label.text = "Error reading save file."

func _on_new_game_pressed() -> void:
	EdenLogger.info("MainMenu", "New Game button pressed. Initializing clean local profile...")
	var success = SaveManager.create_new_game("Seeker")
	if success:
		_update_save_state_ui()
		save_info_label.text = "New game profile created: %s" % SaveManager.current_save.profile.player_id
		SceneManager.change_scene(GameConfig.PUZZLE_SCENE_PATH)

func _on_settings_pressed() -> void:
	EdenLogger.info("MainMenu", "Navigating to Settings...")
	SceneManager.change_scene(GameConfig.SETTINGS_SCENE_PATH)

func _on_exit_pressed() -> void:
	EdenLogger.info("MainMenu", "Exit requested.")
	GameManager.quit_game()
