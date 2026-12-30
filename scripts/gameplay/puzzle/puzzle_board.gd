extends Control
## PuzzleBoard - EDEN Match-3 core.
## Patch 1E2 integrated: special tiles, feedback, bounded stability and
## strict column-local gravity. Built directly from the passed Patch 1D baseline.

signal board_busy_changed(is_busy: bool)
signal move_completed(move_count: int, score: int)
signal matches_resolved(tile_counts: Dictionary, cleared_count: int, cascade_index: int)
signal special_created(special_name: String, cell: Vector2i)
signal special_activated(special_name: String, cell: Vector2i, cleared_count: int)
signal feedback_requested(message: String, intensity: float)
signal board_reshuffled

const BOARD_WIDTH: int = 8
const BOARD_HEIGHT: int = 8
const TILE_TYPES: int = 6
const CELL_SIZE: float = 78.0
const BOARD_PADDING: float = 6.0
const INPUT_THRESHOLD: float = 24.0
const SPECIAL_OFFSET: int = 100
const SPECIAL_LIGHTNING_ROW: int = 0
const SPECIAL_LIGHTNING_COLUMN: int = 1
const SPECIAL_BOMB: int = 2
const SPECIAL_RAINBOW: int = 3
const SPECIAL_WIND: int = 4
const SPECIAL_HARMONY: int = 5
const MAX_CASCADE_STEPS: int = 24
const MAX_RESHUFFLE_ATTEMPTS: int = 100

const TILE_NAMES: Array[String] = ["Wood", "Stone", "Food", "Gold", "Iron", "Gem"]
const TILE_LETTERS: Array[String] = ["W", "S", "F", "G", "I", "◆"]
const TILE_COLORS: Array[Color] = [
	Color("#4F8A55"), Color("#8A929A"), Color("#D6A84F"),
	Color("#D4B44C"), Color("#66747F"), Color("#7B6FC7")
]
const SPECIAL_NAMES: Array[String] = ["Lightning", "Lightning", "Bomb", "Rainbow", "Wind of EDEN", "Harmony"]

var _rng := RandomNumberGenerator.new()
var _cells: Array[int] = []
var _selected: Vector2i = Vector2i(-1, -1)
var _busy: bool = false
var _move_count: int = 0
var _score: int = 0
var _pointer_start: Vector2 = Vector2.ZERO
var _pointer_active: bool = false
var _flash_cells: Array[Vector2i] = []
var _flash_until: int = 0

func _ready() -> void:
	custom_minimum_size = Vector2(BOARD_WIDTH * CELL_SIZE + BOARD_PADDING * 2.0, BOARD_HEIGHT * CELL_SIZE + BOARD_PADDING * 2.0)
	_rng.randomize()
	_build_valid_start_board()
	queue_redraw()

func _process(_delta: float) -> void:
	if _flash_until > Time.get_ticks_msec():
		queue_redraw()

func reset_board() -> void:
	_busy = false
	_selected = Vector2i(-1, -1)
	_move_count = 0
	_score = 0
	_pointer_active = false
	_flash_cells.clear()
	_flash_until = 0
	_build_valid_start_board()
	queue_redraw()

func get_move_count() -> int:
	return _move_count

func get_score() -> int:
	return _score

func get_tile_counts() -> Dictionary:
	var counts: Dictionary = {}
	for tile_type in TILE_TYPES:
		counts[TILE_NAMES[tile_type]] = 0
	for value in _cells:
		var base_type := _base_tile_type(value)
		if base_type >= 0 and base_type < TILE_TYPES:
			counts[TILE_NAMES[base_type]] += 1
	return counts

func is_busy() -> bool:
	return _busy

