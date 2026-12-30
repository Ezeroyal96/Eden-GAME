extends Node
## GameManager - Central state machine and game lifecycle coordinator for EDEN.

enum GameState {
	BOOT,
	MAIN_MENU,
	IN_GAME,
	SETTINGS,
	PAUSED
}

const STATE_NAMES: Dictionary = {
	GameState.BOOT: "BOOT",
	GameState.MAIN_MENU: "MAIN_MENU",
	GameState.IN_GAME: "IN_GAME",
	GameState.SETTINGS: "SETTINGS",
	GameState.PAUSED: "PAUSED"
}

var current_state: GameState = GameState.BOOT
var is_system_ready: bool = false
var is_debug_mode: bool = OS.is_debug_build()

func _ready() -> void:
	EdenLogger.info("GameManager", "EDEN engine initializing... Version: %s by %s" % [GameConfig.VERSION, GameConfig.DEVELOPER])
	# Process mode always running across pauses
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_system_lifecycle()

func _setup_system_lifecycle() -> void:
	# Autoloads initialize automatically in Godot order,
	# but GameManager verifies and coordinates system readiness.
	is_system_ready = true
	EventBus.system_initialized.emit("GameManager")
	EdenLogger.info("GameManager", "Core subsystems initialized successfully.")

func change_state(new_state: GameState) -> void:
	if current_state == new_state:
		return
	
	var old_state: GameState = current_state
	current_state = new_state
	EdenLogger.info("GameManager", "State transition: %s -> %s" % [STATE_NAMES[old_state], STATE_NAMES[new_state]])
	EventBus.game_state_changed.emit(new_state, old_state)

func get_version_string() -> String:
	return "%s v%s (%s)" % [GameConfig.GAME_NAME, GameConfig.VERSION, GameConfig.DEVELOPER]

func get_state_name() -> String:
	return STATE_NAMES.get(current_state, "UNKNOWN")

func quit_game() -> void:
	EdenLogger.info("GameManager", "Quit requested. Cleaning up...")
	get_tree().quit()
