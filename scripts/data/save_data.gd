class_name SaveData
extends RefCounted
## SaveData - Primary versioned save file structure for EDEN.
## Establishes technical schema and slots for future gameplay modules.

const CURRENT_SAVE_VERSION: int = 1

var save_version: int = CURRENT_SAVE_VERSION
var timestamp: int = 0
var profile: PlayerProfile = PlayerProfile.new()

# Future module technical slots (unpopulated until respective patches)
var level_progression: Dictionary = {}
var civilization: Dictionary = {}
var guardians: Array[Dictionary] = []
var companions: Array[Dictionary] = []
var resources: Dictionary = {}
var journal: Dictionary = {}
var achievements: Array[String] = []
var powerups: Dictionary = {}

func _init() -> void:
	timestamp = int(Time.get_unix_time_from_system())

func initialize_new_game(new_username: String = "Seeker") -> void:
	save_version = CURRENT_SAVE_VERSION
	timestamp = int(Time.get_unix_time_from_system())
	profile = PlayerProfile.new()
	profile.username = new_username
	profile.is_first_time_player = true
	
	# Foundation slots are cleanly reset without mock/fake progression values
	level_progression = {"current_level": 1, "highest_unlocked": 1, "completed_levels": [], "xp": 0}
	civilization.clear()
	guardians.clear()
	companions.clear()
	resources.clear()
	journal.clear()
	achievements.clear()
	powerups.clear()

func to_dict() -> Dictionary:
	return {
		"save_version": save_version,
		"timestamp": timestamp,
		"profile": profile.to_dict(),
		"level_progression": level_progression,
		"civilization": civilization,
		"guardians": guardians,
		"companions": companions,
		"resources": resources,
		"journal": journal,
		"achievements": achievements,
		"powerups": powerups
	}

func from_dict(data: Dictionary) -> bool:
	if not data.has("save_version"):
		return false
	
	save_version = int(data["save_version"])
	timestamp = int(data.get("timestamp", Time.get_unix_time_from_system()))
	
	if data.has("profile") and data["profile"] is Dictionary:
		profile = PlayerProfile.new()
		profile.from_dict(data["profile"])
	
	# Preserve future fields if present in future save migrations
	if data.has("level_progression") and data["level_progression"] is Dictionary:
		level_progression = data["level_progression"].duplicate(true)
	if data.has("civilization") and data["civilization"] is Dictionary:
		civilization = data["civilization"].duplicate(true)
	if data.has("guardians") and data["guardians"] is Array:
		guardians = _dictionary_array_from_variant(data["guardians"])
	if data.has("companions") and data["companions"] is Array:
		companions = _dictionary_array_from_variant(data["companions"])
	if data.has("resources") and data["resources"] is Dictionary:
		resources = data["resources"].duplicate(true)
	if data.has("journal") and data["journal"] is Dictionary:
		journal = data["journal"].duplicate(true)
	if data.has("achievements") and data["achievements"] is Array:
		achievements = _string_array_from_variant(data["achievements"])
	if data.has("powerups") and data["powerups"] is Dictionary:
		powerups = data["powerups"].duplicate(true)
	
	return true


func _dictionary_array_from_variant(value: Variant) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item: Variant in value:
		if item is Dictionary:
			result.append(item.duplicate(true))
	return result

func _string_array_from_variant(value: Variant) -> Array[String]:
	var result: Array[String] = []
	for item: Variant in value:
		if item is String:
			result.append(item)
	return result
