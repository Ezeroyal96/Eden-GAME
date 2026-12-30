extends Node
## SettingsManager - Central manager for hardware and gameplay configuration.
## Manages audio volumes, display profiles, localization preference, and local persistence.

var settings: SettingsData = SettingsData.new()
var is_initialized: bool = false

func _ready() -> void:
	load_settings()
	apply_all_settings()
	is_initialized = true
	EdenLogger.info("SettingsManager", "SettingsManager initialized and applied.")
	EventBus.system_initialized.emit("SettingsManager")

func load_settings() -> void:
	if not FileAccess.file_exists(GameConfig.SETTINGS_FILE_PATH):
		EdenLogger.info("SettingsManager", "No saved settings found. Creating defaults.")
		settings = SettingsData.new()
		save_settings()
		return
	
	var file: FileAccess = FileAccess.open(GameConfig.SETTINGS_FILE_PATH, FileAccess.READ)
	if not file:
		EdenLogger.error("SettingsManager", "Failed to open settings file for reading.")
		settings = SettingsData.new()
		return
	
	var content: String = file.get_as_text()
	file.close()
	
	var json = JSON.new()
	var parse_result = json.parse(content)
	if parse_result != OK or not (json.data is Dictionary):
		EdenLogger.warning("SettingsManager", "Settings JSON corrupt or invalid. Reverting to defaults.")
		settings = SettingsData.new()
		save_settings()
		return
	
	settings.from_dict(json.data)
	EdenLogger.info("SettingsManager", "Settings loaded successfully.")

func save_settings() -> bool:
	var file: FileAccess = FileAccess.open(GameConfig.SETTINGS_FILE_PATH, FileAccess.WRITE)
	if not file:
		EdenLogger.error("SettingsManager", "Failed to open settings file for writing: %s" % GameConfig.SETTINGS_FILE_PATH)
		return false
	
	var json_string: String = JSON.stringify(settings.to_dict(), "\t")
	file.store_string(json_string)
	file.close()
	
	EventBus.settings_saved.emit()
	EdenLogger.info("SettingsManager", "Settings saved to disk.")
	return true

func apply_all_settings() -> void:
	set_master_volume(settings.master_volume, false)
	set_music_volume(settings.music_volume, false)
	set_sfx_volume(settings.sfx_volume, false)
	set_ambient_volume(settings.ambient_volume, false)
	set_voice_volume(settings.voice_volume, false)
	set_graphics_quality(settings.graphics_quality, false)
	set_language(settings.language, false)

func set_master_volume(val: float, auto_save: bool = true) -> void:
	settings.master_volume = clampf(val, 0.0, 1.0)
	_apply_audio_bus("Master", settings.master_volume)
	EventBus.setting_changed.emit("master_volume", settings.master_volume)
	if auto_save:
		save_settings()

func set_music_volume(val: float, auto_save: bool = true) -> void:
	settings.music_volume = clampf(val, 0.0, 1.0)
	_apply_audio_bus("Music", settings.music_volume)
	EventBus.setting_changed.emit("music_volume", settings.music_volume)
	if auto_save:
		save_settings()

func set_sfx_volume(val: float, auto_save: bool = true) -> void:
	settings.sfx_volume = clampf(val, 0.0, 1.0)
	_apply_audio_bus("SFX", settings.sfx_volume)
	EventBus.setting_changed.emit("sfx_volume", settings.sfx_volume)
	if auto_save:
		save_settings()

func set_ambient_volume(val: float, auto_save: bool = true) -> void:
	settings.ambient_volume = clampf(val, 0.0, 1.0)
	_apply_audio_bus("Ambient", settings.ambient_volume)
	EventBus.setting_changed.emit("ambient_volume", settings.ambient_volume)
	if auto_save:
		save_settings()

func set_voice_volume(val: float, auto_save: bool = true) -> void:
	settings.voice_volume = clampf(val, 0.0, 1.0)
	_apply_audio_bus("Voice", settings.voice_volume)
	EventBus.setting_changed.emit("voice_volume", settings.voice_volume)
	if auto_save:
		save_settings()

func set_graphics_quality(quality: String, auto_save: bool = true) -> void:
	settings.graphics_quality = quality
	match quality.to_lower():
		"low":
			Engine.max_fps = 30
		"medium":
			Engine.max_fps = 60
		"high":
			Engine.max_fps = 60
	EventBus.setting_changed.emit("graphics_quality", quality)
	if auto_save:
		save_settings()

func set_language(locale: String, auto_save: bool = true) -> void:
	settings.language = locale
	TranslationServer.set_locale(locale)
	EventBus.language_changed.emit(locale)
	EventBus.setting_changed.emit("language", locale)
	if auto_save:
		save_settings()

func set_haptics(enabled: bool, auto_save: bool = true) -> void:
	settings.haptics_enabled = enabled
	EventBus.setting_changed.emit("haptics_enabled", enabled)
	if auto_save:
		save_settings()

func reset_to_defaults() -> void:
	settings = SettingsData.new()
	apply_all_settings()
	save_settings()
	EdenLogger.info("SettingsManager", "Settings reset to default.")

func _apply_audio_bus(bus_name: String, linear_vol: float) -> void:
	var bus_index: int = AudioServer.get_bus_index(bus_name)
	if bus_index != -1:
		var db: float = linear_to_db(maxf(linear_vol, 0.0001))
		AudioServer.set_bus_volume_db(bus_index, db)
		AudioServer.set_bus_mute(bus_index, linear_vol <= 0.001)