func _build_valid_start_board() -> void:
	# Construct without immediate matches. If the rare generated board has no
	# legal move, use bounded shuffles and finally a deterministic fallback.
	_cells.clear()
	_cells.resize(BOARD_WIDTH * BOARD_HEIGHT)
	for y in BOARD_HEIGHT:
		for x in BOARD_WIDTH:
			var choices: Array[int] = []
			for tile_type in TILE_TYPES:
				if x >= 2 and _match_type(_cell(x - 1, y)) == tile_type and _match_type(_cell(x - 2, y)) == tile_type:
					continue
				if y >= 2 and _match_type(_cell(x, y - 1)) == tile_type and _match_type(_cell(x, y - 2)) == tile_type:
					continue
				choices.append(tile_type)
			if choices.is_empty():
				choices.append(_rng.randi_range(0, TILE_TYPES - 1))
			_set_cell(x, y, choices[_rng.randi_range(0, choices.size() - 1)])

	if _find_matches().is_empty() and _has_valid_move():
		return
	_reshuffle_until_valid(false)

func _ensure_playable_fallback() -> void:
	# Deterministic bounded fallback. It does not call _build_valid_start_board,
	# preventing recursive startup/reset freezes.
	var pattern: Array[int] = [0, 1, 2, 3, 4, 5, 1, 2, 3, 4, 5, 0, 2, 3, 4, 5, 0, 1]
	for y in BOARD_HEIGHT:
		for x in BOARD_WIDTH:
			_set_cell(x, y, pattern[(x + y * 3) % pattern.size()])
	if not _find_matches().is_empty() or not _has_valid_move():
		# A deterministic Latin-style pattern guarantees no horizontal/vertical
		# triples for this 6-type, 8x8 board and normally provides legal moves.
		for y in BOARD_HEIGHT:
			for x in BOARD_WIDTH:
				_set_cell(x, y, (x + (y * 2)) % TILE_TYPES)

func _index(x: int, y: int) -> int:
	return y * BOARD_WIDTH + x

func _in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < BOARD_WIDTH and cell.y >= 0 and cell.y < BOARD_HEIGHT

func _cell(x: int, y: int) -> int:
	if x < 0 or x >= BOARD_WIDTH or y < 0 or y >= BOARD_HEIGHT:
		return -1
	return _cells[_index(x, y)]

func _set_cell(x: int, y: int, value: int) -> void:
	_cells[_index(x, y)] = value

func _cell_from_position(position: Vector2) -> Vector2i:
	var local := position - Vector2(BOARD_PADDING, BOARD_PADDING)
	return Vector2i(floor(local.x / CELL_SIZE), floor(local.y / CELL_SIZE))

func _gui_input(event: InputEvent) -> void:
	if _busy:
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_pointer_start = touch.position
			_pointer_active = true
		else:
			if _pointer_active:
				_handle_pointer_release(touch.position)
			_pointer_active = false
		accept_event()
	elif event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.button_index == MOUSE_BUTTON_LEFT and mouse.pressed:
			_pointer_start = mouse.position
			_pointer_active = true
			accept_event()
		elif mouse.button_index == MOUSE_BUTTON_LEFT and not mouse.pressed:
			if _pointer_active:
				_handle_pointer_release(mouse.position)
			_pointer_active = false
			accept_event()

func _handle_pointer_release(end_position: Vector2) -> void:
	var start_cell := _cell_from_position(_pointer_start)
	var end_cell := _cell_from_position(end_position)
	if not _in_bounds(start_cell):
		return
	if start_cell != end_cell and _pointer_start.distance_to(end_position) >= INPUT_THRESHOLD:
		var delta := end_cell - start_cell
		var direction := Vector2i.ZERO
		if abs(delta.x) >= abs(delta.y):
			direction = Vector2i(signi(delta.x), 0)
		else:
			direction = Vector2i(0, signi(delta.y))
		_attempt_swap(start_cell, start_cell + direction)
	else:
		_handle_tap(start_cell)

func _handle_tap(cell: Vector2i) -> void:
	if not _in_bounds(cell):
		return
	if _selected == Vector2i(-1, -1):
		_selected = cell
		queue_redraw()
		return
	if cell == _selected:
		_selected = Vector2i(-1, -1)
		queue_redraw()
		return
	if _is_adjacent(_selected, cell):
		_attempt_swap(_selected, cell)
	else:
		_selected = cell
		queue_redraw()

