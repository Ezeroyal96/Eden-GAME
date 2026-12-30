extends Node
## AudioManager - Audio management architecture for EDEN.
## Provides channels for Music, SFX, Ambient, and Voice.
## Gracefully handles missing audio files during development.

var music_player: AudioStreamPlayer
var ambient_player: AudioStreamPlayer
var voice_player: AudioStreamPlayer
var sfx_players: Array[AudioStreamPlayer] = []
const SFX_POOL_SIZE: int = 6
var _current_sfx_index: int = 0

var is_initialized: bool = false

func _ready() -> void:
	_setup_audio_players()
	is_initialized = true
	EdenLogger.info("AudioManager", "AudioManager channels configured.")
	EventBus.system_initialized.emit("AudioManager")

func _setup_audio_players() -> void:
	# Music channel
	music_player = AudioStreamPlayer.new()
	music_player.name = "MusicPlayer"
	music_player.bus = "Music" if AudioServer.get_bus_index("Music") != -1 else "Master"
	add_child(music_player)
	
	# Ambient channel
	ambient_player = AudioStreamPlayer.new()
	ambient_player.name = "AmbientPlayer"
	ambient_player.bus = "Ambient" if AudioServer.get_bus_index("Ambient") != -1 else "Master"
	add_child(ambient_player)
	
	# Voice channel
	voice_player = AudioStreamPlayer.new()
	voice_player.name = "VoicePlayer"
	voice_player.bus = "Voice" if AudioServer.get_bus_index("Voice") != -1 else "Master"
	add_child(voice_player)
	
	# SFX channel pool for concurrent sounds
	for i in range(SFX_POOL_SIZE):
		var p = AudioStreamPlayer.new()
		p.name = "SFXPlayer_%d" % i
		p.bus = "SFX" if AudioServer.get_bus_index("SFX") != -1 else "Master"
		add_child(p)
		sfx_players.append(p)

func play_music(stream: AudioStream, fade_in_sec: float = 0.5) -> void:
	if stream == null:
		EdenLogger.debug("AudioManager", "play_music called with null stream (placeholder behavior).")
		return
	
	if music_player.playing and music_player.stream == stream:
		return
	
	music_player.stream = stream
	music_player.volume_db = -80.0
	music_player.play()
	
	var tween = create_tween()
	tween.tween_property(music_player, "volume_db", 0.0, fade_in_sec)

func stop_music(fade_out_sec: float = 0.5) -> void:
	if not music_player.playing:
		return
	var tween = create_tween()
	tween.tween_property(music_player, "volume_db", -80.0, fade_out_sec)
	tween.tween_callback(music_player.stop)

func play_sfx(stream: AudioStream, pitch_scale: float = 1.0) -> void:
	if stream == null:
		EdenLogger.debug("AudioManager", "play_sfx called with null stream.")
		return
	
	var player = sfx_players[_current_sfx_index]
	_current_sfx_index = (_current_sfx_index + 1) % SFX_POOL_SIZE
	player.stream = stream
	player.pitch_scale = pitch_scale
	player.play()

func play_ambient(stream: AudioStream) -> void:
	if stream == null:
		return
	ambient_player.stream = stream
	ambient_player.play()

func stop_ambient() -> void:
	ambient_player.stop()

func play_voice(stream: AudioStream) -> void:
	if stream == null:
		return
	voice_player.stream = stream
	voice_player.play()
