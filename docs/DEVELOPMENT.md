# EDEN — Development Guide (Patch 0: Project Foundation)

Welcome to the **EDEN** engineering team at **Eterno Tech**!

This guide explains how the project is structured, how to open and test the foundation in Godot 4.7.2.7.2, and how to write clean code following our architecture guidelines.

---

## 1. Project Overview & Rules

- **Game Title**: EDEN
- **Studio**: Eterno Tech
- **Version**: 0.0.1 (Patch 0: Project Foundation)
- **Target Engine**: Godot 4.7.2.7.2 (GDScript)
- **Primary Target**: Android (Mobile-First responsive architecture)
- **Golden Rule for Patch 0**: Only the technical foundation is implemented. Future systems (Match-3, Civilization, Guardians, Prayer, etc.) will plug into this foundation using the `EventBus` without modifying core managers.

---

## 2. Directory Structure

```text
res://
├── assets/                  # Raw assets (audio, fonts, materials, textures, ui)
├── scenes/
│   ├── core/               # Critical startup scenes (boot.tscn)
│   ├── ui/                 # Screen layouts (main_menu.tscn, settings_menu.tscn, debug_overlay.tscn)
│   ├── gameplay/           # Reserved for future gameplay boards
│   └── world/              # Reserved for future 3D/2D civilization world
├── scripts/
│   ├── core/               # Autoload singletons (GameManager, EventBus, SaveManager, SettingsManager, AudioManager, SceneManager)
│   ├── data/               # Pure data schemas (GameConfig, PlayerProfile, SaveData, SettingsData)
│   ├── systems/            # Platform abstractions (InputHelper)
│   ├── ui/                 # UI controllers (boot.gd, main_menu.gd, settings_menu.gd, debug_overlay.gd)
│   └── utilities/          # Cross-cutting tools (Logger)
├── data/
│   ├── config/             # Config resources
│   └── localization/       # Language definitions (en.json)
├── resources/              # Godot .tres custom resources
├── shaders/                # Visual shaders
├── tests/                  # Automated verification scripts
└── docs/                   # Engineering documentation
```

---

## 3. How to Open and Run the Project

### Opening in Godot 4.7.2.7.2
1. Download or open **Godot 4.7.2.2+** or **Godot 4.7.2.3+**.
2. Click **Import**.
3. Browse to the project folder containing `project.godot`.
4. Click **Import & Edit**.

### Running the Project
- Press **F5** (or click the **Play** button at the top-right of the Godot Editor).
- The engine launches the entry point: `res://scenes/core/boot.tscn`.
- The boot scene verifies each manager and transitions smoothly to `res://scenes/ui/main_menu.tscn`.

### Recommended VS Code Setup
If you code using VS Code:
1. Install the official **godot-tools** extension in VS Code.
2. Under VS Code Settings, set `godot_tools.editor_path` to your Godot 4.7.2 executable.
3. Open the project root in VS Code.

---

## 4. Core Autoload Managers (Global Singletons)

Godot automatically registers these singletons in `project.godot`:

| Singleton | File Path | Core Responsibility |
| :--- | :--- | :--- |
| **`GameManager`** | `scripts/core/game_manager.gd` | Master state machine (`BOOT`, `MAIN_MENU`, `IN_GAME`, `SETTINGS`), version metadata, app lifecycle. |
| **`EventBus`** | `scripts/core/event_bus.gd` | Decoupled signal router. Future systems connect here instead of calling other managers directly. |
| **`SaveManager`** | `scripts/core/save_manager.gd` | Safe local save/load operations, `.bak` backup protection, JSON parsing, versioning. |
| **`SettingsManager`** | `scripts/core/settings_manager.gd` | Audio volumes, graphics quality, language preference, and haptics persistence. |
| **`AudioManager`** | `scripts/core/audio_manager.gd` | Channels for Music, SFX, Ambient, and Voice with graceful fallback when audio streams are missing. |
| **`SceneManager`** | `scripts/core/scene_manager.gd` | Safe screen fade transitions between scenes (`change_scene(path)`). |

---

## 5. Basic Development Workflow

### Creating a New Script
- If it is pure data (like an item or level schema), put it in `scripts/data/`.
- If it controls a UI screen, put it in `scripts/ui/`.
- If it manages game logic, put it in `scripts/gameplay/`.
- Always use `class_name` if other scripts will instantiate it.

### Communicating Between Systems
**Never** connect unrelated systems directly. Use `EventBus`:

```gdscript
# In your system when something happens:
EventBus.progression_updated.emit(level_id, "completed")

# In any other system that cares:
func _ready() -> void:
    EventBus.progression_updated.connect(_on_progression_updated)
```

### Logging
Always use `Logger` instead of raw `print()` statements:

```gdscript
EdenLogger.info("Match3", "Board cleared.")
EdenLogger.warning("SaveManager", "Non-critical key missing, adopting default.")
EdenLogger.error("Network", "Could not reach server.")
```

### Safe Area & Mobile Layouts
All UI screens must use **MarginContainer** with anchors set to **Full Rect** (`PRESET_FULL_RECT`) so buttons and text never overlap Android camera cutouts or rounded screen corners.

---

## 6. Running Tests

To run the automated foundation verification in headless mode:
```bash
godot --headless -s tests/test_foundation.gd
```
All tests should report `[PASS]` and exit with code `0`.

## Patch 1 — Match-3 Core

Patch 1 adds the first playable EDEN puzzle screen. The core board is an 8x8 Match-3 system using six resource tile types: Wood, Stone, Food, Gold, Iron and Gem.

The board prevents automatic matches during initial generation, requires a valid move, rejects swaps that create no match, resolves matches and cascades, refills cleared spaces, tracks moves and score, and reshuffles when no valid move remains.

Primary files:
- `res://scripts/gameplay/puzzle/puzzle_board.gd` — board state, input, matching, cascades and reshuffling.
- `res://scripts/gameplay/puzzle/puzzle_manager.gd` — puzzle screen coordination and HUD.
- `res://scenes/gameplay/puzzle/puzzle_board.tscn` — board scene.
- `res://scenes/gameplay/puzzle/puzzle_game.tscn` — playable puzzle screen.

Patch 1 intentionally does not implement special tiles, Prayer, Harmony, Companions, Guardians, Civilization, story, monetization or online systems.