func _is_adjacent(a: Vector2i, b: Vector2i) -> bool:
	return abs(a.x - b.x) + abs(a.y - b.y) == 1

func _attempt_swap(a: Vector2i, b: Vector2i) -> void:
	if not _in_bounds(a) or not _in_bounds(b) or not _is_adjacent(a, b) or _busy:
		return
	_busy = true
	_selected = Vector2i(-1, -1)
	board_busy_changed.emit(true)

	# A special-to-special swap is a valid action even without an ordinary match.
	if _is_special(_cell(a.x, a.y)) and _is_special(_cell(b.x, b.y)):
		_swap_cells(a, b)
		_move_count += 1
		await _resolve_special_swap(a, b)
		_finish_move()
		return

	_swap_cells(a, b)
	if _find_matches().is_empty():
		_swap_cells(a, b)
		_busy = false
		board_busy_changed.emit(false)
		feedback_requested.emit("No match", 0.35)
		queue_redraw()
		return

	_move_count += 1
	await _resolve_cascades(a, b)

func _swap_cells(a: Vector2i, b: Vector2i) -> void:
	var a_index := _index(a.x, a.y)
	var b_index := _index(b.x, b.y)
	var temp := _cells[a_index]
	_cells[a_index] = _cells[b_index]
	_cells[b_index] = temp

func _base_tile_type(value: int) -> int:
	if value >= SPECIAL_OFFSET:
		return (value - SPECIAL_OFFSET) % TILE_TYPES
	return value

func _is_special(value: int) -> bool:
	return value >= SPECIAL_OFFSET

func _special_kind(value: int) -> int:
	if not _is_special(value):
		return -1
	return floori(float(value - SPECIAL_OFFSET) / float(TILE_TYPES))

func _special_value(kind: int, base_type: int) -> int:
	return SPECIAL_OFFSET + kind * TILE_TYPES + clampi(base_type, 0, TILE_TYPES - 1)

func _match_type(value: int) -> int:
	return _base_tile_type(value)

func _find_matches() -> Array[Vector2i]:
	var matched: Array[Vector2i] = []
	var seen: Dictionary = {}
	for y in BOARD_HEIGHT:
		var run_type := -1
		var run_start := 0
		var run_length := 0
		for x in range(BOARD_WIDTH + 1):
			var value := -1 if x == BOARD_WIDTH else _match_type(_cell(x, y))
			if value == run_type and value >= 0:
				run_length += 1
			else:
				if run_type >= 0 and run_length >= 3:
					for rx in range(run_start, run_start + run_length):
						seen[Vector2i(rx, y)] = true
				run_type = value
				run_start = x
				run_length = 1
	for x in BOARD_WIDTH:
		var run_type := -1
		var run_start := 0
		var run_length := 0
		for y in range(BOARD_HEIGHT + 1):
			var value := -1 if y == BOARD_HEIGHT else _match_type(_cell(x, y))
			if value == run_type and value >= 0:
				run_length += 1
			else:
				if run_type >= 0 and run_length >= 3:
					for ry in range(run_start, run_start + run_length):
						seen[Vector2i(x, ry)] = true
				run_type = value
				run_start = y
				run_length = 1
	for cell_variant: Variant in seen.keys():
		matched.append(cell_variant)
	return matched

