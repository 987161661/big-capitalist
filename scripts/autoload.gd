extends Node

enum GameMode {
	HEATSEAT,
	SINGLE_PLAYER
}

var selected_player_count: int = 2
var game_mode: int = GameMode.HEATSEAT
var ai_player_count: int = 0

func configure_heatseat(player_count: int) -> void:
	selected_player_count = clampi(player_count, 2, 4)
	game_mode = GameMode.HEATSEAT
	ai_player_count = 0

func configure_single_player(ai_count: int = 1) -> void:
	ai_player_count = clampi(ai_count, 1, 3)
	selected_player_count = ai_player_count + 1
	game_mode = GameMode.SINGLE_PLAYER

func is_single_player_mode() -> bool:
	return game_mode == GameMode.SINGLE_PLAYER

func get_mode_display_name() -> String:
	if is_single_player_mode():
		return "单人标准局"
	return "本地热座"

func _ready():
	print("=== Big Investor v1.0 ===")
	print("Globals autoload initialized")
	print("Ready to start the game from main_menu scene")
