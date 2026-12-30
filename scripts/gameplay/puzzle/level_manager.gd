class_name LevelManager
extends Node
## LevelManager - Data-driven 500-level campaign progression for EDEN.
## Patch 1C adds multiple resource objectives and progressive difficulty.

signal level_started(level_id: int, config: Dictionary)
signal level_completed(level_id: int, rewards: Dictionary)
signal level_failed(level_id: int)
signal level_unlocked(level_id: int)

const MAX_LEVEL: int = 500
const RESOURCE_NAMES: Array[String] = ["Wood", "Stone", "Food", "Gold", "Iron", "Gem"]

var current_level_id: int = 1
var highest_unlocked_level: int = 1
var completed_levels: Array[int] = []
var current_config: Dictionary = {}

func _ready() -> void:
	_load_progress_from_save()
	start_level(current_level_id)

func start_level(level_id: int) -> void:
	current_level_id = clampi(level_id, 1, MAX_LEVEL)
	current_config = build_level_config(current_level_id)
	_save_progress()
	level_started.emit(current_level_id, current_config)
	EdenLogger.info("LevelManager", "Level %d started. Objectives: %s" % [current_level_id, current_config["objective_text"]])

func build_level_config(level_id: int) -> Dictionary:
	var id: int = clampi(level_id, 1, MAX_LEVEL)
	var objectives: Array[Dictionary] = _build_objectives(id)
	var moves: int = _get_move_limit(id)
	var reward_resources: Dictionary = {}
	var reward_amount: int = 4 + mini(10, int((id - 1) / 25))
	for objective: Dictionary in objectives:
		var resource_name: String = str(objective.get("resource", "Wood"))
		reward_resources[resource_name] = reward_amount

	var objective_text: String = _format_objectives(objectives)
	var primary_resource: String = str(objectives[0].get("resource", "Wood"))

	return {
		"level_id": id,
		"objective_type": "collect_resources",
		"objectives": objectives,
		"objective_text": objective_text,
		"move_limit": moves,
		"base_xp": 50 + (id - 1) * 2,
		"reward_resource": primary_resource,
		"reward_amount": reward_amount,
		"reward_resources": reward_resources,
	}

func _build_objectives(id: int) -> Array[Dictionary]:
	# The first levels are intentionally hand-authored so the difficulty curve is easy to feel.
	var curated: Dictionary = {
		1: [{"resource": "Wood", "target": 12}],
		2: [{"resource": "Stone", "target": 18}],
		3: [{"resource": "Food", "target": 20}],
		4: [{"resource": "Wood", "target": 15}, {"resource": "Stone", "target": 15}],
		5: [{"resource": "Food", "target": 20}, {"resource": "Gold", "target": 18}],
		6: [{"resource": "Stone", "target": 20}, {"resource": "Iron", "target": 18}, {"resource": "Wood", "target": 10}],
		7: [{"resource": "Gold", "target": 22}, {"resource": "Food", "target": 18}],
		8: [{"resource": "Wood", "target": 18}, {"resource": "Iron", "target": 16}, {"resource": "Gold", "target": 12}],
		9: [{"resource": "Food", "target": 22}, {"resource": "Stone", "target": 18}, {"resource": "Gem", "target": 10}],
		10: [{"resource": "Wood", "target": 18}, {"resource": "Stone", "target": 18}, {"resource": "Food", "target": 14}],
	}
	if curated.has(id):
		var result: Array[Dictionary] = []
		for item: Dictionary in curated[id]:
			result.append(item.duplicate())
		return result

	var objective_count: int
	if id <= 25:
		objective_count = 2
	elif id <= 100:
		objective_count = 3
	elif id <= 350:
		objective_count = 4
	else:
		objective_count = 5

	var band: int = int((id - 1) / 25)
	var base_target: int
	if objective_count == 2:
		base_target = 12 + mini(8, band)
	elif objective_count == 3:
		base_target = 10 + mini(6, band)
	elif objective_count == 4:
		base_target = 9 + mini(4, band)
	else:
		base_target = 8 + mini(3, band)

	var objectives: Array[Dictionary] = []
	var start_index: int = (id * 2 + band) % RESOURCE_NAMES.size()
	for objective_index in objective_count:
		var resource_index: int = (start_index + objective_index * 2 + (id % 3)) % RESOURCE_NAMES.size()
		var target: int = base_target
		if objective_count == 2 and objective_index == 1:
			target = maxi(10, base_target - 2 + (id % 3))
		elif objective_count >= 3:
			target = maxi(8, base_target - (objective_index % 3))
		objectives.append({
			"resource": RESOURCE_NAMES[resource_index],
			"target": target,
		})
	return objectives