func _resolve_cascades(swap_a: Vector2i = Vector2i(-1, -1), swap_b: Vector2i = Vector2i(-1, -1)) -> void:
	var cascade_index := 0
	var create_special := true
	while cascade_index < MAX_CASCADE_STEPS:
		var matches := _find_matches()
		if matches.is_empty():
			break
		cascade_index += 1
		var clear_set: Dictionary = {}
		for cell in matches:
			clear_set[cell] = true

		# Existing specials participating in the matched group activate first.
		for cell in matches:
			var value := _cell(cell.x, cell.y)
			if _is_special(value):
				_activate_special(cell, _special_kind(value), clear_set)

		# Only the first resolution in a player move creates a new special.
		# This prevents uncontrolled special creation during cascades.
		if create_special:
			var special_kind := _determine_special_kind(matches)
			if special_kind >= 0:
				var created_cell := _choose_special_creation_cell(matches, swap_a, swap_b)
				if _in_bounds(created_cell):
					var base_type := _base_tile_type(_cell(created_cell.x, created_cell.y))
					if base_type >= 0:
						clear_set.erase(created_cell)
						_set_cell(created_cell.x, created_cell.y, _special_value(special_kind, base_type))
						special_created.emit(SPECIAL_NAMES[special_kind], created_cell)
						feedback_requested.emit("Created %s" % SPECIAL_NAMES[special_kind], 0.8)
			create_special = false

		var cleared_cells: Array[Vector2i] = []
		var counts: Dictionary = {}
		for cell_variant: Variant in clear_set.keys():
			var cell: Vector2i = cell_variant
			if _in_bounds(cell):
				var base_type := _base_tile_type(_cell(cell.x, cell.y))
				if base_type >= 0 and base_type < TILE_TYPES:
					var resource_name := TILE_NAMES[base_type]
					counts[resource_name] = int(counts.get(resource_name, 0)) + 1
				cleared_cells.append(cell)
				_set_cell(cell.x, cell.y, -1)
		_score += cleared_cells.size() * 10 * cascade_index
		var affected_columns := _get_affected_columns(cleared_cells)
		_collapse_columns(affected_columns)
		_refill_empty(affected_columns)
		_flash_cells = cleared_cells
		_flash_until = Time.get_ticks_msec() + 180
		matches_resolved.emit(counts, cleared_cells.size(), cascade_index)
		if cascade_index > 1:
			feedback_requested.emit("Cascade x%d!" % cascade_index, minf(1.0, 0.55 + cascade_index * 0.08))
		queue_redraw()
		await get_tree().process_frame

	if cascade_index >= MAX_CASCADE_STEPS:
		feedback_requested.emit("Board stabilized.", 0.45)
	_finish_move()

func _resolve_special_swap(a: Vector2i, b: Vector2i) -> void:
	var clear_set: Dictionary = {}
	var kind_a := _special_kind(_cell(a.x, a.y))
	var kind_b := _special_kind(_cell(b.x, b.y))
	var harmony_triggered := kind_a == SPECIAL_HARMONY or kind_b == SPECIAL_HARMONY
	if harmony_triggered:
		for y in BOARD_HEIGHT:
			for x in BOARD_WIDTH:
				clear_set[Vector2i(x, y)] = true
		special_activated.emit("Harmony", a, clear_set.size())
		feedback_requested.emit("Harmony unleashed!", 1.0)
	else:
		_activate_special(a, kind_a, clear_set)
		_activate_special(b, kind_b, clear_set)
		# Special combinations receive a bonus without introducing a new system.
		feedback_requested.emit("Special combination!", 1.0)
	var cleared_cells: Array[Vector2i] = []
	var counts: Dictionary = {}
	for cell_variant: Variant in clear_set.keys():
		var cell: Vector2i = cell_variant
		if _in_bounds(cell):
			var base_type := _base_tile_type(_cell(cell.x, cell.y))
			if base_type >= 0 and base_type < TILE_TYPES:
				var resource_name := TILE_NAMES[base_type]
				counts[resource_name] = int(counts.get(resource_name, 0)) + 1
			cleared_cells.append(cell)
			_set_cell(cell.x, cell.y, -1)
	_score += cleared_cells.size() * 25
	var affected_columns := _get_affected_columns(cleared_cells)
	_collapse_columns(affected_columns)
	_refill_empty(affected_columns)
	_flash_cells = cleared_cells
	_flash_until = Time.get_ticks_msec() + 240
	matches_resolved.emit(counts, cleared_cells.size(), 1)
	queue_redraw()
	await get_tree().process_frame

func _finish_move() -> void:
	move_completed.emit(_move_count, _score)
	EventBus.match3_action_completed.emit("move_completed", {"moves": _move_count, "score": _score})
	if not _has_valid_move():
		_reshuffle_until_valid(true)
	_busy = false
	board_busy_changed.emit(false)
	queue_redraw()

