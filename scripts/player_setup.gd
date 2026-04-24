extends Control

@onready var player_count_slider: HSlider = $CanvasLayer/PlayerCountContainer/PlayerCountSlider
@onready var player_count_label: Label = $CanvasLayer/PlayerCountContainer/PlayerCountLabel
@onready var start_game_button: Button = $CanvasLayer/StartGameButton
@onready var back_button: Button = $CanvasLayer/BackButton

func _ready():
	_on_slider_changed(2)

func _on_slider_changed(value: float):
	player_count_label.text = "玩家数量: %d" % int(value)

func _on_start_game_pressed():
	Globals.configure_heatseat(int(player_count_slider.value))
	get_tree().change_scene_to_file("res://scenes/game.tscn")

func _on_back_pressed():
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
