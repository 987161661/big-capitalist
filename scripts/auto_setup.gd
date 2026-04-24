extends Node

func _ready():
	print("大金融家 - 自动场景设置")
	setup_main_menu()
	setup_player_setup()
	setup_game_scene()

func setup_main_menu():
	var scene = Node2D.new()
	scene.name = "MainMenu"
	
	var canvas = CanvasLayer.new()
	canvas.name = "CanvasLayer"
	scene.add_child(canvas)
	
	var control = Control.new()
	control.name = "."
	control.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(control)
	
	var title = Label.new()
	title.name = "TitleLabel"
	title.text = "大金融家"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.position = Vector2(640, 200)
	title.size = Vector2(400, 100)
	title.add_theme_font_size_override("font_size", 48)
	control.add_child(title)
	
	var start_btn = Button.new()
	start_btn.name = "StartButton"
	start_btn.text = "开始游戏"
	start_btn.position = Vector2(540, 350)
	start_btn.size = Vector2(200, 60)
	control.add_child(start_btn)
	
	var settings_btn = Button.new()
	settings_btn.name = "SettingsButton"
	settings_btn.text = "设置"
	settings_btn.position = Vector2(540, 430)
	settings_btn.size = Vector2(200, 60)
	control.add_child(settings_btn)
	
	var quit_btn = Button.new()
	quit_btn.name = "QuitButton"
	quit_btn.text = "退出"
	quit_btn.position = Vector2(540, 510)
	quit_btn.size = Vector2(200, 60)
	control.add_child(quit_btn)
	
	var script = GDScript.new()
	script.source_code = 'extends Control\n\nfunc _ready():\n\tget_node("CanvasLayer/StartButton").pressed.connect(_on_start_pressed)\n\tget_node("CanvasLayer/SettingsButton").pressed.connect(_on_settings_pressed)\n\tget_node("CanvasLayer/QuitButton").pressed.connect(_on_quit_pressed)\n\nfunc _on_start_pressed():\n\tget_tree().change_scene_to_file("res://scenes/player_setup.tscn")\n\nfunc _on_settings_pressed():\n\tprint("设置功能开发中...")\n\nfunc _on_quit_pressed():\n\tget_tree().quit()'
	scene.set_script(script)
	
	var packed = PackedScene.new()
	if packed.pack(scene) == OK:
		DirAccess.make_dir_recursive_absolute("res://scenes".simplify_path())
		var result = ResourceSaver.save(packed, "res://scenes/main_menu.tscn")
		print("主菜单场景创建成功" if result == OK else "主菜单场景创建失败")
	
	scene.queue_free()

func setup_player_setup():
	var scene = Node2D.new()
	scene.name = "PlayerSetup"
	
	var canvas = CanvasLayer.new()
	canvas.name = "CanvasLayer"
	scene.add_child(canvas)
	
	var control = Control.new()
	control.name = "."
	control.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(control)
	
	var slider_container = HBoxContainer.new()
	slider_container.name = "PlayerCountContainer"
	slider_container.position = Vector2(440, 300)
	slider_container.size = Vector2(400, 40)
	control.add_child(slider_container)
	
	var slider = HSlider.new()
	slider.name = "PlayerCountSlider"
	slider.min_value = 2
	slider.max_value = 4
	slider.step = 1
	slider.value = 2
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider_container.add_child(slider)
	
	var label = Label.new()
	label.name = "PlayerCountLabel"
	label.text = "玩家数量: 2"
	label.custom_minimum_size = Vector2(150, 40)
	slider_container.add_child(label)
	
	var start_btn = Button.new()
	start_btn.name = "StartGameButton"
	start_btn.text = "开始游戏"
	start_btn.position = Vector2(540, 400)
	start_btn.size = Vector2(200, 60)
	control.add_child(start_btn)
	
	var back_btn = Button.new()
	back_btn.name = "BackButton"
	back_btn.text = "返回"
	back_btn.position = Vector2(540, 480)
	back_btn.size = Vector2(200, 60)
	control.add_child(back_btn)
	
	var script = GDScript.new()
	script.source_code = 'extends Control\n\nfunc _ready():\n\tvar slider = get_node("CanvasLayer/PlayerCountContainer/PlayerCountSlider")\n\tvar label = get_node("CanvasLayer/PlayerCountContainer/PlayerCountLabel")\n\tslider.value_changed.connect(_on_slider_changed)\n\tget_node("CanvasLayer/StartGameButton").pressed.connect(_on_start_game_pressed)\n\tget_node("CanvasLayer/BackButton").pressed.connect(_on_back_pressed)\n\nfunc _on_slider_changed(value: float):\n\tlabel.text = "玩家数量: %d" % int(value)\n\nfunc _on_start_game_pressed():\n\tget_tree().change_scene_to_file("res://scenes/game.tscn")\n\nfunc _on_back_pressed():\n\tget_tree().change_scene_to_file("res://scenes/main_menu.tscn")'
	scene.set_script(script)
	
	var packed = PackedScene.new()
	if packed.pack(scene) == OK:
		var result = ResourceSaver.save(packed, "res://scenes/player_setup.tscn")
		print("玩家设置场景创建成功" if result == OK else "玩家设置场景创建失败")
	
	scene.queue_free()

func setup_game_scene():
	var scene = Node2D.new()
	scene.name = "Game"
	
	var canvas = CanvasLayer.new()
	canvas.name = "CanvasLayer"
	scene.add_child(canvas)
	
	var game_view = Control.new()
	game_view.name = "GameView"
	game_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(game_view)
	
	var status_panel = Panel.new()
	status_panel.name = "StatusPanel"
	status_panel.position = Vector2(10, 10)
	status_panel.size = Vector2(300, 150)
	game_view.add_child(status_panel)
	
	var player_label = Label.new()
	player_label.name = "PlayerLabel"
	player_label.text = "当前: 玩家1"
	player_label.position = Vector2(10, 10)
	status_panel.add_child(player_label)
	
	var turn_label = Label.new()
	turn_label.name = "TurnLabel"
	turn_label.text = "回合: 1"
	turn_label.position = Vector2(10, 40)
	status_panel.add_child(turn_label)
	
	var action_label = Label.new()
	action_label.name = "ActionPointsLabel"
	action_label.text = "行动点: 10.0"
	action_label.position = Vector2(10, 70)
	status_panel.add_child(action_label)
	
	var cash_label = Label.new()
	cash_label.name = "CashLabel"
	cash_label.text = "金币: G10000"
	cash_label.position = Vector2(10, 100)
	status_panel.add_child(cash_label)
	
	var event_log = RichTextLabel.new()
	event_log.name = "EventLog"
	event_log.position = Vector2(10, 170)
	event_log.size = Vector2(300, 540)
	event_log.bbcode_enabled = true
	game_view.add_child(event_log)
	
	var map_display = Control.new()
	map_display.name = "MapDisplay"
	map_display.position = Vector2(320, 10)
	game_view.add_child(map_display)
	
	var packed = PackedScene.new()
	if packed.pack(scene) == OK:
		var result = ResourceSaver.save(packed, "res://scenes/game.tscn")
		print("游戏场景创建成功" if result == OK else "游戏场景创建失败")
	
	scene.queue_free()