func _determine_special_kind(matches: Array[Vector2i]) -> int:
	var horizontal_long := 0
	var vertical_long := 0
	var horizontal_four := 0
	var vertical_four := 0
	var row_counts: Dictionary = {}
	var col_counts: Dictionary = {}
	for cell in matches:
		row_counts[cell.y] = int(row_counts.get(cell.y, 0)) + 1
		col_counts[cell.x] = int(col_counts.get(cell.x, 0)) + 1
	for value: Variant in row_counts.values():
		if int(value) >= 6:
			horizontal_long = maxi(horizontal_long, int(value))
		elif int(value) == 5:
			horizontal_long = maxi(horizontal_long, 5)
		elif int(value) == 4:
			horizontal_four = maxi(horizontal_four, 4)
	for value: Variant in col_counts.values():
		if int(value) >= 6:
			vertical_long = maxi(vertical_long, int(value))
		elif int(value) == 5:
			vertical_long = maxi(vertical_long, 5)
		elif int(value) == 4:
			vertical_four = maxi(vertical_four, 4)
	if _has_intersection_shape(matches):
		return SPECIAL_BOMB
	if horizontal_long >= 7 or vertical_long >= 7:
		return SPECIAL_HARMONY
	if horizontal_long == 6 or vertical_long == 6:
		return SPECIAL_WIND
	if horizontal_long == 5 or vertical_long == 5:
		return SPECIAL_RAINBOW
	if horizontal_four > 0:
		return SPECIAL_LIGHTNING_ROW
	if vertical_four > 0:
		return SPECIAL_LIGHTNING_COLUMN
	return -1

func _has_intersection_shape(matches: Array[Vector2i]) -> bool:
	var lookup: Dictionary = {}
	for cell in matches:
		lookup[cell] = true
	for cell in matches:
		if lookup.has(Vector2i(cell.x - 1, cell.y)) and lookup.has(Vector2i(cell.x + 1, cell.y)) and lookup.has(Vector2i(cell.x, cell.y - 1)):
			return true
		if lookup.has(Vector2i(cell.x - 1, cell.y)) and lookup.has(Vector2i(cell.x + 1, cell.y)) and lookup.has(Vector2i(cell.x, cell.y + 1)):
			return true
		if lookup.has(Vector2i(cell.x, cell.y - 1)) and lookup.has(Vector2i(cell.x, cell.y + 1)) and lookup.has(Vector2i(cell.x + 1, cell.y)):
			return true
		if lookup.has(Vector2i(cell.x, cell.y - 1)) and lookup.has(Vector2i(cell.x, cell.y + 1)) and lookup.has(Vector2i(cell.x - 1, cell.y)):
			return true
	return false

func _choose_special_creation_cell(matches: Array[Vector2i], swap_a: Vector2i, swap_b: Vector2i) -> Vector2i:
	if _in_bounds(swap_b) and matches.has(swap_b):
		return swap_b
	if _in_bounds(swap_a) and matches.has(swap_a):
		return swap_a
	var sorted_cells: Array[Vector2i] = []
	for cell in matches:
		sorted_cells.append(cell)
	sorted_cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		if a.y == b.y:
			return a.x < b.x
		return a.y < b.y
	)
	return sorted_cells[sorted_cells.size() / 2] if not sorted_cells.is_empty() else Vector2i(-1, -1)

