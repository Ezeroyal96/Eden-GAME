EDEN Patch 1 Fix 2

Fixed puzzle board visibility: the full-screen UI Background was rendered above the Board because it was a later sibling. Board now uses z_index=1 and sits above the background while remaining below non-overlapping HUD elements.
