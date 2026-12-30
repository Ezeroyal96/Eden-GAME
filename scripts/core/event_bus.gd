extends Node
## EventBus - Central signal hub providing decoupled pub/sub communication.
## Future gameplay modules (Match-3, Civilization, Prayer, Guardians) connect
## via this bus instead of referencing manager singletons directly.

# --- Core Foundation Signals ---
signal game_state_changed(new_state: int, old_state: int)
signal system_initialized(system_name: String)

# --- Save & Profile Signals ---
signal save_created(player_id: String)
signal save_loaded(success: bool)
signal save_written(success: bool)
signal save_deleted()

# --- Settings & Hardware Signals ---
signal setting_changed(key: String, value: Variant)
signal settings_saved()
signal language_changed(locale: String)
signal haptic_requested(strength: float)

# --- Navigation & Scene Signals ---
signal scene_transition_started(target_scene: String)
signal scene_transition_finished(target_scene: String)

# --- Logging & Debug Signals ---
signal log_emitted(level: int, category: String, message: String)
signal debug_overlay_toggled(is_active: bool)

# --- Prepared Interface Hooks for Future Systems ---
# Note: These signals declare modular interfaces without implementing fake gameplay logic.
signal match3_action_completed(action_type: String, metadata: Dictionary)
signal progression_updated(level_id: int, status: String)
signal civilization_event_triggered(event_type: String, data: Dictionary)
signal prayer_event_triggered(prayer_id: String, state: String)
signal guardian_state_changed(guardian_id: String, state: String)

func _ready() -> void:
	EdenLogger.info("EventBus", "EventBus initialized.")
