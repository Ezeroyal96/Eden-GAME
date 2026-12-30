extends Node
## EDEN Logger - Centralized logging utility for EDEN.
## Registered as an autoload so all systems can safely call EdenEdenLogger.info(), etc.

enum LogLevel {
	DEBUG = 0,
	INFO = 1,
	WARNING = 2,
	ERROR = 3
}

const LEVEL_NAMES: Dictionary = {
	LogLevel.DEBUG: "DEBUG",
	LogLevel.INFO: "INFO",
	LogLevel.WARNING: "WARNING",
	LogLevel.ERROR: "ERROR"
}

var min_log_level: int = LogLevel.DEBUG
var log_history: Array[Dictionary] = []
const MAX_HISTORY: int = 100

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func log_message(level: int, category: String, message: String) -> void:
	if level < min_log_level:
		return

	var timestamp: String = Time.get_datetime_string_from_system()
	var level_name: String = LEVEL_NAMES.get(level, "INFO")
	var formatted_entry: Dictionary = {
		"timestamp": timestamp,
		"level": level,
		"level_name": level_name,
		"category": category,
		"message": message
	}

	log_history.append(formatted_entry)
	if log_history.size() > MAX_HISTORY:
		log_history.pop_front()

	var console_output: String = "[%s] [%s] [%s]: %s" % [timestamp, level_name, category, message]

	match level:
		LogLevel.DEBUG, LogLevel.INFO:
			print(console_output)
		LogLevel.WARNING:
			push_warning(console_output)
		LogLevel.ERROR:
			push_error(console_output)

func debug(category: String, message: String) -> void:
	log_message(LogLevel.DEBUG, category, message)

func info(category: String, message: String) -> void:
	log_message(LogLevel.INFO, category, message)

func warning(category: String, message: String) -> void:
	log_message(LogLevel.WARNING, category, message)

func error(category: String, message: String) -> void:
	log_message(LogLevel.ERROR, category, message)

func get_recent_logs(count: int = 20) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var start_idx: int = maxi(0, log_history.size() - count)
	for i in range(start_idx, log_history.size()):
		result.append(log_history[i])
	return result
