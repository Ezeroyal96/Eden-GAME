extends Node
## SaveManager - Robust local persistence system with corruption protection.
## Manages save, load, and versioned migrations for EDEN.

var current_save: SaveData = null
var is_initialized: bool = false

func _ready() -> void:
	is_initialized = true
	EdenLogger.info("SaveManager", "SaveManager ready. Existing save present: %s" % str(has_save()))
	EventBus.system_initialized.emit("SaveManager")

func has_save() -> bool:
	return FileAccess.file_exists(GameConfig.SAVE_FILE_PATH) or FileAccess.file_exists(GameConfig.SAVE_BACKUP_PATH)

func create_new_game(username: String = "Seeker") -> bool:
	current_save = SaveData.new()
	current_save.initialize_new_game(username)
	var success: bool = save_game()
	if success:
		EventBus.save_created.emit(current_save.profile.player_id)
		EdenLogger.info("SaveManager", "New game save initialized for user: %s (ID: %s)" % [username, current_save.profile.player_id])
	else:
		EdenLogger.error("SaveManager", "Failed to write initial save file.")
	return success

func save_game() -> bool:
	if current_save == null:
		EdenLogger.warning("SaveManager", "Cannot save: No active save data loaded.")
		return false
	
	current_save.timestamp = int(Time.get_unix_time_from_system())
	var save_dict: Dictionary = current_save.to_dict()
	var json_payload: String = JSON.stringify(save_dict, "\t")
	
	# Step 1: Write to main save file
	var file: FileAccess = FileAccess.open(GameConfig.SAVE_FILE_PATH, FileAccess.WRITE)
	if not file:
		EdenLogger.error("SaveManager", "Failed to open save file for writing: %s" % GameConfig.SAVE_FILE_PATH)
		EventBus.save_written.emit(false)
		return false
	
	file.store_string(json_payload)
	file.close()
	
	# Step 2: Write backup copy for corruption protection
	var backup_file: FileAccess = FileAccess.open(GameConfig.SAVE_BACKUP_PATH, FileAccess.WRITE)
	if backup_file:
		backup_file.store_string(json_payload)
		backup_file.close()
	
	EventBus.save_written.emit(true)
	EdenLogger.info("SaveManager", "Game successfully saved. Version: %d" % current_save.save_version)
	return true

func load_game() -> bool:
	# Attempt primary save file first
	var loaded_data: Variant = _read_and_parse_file(GameConfig.SAVE_FILE_PATH)
	
	# Fallback to backup if primary failed or was corrupted
	if loaded_data == null or not (loaded_data is Dictionary):
		EdenLogger.warning("SaveManager", "Primary save invalid. Attempting to recover from backup...")
		loaded_data = _read_and_parse_file(GameConfig.SAVE_BACKUP_PATH)
	
	if loaded_data == null or not (loaded_data is Dictionary):
		EdenLogger.error("SaveManager", "Failed to load any valid save data.")
		EventBus.save_loaded.emit(false)
		return false
	
	var data_dict: Dictionary = loaded_data
	current_save = SaveData.new()
	var success: bool = current_save.from_dict(data_dict)
	
	if success:
		EdenLogger.info("SaveManager", "Save loaded successfully. Player: %s (%s)" % [current_save.profile.username, current_save.profile.player_id])
		EventBus.save_loaded.emit(true)
		return true
	else:
		EdenLogger.error("SaveManager", "Save data dictionary failed schema validation.")
		EventBus.save_loaded.emit(false)
		return false

func delete_save() -> bool:
	var success: bool = true
	if FileAccess.file_exists(GameConfig.SAVE_FILE_PATH):
		var err = DirAccess.remove_absolute(ProjectSettings.globalize_path(GameConfig.SAVE_FILE_PATH))
		if err != OK:
			success = false
	if FileAccess.file_exists(GameConfig.SAVE_BACKUP_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameConfig.SAVE_BACKUP_PATH))
	
	current_save = null
	EventBus.save_deleted.emit()
	EdenLogger.info("SaveManager", "Save data deleted.")
	return success

func get_player_profile() -> PlayerProfile:
	if current_save != null:
		return current_save.profile
	return null

func _read_and_parse_file(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if not file:
		return null
	var content: String = file.get_as_text()
	file.close()
	
	var json = JSON.new()
	var err = json.parse(content)
	if err != OK:
		EdenLogger.error("SaveManager", "JSON Parse error in %s: %s (line %d)" % [path, json.get_error_message(), json.get_error_line()])
		return null
	
	return json.data
