extends Node

@onready var main_menu: Control = $MainMenu
@onready var game_view: Control = $GameView
@onready var player_setup: Control = $PlayerSetup

var game_manager: GameManager = null
var ui_controller: UIController = null

func _ready():
	main_menu.visible = true
	game_view.visible = false
	player_setup.visible = false
	
	main_menu.get_node("StartButton").pressed.connect(_on_start_pressed)
	player_setup.get_node("StartGameButton").pressed.connect(_on_start_game_pressed)
	player_setup.get_node("BackButton").pressed.connect(_on_back_to_menu)

func _on_start_pressed():
	main_menu.visible = false
	player_setup.visible = true

func _on_start_game_pressed():
	var player_count_slider = player_setup.get_node("PlayerCountSlider")
	var player_count = int(player_count_slider.value)
	
	player_setup.visible = false
	game_view.visible = true
	
	start_game(player_count)

func _on_back_to_menu():
	player_setup.visible = false
	main_menu.visible = true

func start_game(player_count: int):
	if not game_manager:
		game_manager = GameManager.new()
		add_child(game_manager)
	
	if not ui_controller:
		ui_controller = game_view.get_node("CanvasLayer/UIController") as UIController
		if ui_controller:
			ui_controller.setup(game_manager)
	
	game_manager.setup_players(player_count)
	
	var map_display = game_view.get_node("CanvasLayer/MapDisplay")
	if map_display:
		map_display.setup(game_manager.map_manager)
	
	if game_manager:
		game_manager.add_log("游戏初始化完成！")
