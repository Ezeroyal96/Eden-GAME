class_name GameConfig
extends Resource
## GameConfig - Central configuration constants for EDEN.
## Used by all systems to avoid hardcoded metadata values.

# Production Metadata
const GAME_NAME: String = "EDEN"
const DEVELOPER: String = "Eterno Tech"
const VERSION: String = "0.1.0"
const BUILD_NUMBER: int = 1
const TARGET_PLATFORM: String = "Android"
const ENGINE_VERSION: String = "Godot 4.7.2"

# Filesystem Paths
const SAVE_FILE_PATH: String = "user://eden_save.json"
const SAVE_BACKUP_PATH: String = "user://eden_save.bak"
const SETTINGS_FILE_PATH: String = "user://eden_settings.json"
const LOG_FILE_PATH: String = "user://eden_dev.log"

# Core Scenes
const BOOT_SCENE_PATH: String = "res://scenes/core/boot.tscn"
const MAIN_MENU_SCENE_PATH: String = "res://scenes/ui/main_menu.tscn"
const SETTINGS_SCENE_PATH: String = "res://scenes/ui/settings_menu.tscn"
const PUZZLE_SCENE_PATH: String = "res://scenes/gameplay/puzzle/puzzle_game.tscn"

# System Defaults
const DEFAULT_LOCALE: String = "en"
const DEFAULT_MASTER_VOLUME: float = 0.85
const DEFAULT_MUSIC_VOLUME: float = 0.75
const DEFAULT_SFX_VOLUME: float = 0.85
const DEFAULT_AMBIENT_VOLUME: float = 0.60
const DEFAULT_VOICE_VOLUME: float = 0.85
const DEFAULT_HAPTICS_ENABLED: bool = true
const DEFAULT_GRAPHICS_QUALITY: String = "medium"

# Performance
const TARGET_FPS_MOBILE: int = 60
const TARGET_ASPECT_RATIO: Vector2 = Vector2(9, 16)
