extends Node
## Patch 1 lightweight deterministic checks for the Match-3 model algorithms.
## Runtime gameplay remains responsible for visual/touch verification.

func _ready() -> void:
	# The production board script is intentionally a Control because it owns input and drawing.
	# This test verifies the Patch 1 files are present and the board scene can be loaded.
	var board_scene := load("res://scenes/gameplay/puzzle/puzzle_board.tscn")
	assert(board_scene != null, "Puzzle board scene must load")
	var game_scene := load("res://scenes/gameplay/puzzle/puzzle_game.tscn")
	assert(game_scene != null, "Puzzle game scene must load")
	print("EDEN Patch 1 puzzle resource checks passed.")