func _activate_special(cell: Vector2i, kind: int, clear_set: Dictionary) -> void:
	if not _in_bounds(cell) or kind < 0:
		return
	var before := clear_set.size()
	match kind:
		SPECIAL_LIGHTNING_ROW:
			for x in BOARD_WIDTH:
				clear_set[Vector2i(x, cell.y)] = true
		SPECIAL_LIGHTNING_COLUMN:
			for y in BOARD_HEIGHT:
				clear_set[Vector2i(cell.x, y)] = true
		SPECIAL_BOMB:
			for y in range(maxi(0, cell.y - 1), mini(BOARD_HEIGHT, cell.y + 2)):
				for x in range(maxi(0, cell.x - 1), mini(BOARD_WIDTH, cell.x + 2)):
					clear_set[Vector2i(x, y)] = true
		SPECIAL_RAINBOW:
			var resource_type := _base_tile_type(_cell(cell.x, cell.y))
			for y in BOARD_HEIGHT:
				for x in BOARD_WIDTH:
					if _base_tile_type(_cell(x, y)) == resource_type:
						clear_set[Vector2i(x, y)] = true
		SPECIAL_WIND:
			# Wind of EDEN is the broader special: clear the entire row and
			# both adjacent rows when possible.
			for y in range(maxi(0, cell.y - 1), mini(BOARD_HEIGHT, cell.y + 2)):
				for x in BOARD_WIDTH:
					clear_set[Vector2i(x, y)] = true
		SPECIAL_HARMONY:
			# Harmony is an exceptional board-wide special. Its broader
			# progression/Harmony meter integration belongs to later systems.
			for y in BOARD_HEIGHT:
				for x in BOARD_WIDTH:
					clear_set[Vector2i(x, y)] = true
	var added := clear_set.size() - before
	if kind < SPECIAL_NAMES.size():
		special_activated.emit(SPECIAL_NAMES[kind], cell, added)
		feedback_requested.emit("%s activated!" % SPECIAL_NAMES[kind], 1.0)

func _get_affected_columns(cleared_cells: Array[Vector2i]) -> Array[int]:
	var affected: Array[int] = []
	for cell in cleared_cells:
		if _in_bounds(cell) and not affected.has(cell.x):
			affected.append(cell.x)
	affected.sort()
	return affected

func _collapse_columns(affected_columns: Array[int]) -> void:
	# Strictly column-local gravity. Unaffected columns are never touched.
	for x in affected_columns:
		var write_y := BOARD_HEIGHT - 1
		for y in range(BOARD_HEIGHT - 1, -1, -1):
			var value := _cell(x, y)
			if value >= 0:
				_set_cell(x, write_y, value)
				if write_y != y:
					_set_cell(x, y, -1)
				write_y -= 1
		for y in range(write_y, -1, -1):
			_set_cell(x, y, -1)

func _refill_empty(affected_columns: Array[int]) -> void:
	for x in affected_columns:
		for y in BOARD_HEIGHT:
			if _cell(x, y) < 0:
				_set_cell(x, y, _rng.randi_range(0, TILE_TYPES - 1))

func _has_valid_move() -> bool:
	for y in BOARD_HEIGHT:
		for x in BOARD_WIDTH:
			var a := Vector2i(x, y)
			if x + 1 < BOARD_WIDTH and _would_swap_create_match(a, Vector2i(x + 1, y)):
				return true
			if y + 1 < BOARD_HEIGHT and _would_swap_create_match(a, Vector2i(x, y + 1)):
				return true
	return false

func _would_swap_create_match(a: Vector2i, b: Vector2i) -> bool:
	_swap_cells(a, b)
	var has_match := not _find_matches().is_empty()
	_swap_cells(a, b)
	return has_match

func _reshuffle_until_valid(announce: bool = true) -> void:
	var original := _cells.duplicate()
	var attempts := 0
	while attempts < MAX_RESHUFFLE_ATTEMPTS:
		attempts += 1
		_cells.shuffle()
		if _find_matches().is_empty() and _has_valid_move():
			if announce:
				board_reshuffled.emit()
				feedback_requested.emit("No more moves — board reshuffled.", 0.65)
			queue_redraw()
			return
	_cells = original
	_ensure_playable_fallback()
	if announce:
		board_reshuffled.emit()
		feedback_requested.emit("Board reshuffled.", 0.55)

