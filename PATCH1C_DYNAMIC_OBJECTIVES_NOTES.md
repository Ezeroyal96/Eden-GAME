# EDEN Patch 1C — Dynamic Objectives & Difficulty

Base: Patch 1B FIXED4 / Godot 4.7.2

## What changed
- 500-level campaign remains intact.
- Levels now support multiple simultaneous resource objectives.
- Objective completion requires ALL objectives on the level to be met.
- Levels 1–10 use explicit hand-authored combinations to establish the difficulty curve.
- Levels 11–500 use deterministic, repeatable objective generation by difficulty band.
- Move limits progressively tighten from 30 moves to 20 moves near the final trials.
- Completion rewards can now grant multiple objective resources.
- Existing XP, unlock, completed-level and save behavior is preserved.
- Save progress now preserves XP when the current level is saved.
- Board, controls, pause menu, result overlay and current Patch 1B layering remain unchanged.

## First levels
1. 12 Wood — 30 moves
2. 18 Stone — 30 moves
3. 20 Food — 30 moves
4. 15 Wood + 15 Stone — 30 moves
5. 20 Food + 18 Gold — 30 moves
6. 20 Stone + 18 Iron + 10 Wood — 30 moves
7. 22 Gold + 18 Food — 30 moves
8. 18 Wood + 16 Iron + 12 Gold — 30 moves
9. 22 Food + 18 Stone + 10 Gem — 30 moves
10. 18 Wood + 18 Stone + 14 Food — 30 moves

## Difficulty bands
- 11–25: 2 objectives, 29 moves
- 26–50: 2 objectives, 28 moves
- 51–100: 3 objectives, 27 moves
- 101–150: 4 objectives, 26 moves
- 151–250: 4 objectives, 25 moves
- 251–350: 4 objectives, 24 moves
- 351–425: 5 objectives, 23 moves
- 426–490: 5 objectives, 22 moves
- 491–500: 5 objectives, 20 moves

Obstacles, special tiles, Guardian mechanics and civilization mechanics are intentionally NOT added in Patch 1C. This patch focuses only on making the existing Match-3 campaign objective system properly scalable.
