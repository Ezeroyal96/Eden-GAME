extends Control
## SettingsMenu - UI for managing user preferences and hardware settings.

@onready var master_slider: HSlider = $SafeContainer/Content/ScrollContainer/Content/MasterVol/HSlider
@onready var music_slider: HSlider = $SafeContainer/Content/ScrollContainer/Content/MusicVol/HSlider
@onready var sfx_slider: HSlider = $SafeContainer/Content/ScrollContainer/Content/SFXVol/HSlider
@onready var graphics_button: Button = $SafeContainer/Content/ScrollContainer/Content/Graphics/CycleButton
@onready var language_label: Label = $SafeContainer/Content/ScrollContainer/Content/Language/ValueLabel
@onready var haptics_check: CheckBox = $SafeContainer/Content/ScrollContainer/Content/Haptics/CheckBox
@onready var back_button: Button = $SafeContainer/Content/TopBar/BackButton
@onready var reset_button: Button = $SafeContainer/Content/ScrollContainer/Content/ResetButton

const GRAPHICS_OPTIONS: Array[String] = ["low", "medium", "high"]

func _ready() -> void:
	GameManager.change_state(GameManager.GameState.SETTINGS)
	_bind_ui_controls()
	_refresh_ui_from_settings()

func _bind_ui_controls() -> void:
	back_button.pressed.connect(_on_back_pressed)
	reset_button.pressed.connect(_on_reset_pressed)
	
	master_slider.value_changed.connect(func(v): SettingsManager.set_master_volume(v / 100.0))
	music_slider.value_changed.connect(func(v): SettingsManager.set_music_volume(v / 100.0))
	sfx_slider.value_changed.connect(func(v): SettingsManager.set_sfx_volume(v / 100.0))
	
	graphics_button.pressed.connect(_on_cycle_graphics)
	haptics_check.toggled.connect(func(toggled): SettingsManager.set_haptics(toggled))

func _refresh_ui_from_settings() -> void:
	var s = SettingsManager.settings
	master_slider.value = s.master_volume * 100.0
	music_slider.value = s.music_volume * 100.0
	sfx_slider.value = s.sfx_volume * 100.0
	graphics_button.text = s.graphics_quality.to_upper()
	language_label.text = "English (en)"
	haptics_check.button_pressed = s.haptics_enabled

func _on_cycle_graphics() -> void:
	var current: String = SettingsManager.settings.graphics_quality
	var idx: int = GRAPHICS_OPTIONS.find(current)
	var next_idx: int = (idx + 1) % GRAPHICS_OPTIONS.size()
	var new_quality: String = GRAPHICS_OPTIONS[next_idx]
	SettingsManager.set_graphics_quality(new_quality)
	graphics_button.text = new_quality.to_upper()

func _on_reset_pressed() -> void:
	SettingsManager.reset_to_defaults()
	_refresh_ui_from_settings()

func _on_back_pressed() -> void:
	EdenLogger.info("SettingsMenu", "Returning to Main Menu...")
	SceneManager.change_scene(GameConfig.MAIN_MENU_SCENE_PATH)