func _draw() -> void:
	var board_size := Vector2(BOARD_WIDTH * CELL_SIZE, BOARD_HEIGHT * CELL_SIZE)
	draw_style_box(_make_panel_style(), Rect2(Vector2.ZERO, board_size + Vector2.ONE * BOARD_PADDING * 2.0))
	for y in BOARD_HEIGHT:
		for x in BOARD_WIDTH:
			var cell := Vector2i(x, y)
			var value := _cell(x, y)
			var rect := Rect2(Vector2(BOARD_PADDING + x * CELL_SIZE + 3.0, BOARD_PADDING + y * CELL_SIZE + 3.0), Vector2(CELL_SIZE - 6.0, CELL_SIZE - 6.0))
			var base_type := _base_tile_type(value)
			var fill := Color("#1B242B") if value < 0 else TILE_COLORS[base_type]
			if _flash_until > Time.get_ticks_msec() and _flash_cells.has(cell):
				var pulse := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.04)
				fill = fill.lightened(0.22 + pulse * 0.18)
			draw_rect(rect, fill, true)
			draw_rect(rect, Color(1, 1, 1, 0.16), false, 2.0)
			if value >= 0:
				if _is_special(value):
					_draw_special(rect, _special_kind(value), base_type)
				else:
					draw_string(ThemeDB.fallback_font, rect.position + Vector2(CELL_SIZE * 0.39, CELL_SIZE * 0.62), TILE_LETTERS[base_type], HORIZONTAL_ALIGNMENT_CENTER, CELL_SIZE * 0.22, 25, Color.WHITE)
	if _selected != Vector2i(-1, -1):
		var selected_rect := Rect2(Vector2(BOARD_PADDING + _selected.x * CELL_SIZE + 2.0, BOARD_PADDING + _selected.y * CELL_SIZE + 2.0), Vector2(CELL_SIZE - 4.0, CELL_SIZE - 4.0))
		draw_rect(selected_rect, Color(1, 1, 1, 0.9), false, 4.0)

func _draw_special(rect: Rect2, kind: int, base_type: int) -> void:
	var center := rect.get_center()
	var radius := minf(rect.size.x, rect.size.y) * 0.28
	match kind:
		SPECIAL_LIGHTNING_ROW:
			draw_line(center + Vector2(-radius, 0), center + Vector2(radius, 0), Color.WHITE, 5.0)
			draw_line(center + Vector2(-radius * 0.65, -radius * 0.16), center + Vector2(radius * 0.65, -radius * 0.16), Color.WHITE, 2.0)
			draw_string(ThemeDB.fallback_font, rect.position + Vector2(6, rect.size.y - 7), TILE_LETTERS[base_type], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.8))
		SPECIAL_LIGHTNING_COLUMN:
			draw_line(center + Vector2(0, -radius), center + Vector2(0, radius), Color.WHITE, 5.0)
			draw_line(center + Vector2(-radius * 0.16, -radius * 0.65), center + Vector2(-radius * 0.16, radius * 0.65), Color.WHITE, 2.0)
			draw_string(ThemeDB.fallback_font, rect.position + Vector2(6, rect.size.y - 7), TILE_LETTERS[base_type], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.8))
		SPECIAL_BOMB:
			draw_circle(center, radius, Color(0.08, 0.08, 0.1, 0.95))
			draw_circle(center, radius * 0.65, Color(1, 1, 1, 0.8), false, 3.0)
			draw_string(ThemeDB.fallback_font, center + Vector2(-8, 7), "B", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
		SPECIAL_RAINBOW:
			draw_circle(center, radius * 0.9, Color.WHITE, false, 5.0)
			draw_circle(center, radius * 0.5, Color.WHITE)
			draw_string(ThemeDB.fallback_font, center + Vector2(-8, 7), "R", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
		SPECIAL_WIND:
			draw_arc(center, radius, -2.7, 0.7, 20, Color.WHITE, 4.0)
			draw_arc(center + Vector2(4, 5), radius * 0.65, -2.7, 0.7, 16, Color.WHITE, 3.0)
		SPECIAL_HARMONY:
			draw_circle(center, radius * 0.9, Color.WHITE, false, 4.0)
			draw_circle(center, radius * 0.35, Color.WHITE)
			draw_string(ThemeDB.fallback_font, center + Vector2(-8, 7), "H", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
		_:
			draw_circle(center, radius * 0.75, Color.WHITE, false, 4.0)

func _make_panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#10171D")
	style.border_color = Color("#34434E")
	style.set_border_width_all(3)
	style.set_corner_radius_all(10)
	return style