func _get_move_limit(id: int) -> int:
	if id <= 10:
		return 30
	if id <= 25:
		return 29
	if id <= 50:
		return 28
	if id <= 100:
		return 27
	if id <= 150:
		return 26
	if id <= 250:
		return 25
	if id <= 350:
		return 24
	if id <= 425:
		return 23
	if id <= 490:
		return 22
	return 20

func _format_objectives(objectives: Array[Dictionary]) -> String:
	var lines: Array[String] = []
	for objective: Dictionary in objectives:
		lines.append("Collect %d %s" % [int(objective.get("target", 1)), str(objective.get("resource", "Wood"))])
	return " + ".join(lines)

func is_level_unlocked(level_id: int) -> bool:
	return level_id >= 1 and level_id <= highest_unlocked_level

func complete_current_level() -> Dictionary:
	var completed_level_id: int = current_level_id
	var rewards: Dictionary = {
		"xp": int(current_config.get("base_xp", 50)),
		"resource": str(current_config.get("reward_resource", "Wood")),
		"resource_amount": int(current_config.get("reward_amount", 5)),
		"resources": current_config.get("reward_resources", {}).duplicate(),
	}
	if not completed_levels.has(completed_level_id):
		completed_levels.append(completed_level_id)
		completed_levels.sort()

	var next_level: int = completed_level_id + 1
	if next_level <= MAX_LEVEL and next_level > highest_unlocked_level:
		highest_unlocked_level = next_level
		level_unlocked.emit(next_level)

	if SaveManager.current_save != null:
		var xp: int = int(SaveManager.current_save.level_progression.get("xp", 0))
		SaveManager.current_save.level_progression["xp"] = xp + int(rewards["xp"])
		var reward_resources: Dictionary = rewards.get("resources", {})
		for resource_name: Variant in reward_resources.keys():
			var name: String = str(resource_name)
			SaveManager.current_save.resources[name] = int(SaveManager.current_save.resources.get(name, 0)) + int(reward_resources[resource_name])
		SaveManager.current_save.level_progression["current_level"] = next_level if next_level <= MAX_LEVEL else completed_level_id
		SaveManager.current_save.level_progression["highest_unlocked"] = highest_unlocked_level
		SaveManager.current_save.level_progression["completed_levels"] = completed_levels.duplicate()
		SaveManager.save_game()

	level_completed.emit(completed_level_id, rewards)
	EventBus.progression_updated.emit(completed_level_id, "completed")
	EdenLogger.info("LevelManager", "Level %d completed." % completed_level_id)
	return rewards

func fail_current_level() -> void:
	_save_progress()
	level_failed.emit(current_level_id)
	EventBus.progression_updated.emit(current_level_id, "failed")
	EdenLogger.info("LevelManager", "Level %d failed. Retry available." % current_level_id)

func restart_current_level() -> void:
	start_level(current_level_id)

func _load_progress_from_save() -> void:
	if SaveManager.current_save == null and SaveManager.has_save():
		SaveManager.load_game()
	if SaveManager.current_save == null:
		return

	var data: Dictionary = SaveManager.current_save.level_progression
	if data.is_empty():
		current_level_id = 1
		highest_unlocked_level = 1
		completed_levels.clear()
		return

	current_level_id = clampi(int(data.get("current_level", 1)), 1, MAX_LEVEL)
	highest_unlocked_level = clampi(int(data.get("highest_unlocked", 1)), 1, MAX_LEVEL)
	completed_levels.clear()
	var raw_completed: Variant = data.get("completed_levels", [])
	if raw_completed is Array:
		for item: Variant in raw_completed:
			var level_id: int = int(item)
			if level_id >= 1 and level_id <= MAX_LEVEL and not completed_levels.has(level_id):
				completed_levels.append(level_id)
	completed_levels.sort()

func _save_progress() -> void:
	if SaveManager.current_save == null:
		return
	var existing_xp: int = int(SaveManager.current_save.level_progression.get("xp", 0))
	SaveManager.current_save.level_progression = {
		"current_level": current_level_id,
		"highest_unlocked": highest_unlocked_level,
		"completed_levels": completed_levels.duplicate(),
		"xp": existing_xp,
	}
	SaveManager.save_game()
