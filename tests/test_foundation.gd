class_name TestFoundation
extends SceneTree
## TestFoundation - Headless automated test verification for EDEN Patch 0.
## Run with: godot --headless -s tests/test_foundation.gd

func _init() -> void:
	print("==================================================")
	print("EDEN PATCH 0: TECHNICAL FOUNDATION TEST SUITE")
	print("==================================================")
	
	var passed_count: int = 0
	var total_count: int = 0
	
	# Test 1: Configuration Metadata
	total_count += 1
	if GameConfig.GAME_NAME == "EDEN" and GameConfig.DEVELOPER == "Eterno Tech" and GameConfig.VERSION == "0.0.1":
		print("[PASS] Test 1: GameConfig metadata matches specifications.")
		passed_count += 1
	else:
		push_error("[FAIL] Test 1: GameConfig metadata mismatch.")
	
	# Test 2: Save Data Serialization Roundtrip
	total_count += 1
	var original_save = SaveData.new()
	original_save.initialize_new_game("Tester")
	var serialized = original_save.to_dict()
	var restored_save = SaveData.new()
	var roundtrip_ok = restored_save.from_dict(serialized)
	if roundtrip_ok and restored_save.profile.username == "Tester" and not restored_save.profile.player_id.is_empty():
		print("[PASS] Test 2: SaveData serialization roundtrip succeeded.")
		passed_count += 1
	else:
		push_error("[FAIL] Test 2: SaveData roundtrip failed.")
	
	# Test 3: Settings Persistence Schema
	total_count += 1
	var settings = SettingsData.new()
	settings.master_volume = 0.55
	settings.graphics_quality = "high"
	var settings_dict = settings.to_dict()
	var restored_settings = SettingsData.new()
	restored_settings.from_dict(settings_dict)
	if is_equal_approx(restored_settings.master_volume, 0.55) and restored_settings.graphics_quality == "high":
		print("[PASS] Test 3: SettingsData serialization validated.")
		passed_count += 1
	else:
		push_error("[FAIL] Test 3: SettingsData failed.")
	
	# Test 4: Resource Scene Path Verification
	total_count += 1
	var boot_exists = ResourceLoader.exists(GameConfig.BOOT_SCENE_PATH)
	var menu_exists = ResourceLoader.exists(GameConfig.MAIN_MENU_SCENE_PATH)
	var settings_exists = ResourceLoader.exists(GameConfig.SETTINGS_SCENE_PATH)
	if boot_exists and menu_exists and settings_exists:
		print("[PASS] Test 4: Core scene files verified in filesystem.")
		passed_count += 1
	else:
		push_error("[FAIL] Test 4: Missing scene files: Boot:%s, Menu:%s, Settings:%s" % [boot_exists, menu_exists, settings_exists])
	
	print("--------------------------------------------------")
	print("RESULTS: %d / %d Tests Passed" % [passed_count, total_count])
	print("==================================================")
	quit(0 if passed_count == total_count else 1)
