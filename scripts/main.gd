extends Node

func _ready():
	print("=== 大金融家 v1.0 ===")
	print("项目初始化完成")
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
