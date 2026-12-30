class_name PlayerProfile
extends RefCounted
## PlayerProfile - Basic player identity data structure for EDEN.
## Designed for offline-first play without mandatory accounts or logins.

var player_id: String = ""
var username: String = "Seeker"
var is_first_time_player: bool = true
var created_at: int = 0
var last_played_at: int = 0

func _init() -> void:
	created_at = int(Time.get_unix_time_from_system())
	last_played_at = created_at
	if player_id.is_empty():
		player_id = _generate_offline_id()

func _generate_offline_id() -> String:
	var rng = RandomNumberGenerator.new()
	rng.randomize()
	return "eden_usr_%x_%x" % [int(Time.get_unix_time_from_system()), rng.randi() & 0xFFFF]

func to_dict() -> Dictionary:
	return {
		"player_id": player_id,
		"username": username,
		"is_first_time_player": is_first_time_player,
		"created_at": created_at,
		"last_played_at": last_played_at
	}

func from_dict(data: Dictionary) -> void:
	if data.has("player_id"):
		player_id = str(data["player_id"])
	if data.has("username"):
		username = str(data["username"])
	if data.has("is_first_time_player"):
		is_first_time_player = bool(data["is_first_time_player"])
	if data.has("created_at"):
		created_at = int(data["created_at"])
	if data.has("last_played_at"):
		last_played_at = int(data["last_played_at"])
