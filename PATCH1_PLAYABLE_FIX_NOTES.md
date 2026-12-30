EDEN PATCH 1 - PLAYABLE INPUT FIX

Fixed board input by moving mouse/touch handling from _unhandled_input() to Control._gui_input().
The puzzle board is a Control and now receives its own pointer events reliably. Pointer positions are local to the board, so cell selection and swapping use the correct coordinates even when the board is positioned inside the PuzzleGame scene.

No gameplay architecture was changed.
