# EDEN Patch 1B — Playable Level System

Target: Godot 4.7.2 / Mobile renderer / Android-first.

## Included
- Data-driven campaign progression for all 500 levels.
- Current level and highest unlocked level persistence.
- Completed level tracking.
- Per-level resource collection objectives.
- Move limits and win/lose states.
- Level-complete rewards: XP and resource rewards.
- Next-level unlocking.
- Retry flow.
- Pause/resume.
- Restart current level.
- Exit to main menu.
- In-game settings panel for master/music/SFX volume and haptics.
- Save integration for progression and rewards.

## Intentionally not included yet
- Civilization building/restoration.
- Guardians.
- Prayer/Harmony.
- Companions.
- Story/cinematics.
- Final art, wallpaper, tile art, animations and VFX.
- Monetization and ads.
- Online/cloud systems.


Patch 1B FIX3: UI overlay render/input ordering corrected. The gameplay Board uses z_index=1; the UI now uses z_index=10, with Pause/Settings/Result overlays above it so result and pause controls remain visible and interactive while the tree is paused.
