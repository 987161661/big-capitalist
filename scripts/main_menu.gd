extends Control

@onready var title_label: Label = $CanvasLayer/TitleLabel
@onready var start_button: Button = $CanvasLayer/StartButton
@onready var single_player_button: Button = $CanvasLayer/SinglePlayerButton
@onready var settings_button: Button = $CanvasLayer/SettingsButton
@onready var quit_button: Button = $CanvasLayer/QuitButton

func _on_start_pressed():
	Globals.configure_heatseat(2)
	get_tree().change_scene_to_file("res://scenes/player_setup.tscn")

func _on_single_player_pressed():
	Globals.configure_single_player(1)
	get_tree().change_scene_to_file("res://scenes/game.tscn")

func _on_settings_pressed():
	print("设置功能开发中...")

func _on_quit_pressed():
	get_tree().quit()
