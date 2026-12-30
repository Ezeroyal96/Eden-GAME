class_name SettingsData
extends RefCounted
## SettingsData - Data schema for player preferences and hardware settings.

var master_volume: float = GameConfig.DEFAULT_MASTER_VOLUME
var music_volume: float = GameConfig.DEFAULT_MUSIC_VOLUME
var sfx_volume: float = GameConfig.DEFAULT_SFX_VOLUME
var ambient_volume: float = GameConfig.DEFAULT_AMBIENT_VOLUME
var voice_volume: float = GameConfig.DEFAULT_VOICE_VOLUME

var graphics_quality: String = GameConfig.DEFAULT_GRAPHICS_QUALITY # "low", "medium", "high"
var language: String = GameConfig.DEFAULT_LOCALE
var haptics_enabled: bool = GameConfig.DEFAULT_HAPTICS_ENABLED

func to_dict() -> Dictionary:
	return {
		"master_volume": master_volume,
		"music_volume": music_volume,
		"sfx_volume": sfx_volume,
		"ambient_volume": ambient_volume,
		"voice_volume": voice_volume,
		"graphics_quality": graphics_quality,
		"language": language,
		"haptics_enabled": haptics_enabled
	}

func from_dict(data: Dictionary) -> void:
	if data.has("master_volume"):
		master_volume = clampf(float(data["master_volume"]), 0.0, 1.0)
	if data.has("music_volume"):
		music_volume = clampf(float(data["music_volume"]), 0.0, 1.0)
	if data.has("sfx_volume"):
		sfx_volume = clampf(float(data["sfx_volume"]), 0.0, 1.0)
	if data.has("ambient_volume"):
		ambient_volume = clampf(float(data["ambient_volume"]), 0.0, 1.0)
	if data.has("voice_volume"):
		voice_volume = clampf(float(data["voice_volume"]), 0.0, 1.0)
	if data.has("graphics_quality"):
		graphics_quality = str(data["graphics_quality"])
	if data.has("language"):
		language = str(data["language"])
	if data.has("haptics_enabled"):
		haptics_enabled = bool(data["haptics_enabled"])
