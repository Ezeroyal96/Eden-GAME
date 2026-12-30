# EDEN — Patch 1D: Gravity Integrity

## Scope
This patch formalizes the EDEN Match-3 gravity rule from the Game Brief/Bible:

- Gravity is column-by-column.
- Only columns containing cleared cells are affected.
- Surviving tiles in an affected column fall vertically within that same column.
- Their relative vertical order is preserved.
- Unaffected columns are never collapsed or refilled.
- New tiles are generated only for genuine empty cells at the top of affected columns.
- Cascades continue to use the same rule after every subsequent match.
- Reshuffling remains a last-resort operation only after the board is stable and has no valid move.

## Example invariant

Given:

A B C
D X E
F X G
H X I

When the two X cells in the middle column are cleared, only the middle column changes. Columns 1 and 3 remain untouched.

## Files changed
- `res://scripts/gameplay/puzzle/puzzle_board.gd`
- `res://PATCH1D_GRAVITY_INTEGRITY_NOTES.md`

## Intentionally not included
- No new special tiles.
- No new obstacles.
- No civilization systems.
- No story systems.
- No monetization changes.

This is a focused core-mechanics correction and hardening patch.
