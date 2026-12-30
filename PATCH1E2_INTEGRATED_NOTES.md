# EDEN Patch 1E2 — Integrated Match-3 Feature Build

Built directly from the passed Patch 1D Gravity Integrity baseline.

## Preserved from Patch 1D
- 8x8 playable Match-3 board
- Reliable tap/swipe input
- No immediate starting matches
- Legal-move detection
- Swap reversal when no match is created
- Cascades
- Strict column-by-column gravity
- Affected-column-only refill
- Bounded reshuffle protection
- 500-level campaign framework
- Multiple simultaneous objectives
- Progressive difficulty and move limits
- Level completion/failure, rewards and unlocking
- Pause/restart/settings/exit flow
- Existing save/progression architecture

## Integrated through Patch 1E2
### Special tiles
- Lightning: created by a straight four; horizontal or vertical orientation determines its line.
- Bomb: created by L/T/intersection matches; clears an area around itself.
- Rainbow: created by a straight five; clears tiles matching the resource represented by the Rainbow.
- Wind of EDEN: created by a straight six; clears a broader three-row area.
- Harmony: created by a straight seven or more; clears the board and is reserved for future Harmony progression integration.
- Special-to-special swaps are supported.
- Harmony participating in a special swap triggers the exceptional board-wide clear.

### Feedback
- Match feedback
- Cascade feedback
- Special creation feedback
- Special activation feedback
- No-match feedback
- No-move/reshuffle feedback
- Lightweight board clear flash and status-label pulse

### Power-up inventory hooks
Persistent save-data slots and gameplay UI are present for:
- Builder's Hammer
- Ancient Bomb
- Lightning Strike
- Wind of EDEN
- Tree of Life Blessing
- Guardian's Favor

The six inventory effects are intentionally not guessed in this patch because the authoritative brief names these power-ups but does not specify their exact gameplay effects. Inventory starts empty; no test quantities are inserted.

## Stability corrections
- Board remains above the UI background with explicit z-ordering.
- Cascade resolution has a hard maximum step count.
- Reshuffle has a hard attempt limit and a non-recursive deterministic fallback.
- Start-board generation no longer recursively calls itself when a rare no-move board occurs.
- Unaffected columns are never collapsed or refilled.

## Scope boundary
This patch does not implement final EDEN art, wallpapers, production UI/UX, civilization, story, Guardians, online/social, monetization, or the later Harmony progression system.
