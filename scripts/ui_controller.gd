class_name UIController
extends Control

const ACTION_NONE := ""
const ACTION_PURCHASE := "purchase"
const ACTION_UPGRADE := "upgrade"

@onready var status_panel: Panel = $"../GameView/StatusPanel"
@onready var player_label: Label = $"../GameView/StatusPanel/PlayerLabel"
@onready var mode_label: Label = $"../GameView/StatusPanel/ModeLabel"
@onready var turn_label: Label = $"../GameView/StatusPanel/TurnLabel"
@onready var action_points_label: Label = $"../GameView/StatusPanel/ActionPointsLabel"
@onready var cash_label: Label = $"../GameView/StatusPanel/CashLabel"
@onready var assets_label: Label = $"../GameView/StatusPanel/AssetsLabel"
@onready var finance_line_label: Label = $"../GameView/StatusPanel/FinanceLineLabel"
@onready var risk_line_label: Label = $"../GameView/StatusPanel/RiskLineLabel"
@onready var status_hint_label: Label = $"../GameView/StatusPanel/StatusHintLabel"
@onready var bank_button: Button = $"../GameView/StatusPanel/BankButton"
@onready var event_log: RichTextLabel = $"../GameView/EventLog"
@onready var asset_panel: Panel = $"../GameView/AssetPanel"
@onready var asset_title_label: Label = $"../GameView/AssetPanel/AssetTitle"
@onready var asset_subtitle_label: Label = $"../GameView/AssetPanel/AssetSubtitle"
@onready var ranking_label: RichTextLabel = $"../GameView/AssetPanel/RankingLabel"
@onready var property_label: RichTextLabel = $"../GameView/AssetPanel/PropertyLabel"
@onready var asset_hint_label: Label = $"../GameView/AssetPanel/AssetHintLabel"
@onready var tile_info_panel: Panel = $"../GameView/TileInfoPanel"
@onready var tile_type_badge_label: Label = $"../GameView/TileInfoPanel/TileTypeBadge"
@onready var tile_type_icon: TextureRect = $"../GameView/TileInfoPanel/TileTypeIcon"
@onready var tile_name_label: Label = $"../GameView/TileInfoPanel/TileName"
@onready var tile_price_label: Label = $"../GameView/TileInfoPanel/TilePrice"
@onready var tile_owner_label: Label = $"../GameView/TileInfoPanel/TileOwner"
@onready var tile_hint_label: Label = $"../GameView/TileInfoPanel/TileHint"
@onready var interaction_dialog: Panel = $"../GameView/InteractionDialog"
@onready var dialog_card: Panel = $"../GameView/InteractionDialog/DialogCard"
@onready var dialog_ribbon: Panel = $"../GameView/InteractionDialog/DialogCard/DialogRibbon"
@onready var dialog_title_label: Label = $"../GameView/InteractionDialog/DialogTitle"
@onready var dialog_subtitle_label: Label = $"../GameView/InteractionDialog/DialogSubtitle"
@onready var dialog_description_label: Label = $"../GameView/InteractionDialog/DialogDescription"
@onready var dialog_yes_button: Button = $"../GameView/InteractionDialog/YesButton"
@onready var dialog_no_button: Button = $"../GameView/InteractionDialog/NoButton"
@onready var dialog_hint_label: Label = $"../GameView/InteractionDialog/DialogHint"
@onready var bank_panel = $"../GameView/BankPanel"

var game_manager = null
var is_asset_panel_open: bool = false
var pending_action: String = ACTION_NONE
var pending_player = null
var dialog_yes_selected: bool = true
var dialog_tween: Tween
var last_log_count: int = 0

func setup(game_mgr) -> void:
	game_manager = game_mgr
	focus_mode = Control.FOCUS_ALL
	_apply_theme()
	_connect_game_signals()
	_wire_dialog_buttons()
	_wire_bank_button()
	status_panel.visible = true
	event_log.visible = true
	asset_panel.visible = false
	interaction_dialog.visible = false
	bank_panel.visible = false
	interaction_dialog.modulate = Color(1, 1, 1, 0)
	interaction_dialog.scale = Vector2(0.92, 0.92)
	_rebuild_event_log()
	update_display()

func _process(_delta: float) -> void:
	if game_manager and not game_manager.is_game_over:
		update_display()

func update_display() -> void:
	if not game_manager:
		return

	var player = game_manager.get_current_player()
	if not player:
		return

	var tile = game_manager.map_manager.get_tile(player.position)
	if tile:
		update_tile_info(tile, player)
	_update_status_panel(player)
	_update_bank_panel(player)
	if is_asset_panel_open:
		update_asset_panel()

func update_tile_info(tile, player) -> void:
	tile_info_panel.visible = true
	tile_type_badge_label.text = _get_tile_type_name(tile.tile_type)
	tile_type_icon.visible = false
	tile_type_badge_label.add_theme_stylebox_override(
		"normal",
		_make_panel_style(_get_tile_badge_color(tile.tile_type), _get_tile_badge_color(tile.tile_type).darkened(0.22), 2)
	)
	tile_name_label.text = tile.get_display_name()
	tile_price_label.text = _build_tile_price_summary(tile, player)
	tile_hint_label.text = _get_tile_hint(tile, player)

	if tile.owner_id == -1:
		tile_owner_label.text = "所有者: 无"
		tile_owner_label.modulate = Color("#7b6650")
	elif tile.owner_id == player.player_id:
		tile_owner_label.text = "所有者: 你"
		tile_owner_label.modulate = Color("#2f9d61")
	else:
		var owner = game_manager.get_player_by_id(tile.owner_id)
		tile_owner_label.text = "所有者: %s" % owner.player_name
		tile_owner_label.modulate = owner.color

func open_interaction_dialog(player) -> bool:
	if not game_manager or not player:
		return false

	var tile = game_manager.map_manager.get_tile(player.position)
	if not tile:
		return false

	var action := _get_available_action(tile, player)
	if action == ACTION_NONE:
		return false

	pending_action = action
	pending_player = player
	dialog_yes_selected = true

	if action == ACTION_PURCHASE:
		dialog_title_label.text = "购买地块"
		dialog_subtitle_label.text = "新的商业机会来了"
		dialog_description_label.text = "花费 G%d 购买这块%s？" % [int(tile.current_price), tile.get_display_name()]
	else:
		dialog_title_label.text = "升级地块"
		dialog_subtitle_label.text = "让你的资产更进一步"
		dialog_description_label.text = "花费 G%d 将%s升级到下一等级？" % [int(tile.get_upgrade_cost()), tile.get_display_name()]

	_update_dialog_selection()
	_show_dialog()
	grab_focus()
	return true

func is_interaction_dialog_open() -> bool:
	return interaction_dialog.visible

func is_bank_panel_open() -> bool:
	return bank_panel != null and bank_panel.visible

func close_interaction_dialog() -> void:
	pending_action = ACTION_NONE
	pending_player = null
	dialog_yes_selected = true
	_hide_dialog()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.echo:
		return

	if is_bank_panel_open():
		if _is_cancel(event) or _is_key_pressed(event, KEY_B):
			close_bank_panel()
			get_viewport().set_input_as_handled()
		return

	if is_interaction_dialog_open():
		if _is_left_navigation(event):
			dialog_yes_selected = true
			_update_dialog_selection()
			get_viewport().set_input_as_handled()
			return
		if _is_right_navigation(event):
			dialog_yes_selected = false
			_update_dialog_selection()
			get_viewport().set_input_as_handled()
			return
		if _is_confirm(event):
			if dialog_yes_selected:
				_execute_pending_action()
			else:
				close_interaction_dialog()
			get_viewport().set_input_as_handled()
			return
		if _is_cancel(event):
			close_interaction_dialog()
			get_viewport().set_input_as_handled()
			return

	if event.is_action_pressed("toggle_assets"):
		toggle_asset_panel()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("end_turn"):
		if game_manager and not game_manager.is_game_over:
			game_manager.end_turn()
			get_viewport().set_input_as_handled()
	elif _is_key_pressed(event, KEY_B):
		toggle_bank_panel()
		get_viewport().set_input_as_handled()

func toggle_asset_panel() -> void:
	is_asset_panel_open = !is_asset_panel_open
	asset_panel.visible = is_asset_panel_open
	if is_asset_panel_open:
		update_asset_panel()

func update_asset_panel() -> void:
	if not game_manager:
		return
	var current_player = game_manager.get_current_player()
	if not current_player:
		return

	asset_title_label.text = "%s 的资产总览" % current_player.player_name
	asset_subtitle_label.text = "现金、存款、贷款和地产一屏查看"

	var ranking_lines: Array[String] = ["[b]玩家排名[/b]"]
	var rankings = game_manager.get_player_rankings()
	for index in range(rankings.size()):
		var player = rankings[index]
		ranking_lines.append(
			"%d. [color=%s]%s[/color]  总资产 %s  现金 %s" % [
				index + 1,
				player.color.to_html(),
				player.player_name,
				_format_money(player.get_total_assets()),
				_format_money(player.cash),
			]
		)
	ranking_label.text = String("\n").join(ranking_lines)

	var property_lines: Array[String] = [
		"[b]当前玩家财务[/b]",
		"现金: %s" % _format_money(current_player.cash),
		"存款: %s" % _format_money(current_player.deposit),
		"贷款: %s" % _format_money(current_player.loan),
		"下回合净利息: %s" % _format_money(game_manager.get_next_interest_due(current_player)),
		"场上最高收费: %s" % _format_money(game_manager.get_max_threat_toll(current_player)),
		"地产数量: %d" % current_player.properties.size(),
		"",
		"[b]地产列表[/b]",
	]
	if current_player.properties.is_empty():
		property_lines.append("暂无地产，优先占下高价值区域。")
	else:
		for tile in current_player.properties:
			property_lines.append(
				"- %s  现价 %s  等级 Lv%d" % [
					tile.get_display_name(),
					_format_money(int(tile.current_price)),
					tile.building_level,
				]
			)
	property_label.text = String("\n").join(property_lines)

func _wire_dialog_buttons() -> void:
	if not dialog_yes_button.pressed.is_connected(_on_dialog_yes_pressed):
		dialog_yes_button.pressed.connect(_on_dialog_yes_pressed)
	if not dialog_no_button.pressed.is_connected(_on_dialog_no_pressed):
		dialog_no_button.pressed.connect(_on_dialog_no_pressed)

func _wire_bank_button() -> void:
	if bank_button and not bank_button.pressed.is_connected(_on_bank_button_pressed):
		bank_button.pressed.connect(_on_bank_button_pressed)
	if bank_panel and bank_panel.has_signal("bank_closed") and not bank_panel.bank_closed.is_connected(_on_bank_closed):
		bank_panel.bank_closed.connect(_on_bank_closed)

func _execute_pending_action() -> void:
	if not game_manager or not pending_player:
		close_interaction_dialog()
		return

	match pending_action:
		ACTION_PURCHASE:
			game_manager.purchase_tile(pending_player)
		ACTION_UPGRADE:
			game_manager.upgrade_tile(pending_player)

	close_interaction_dialog()

func _get_available_action(tile, player) -> String:
	if tile.is_purchasable():
		return ACTION_PURCHASE
	if tile.owner_id == player.player_id and tile.can_upgrade(tile.traffic_factor):
		return ACTION_UPGRADE
	return ACTION_NONE

func _build_tile_price_summary(tile, player) -> String:
	var lines: Array[String] = ["价格: G%d" % int(tile.current_price)]
	if tile.owner_id != -1 and tile.owner_id != player.player_id:
		lines.append("预计收费: G%d" % int(tile.calculate_toll()))
	elif tile.is_purchasable():
		lines.append("购买后现金: %s" % _format_money(player.cash - int(tile.current_price)))
	elif tile.owner_id == player.player_id and tile.can_upgrade(tile.traffic_factor):
		lines.append("升级费: %s" % _format_money(int(tile.get_upgrade_cost())))
		lines.append("升级后现金: %s" % _format_money(player.cash - int(tile.get_upgrade_cost())))
	return "\n".join(lines)

func _get_tile_hint(tile, player) -> String:
	var action := _get_available_action(tile, player)
	if action == ACTION_PURCHASE:
		var remaining_cash: int = player.cash - int(tile.current_price)
		return "回车: 购买这块地，买后现金 %s" % _format_money(remaining_cash)
	if action == ACTION_UPGRADE:
		var cost: int = int(tile.get_upgrade_cost())
		return "回车: 升级你的地块，升级后现金 %s" % _format_money(player.cash - cost)
	if tile.tile_type == 0:
		return "道路地格，可继续移动"
	if tile.owner_id == player.player_id:
		return "这是你的地块，当前不可升级，可按 B 打开银行"
	if tile.owner_id != -1:
		var owner = game_manager.get_player_by_id(tile.owner_id)
		return "这里属于 %s" % owner.player_name
	return "当前地格无可执行交互，可按 B 打开银行"

func _update_dialog_selection() -> void:
	var selected_style := _make_button_style(Color("#ffd76f"), Color("#f2b63f"), Color("#8a5a18"), 5)
	var idle_style := _make_button_style(Color("#f1e3c3"), Color("#d8be8b"), Color("#7f6440"), 3)

	if dialog_yes_selected:
		_apply_button_style(dialog_yes_button, selected_style, Color("#6f4714"))
		_apply_button_style(dialog_no_button, idle_style, Color("#6b5a42"))
	else:
		_apply_button_style(dialog_yes_button, idle_style, Color("#6b5a42"))
		_apply_button_style(dialog_no_button, selected_style, Color("#6f4714"))

func _apply_button_style(button: Button, style: StyleBoxFlat, font_color: Color) -> void:
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", style)
	button.add_theme_stylebox_override("pressed", style)
	button.add_theme_stylebox_override("focus", style)
	button.add_theme_color_override("font_color", font_color)

func _on_dialog_yes_pressed() -> void:
	dialog_yes_selected = true
	_update_dialog_selection()
	_execute_pending_action()

func _on_dialog_no_pressed() -> void:
	dialog_yes_selected = false
	_update_dialog_selection()
	close_interaction_dialog()

func _on_bank_button_pressed() -> void:
	toggle_bank_panel()

func _on_bank_closed() -> void:
	grab_focus()

func toggle_bank_panel() -> void:
	if not game_manager or game_manager.is_game_over:
		return
	var current_player = game_manager.get_current_player()
	if not current_player or current_player.is_ai:
		return
	if is_interaction_dialog_open():
		close_interaction_dialog()
	if is_asset_panel_open:
		toggle_asset_panel()
	if is_bank_panel_open():
		close_bank_panel()
	else:
		bank_panel.open(current_player, game_manager)

func close_bank_panel() -> void:
	if bank_panel and bank_panel.visible:
		bank_panel.visible = false
		grab_focus()

func _is_left_navigation(event: InputEvent) -> bool:
	return event.is_action_pressed("move_left") or _is_key_pressed(event, KEY_LEFT)

func _is_right_navigation(event: InputEvent) -> bool:
	return event.is_action_pressed("move_right") or _is_key_pressed(event, KEY_RIGHT)

func _is_confirm(event: InputEvent) -> bool:
	return event.is_action_pressed("interact") or _is_key_pressed(event, KEY_ENTER) or _is_key_pressed(event, KEY_KP_ENTER)

func _is_cancel(event: InputEvent) -> bool:
	return _is_key_pressed(event, KEY_ESCAPE)

func _is_key_pressed(event: InputEvent, target_key: Key) -> bool:
	return event is InputEventKey and event.pressed and event.keycode == target_key

func _connect_game_signals() -> void:
	if not game_manager:
		return
	if not game_manager.log_added.is_connected(_on_log_added):
		game_manager.log_added.connect(_on_log_added)
	if not game_manager.turn_changed.is_connected(_on_turn_changed):
		game_manager.turn_changed.connect(_on_turn_changed)
	if not game_manager.tile_purchased.is_connected(_on_assets_changed):
		game_manager.tile_purchased.connect(_on_assets_changed)
	if not game_manager.tile_upgraded.is_connected(_on_assets_changed):
		game_manager.tile_upgraded.connect(_on_assets_changed)
	if not game_manager.rent_paid.is_connected(_on_assets_changed):
		game_manager.rent_paid.connect(_on_assets_changed)
	if not game_manager.game_over.is_connected(_on_game_over):
		game_manager.game_over.connect(_on_game_over)

func _update_status_panel(player) -> void:
	var risk = game_manager.get_risk_summary(player)
	player_label.text = "当前: %s" % player.player_name
	player_label.modulate = player.color
	mode_label.text = "模式: %s" % game_manager.get_mode_display_name()
	turn_label.text = "回合: %d" % game_manager.turn_number
	action_points_label.text = "行动点: %.1f" % player.action_points
	cash_label.text = "金币: %s" % _format_money(player.cash)
	assets_label.text = "总资产: %s" % _format_money(player.get_total_assets())
	finance_line_label.text = "利息: %s  最高收费: %s" % [
		_format_money(game_manager.get_next_interest_due(player)),
		_format_money(game_manager.get_max_threat_toll(player)),
	]
	risk_line_label.text = "风险: %s  %s" % [risk["level"], risk["message"]]
	risk_line_label.modulate = risk["color"]
	bank_button.disabled = player.is_ai or game_manager.is_game_over
	status_hint_label.text = "B: 银行  Tab: 资产面板  Space: 结束回合  Enter: 交互"

func _update_bank_panel(player) -> void:
	if bank_panel and bank_panel.visible:
		bank_panel.current_player = player
		bank_panel.game_manager = game_manager
		bank_panel.update_display()

func _rebuild_event_log() -> void:
	if not game_manager:
		return
	event_log.clear()
	last_log_count = 0
	for message in game_manager.event_log:
		_append_log_message(message)

func _append_log_message(message: String) -> void:
	var color := "#6d5c45"
	if message.contains("获胜") or message.contains("购买") or message.contains("升级"):
		color = "#8a5b22"
	elif message.contains("支付过路费") or message.contains("破产"):
		color = "#a84545"
	elif message.contains("轮到"):
		color = "#2f7a63"
	event_log.append_text("[color=%s]• %s[/color]\n" % [color, message])
	last_log_count += 1

func _on_log_added(message: String) -> void:
	_append_log_message(message)
	if is_asset_panel_open:
		update_asset_panel()

func _on_turn_changed(_current_player, _turn_number: int) -> void:
	if is_bank_panel_open():
		close_bank_panel()
	update_display()

func _on_assets_changed(_arg1 = null, _arg2 = null, _arg3 = null) -> void:
	if is_asset_panel_open:
		update_asset_panel()
	update_display()

func _on_game_over(_winner) -> void:
	close_bank_panel()

func _format_money(amount: int) -> String:
	return "G%d" % amount

func _get_tile_type_name(tile_type: int) -> String:
	match tile_type:
		0:
			return "道路"
		1:
			return "商业区"
		2:
			return "居民区"
		3:
			return "工业区"
		4:
			return "乡村"
		_:
			return "未知"

func _get_tile_badge_color(tile_type: int) -> Color:
	match tile_type:
		0:
			return Color("#4a4a4a")
		1:
			return Color("#3d7dff")
		2:
			return Color("#7b6a55")
		3:
			return Color("#d7aa17")
		4:
			return Color("#2f9d61")
		_:
			return Color("#6d5c45")

func _apply_theme() -> void:
	var status_style := _make_panel_style(Color("#fff8ef"), Color("#d2bb88"), 6)
	var info_style := _make_panel_style(Color("#fff8ef"), Color("#d2bb88"), 6)
	var asset_style := _make_panel_style(Color("#fffaf2"), Color("#d4bd8d"), 8)
	var dialog_style := _make_panel_style(Color("#fffdf6"), Color("#d8c08c"), 8)
	var ribbon_style := _make_panel_style(Color("#ffcf69"), Color("#f1b64d"), 4)
	var log_style := _make_panel_style(Color("#fffdf7"), Color("#dbc89b"), 6)

	status_panel.add_theme_stylebox_override("panel", status_style)
	tile_info_panel.add_theme_stylebox_override("panel", info_style)
	asset_panel.add_theme_stylebox_override("panel", asset_style)
	dialog_card.add_theme_stylebox_override("panel", dialog_style)
	dialog_ribbon.add_theme_stylebox_override("panel", ribbon_style)
	event_log.add_theme_stylebox_override("normal", log_style)
	status_panel.modulate = Color(1.0, 1.0, 1.0, 0.98)
	tile_info_panel.modulate = Color(1.0, 1.0, 1.0, 0.98)
	asset_panel.modulate = Color(1.0, 1.0, 1.0, 0.985)
	event_log.modulate = Color(1.0, 1.0, 1.0, 0.98)

	player_label.add_theme_font_size_override("font_size", 22)
	mode_label.add_theme_color_override("font_color", Color("#8b7b63"))
	mode_label.add_theme_font_size_override("font_size", 13)
	tile_type_badge_label.add_theme_color_override("font_color", Color.WHITE)
	tile_type_badge_label.add_theme_font_size_override("font_size", 13)
	tile_name_label.add_theme_color_override("font_color", Color("#5c4a33"))
	tile_name_label.add_theme_font_size_override("font_size", 24)
	turn_label.add_theme_color_override("font_color", Color("#74624a"))
	turn_label.add_theme_font_size_override("font_size", 17)
	action_points_label.add_theme_color_override("font_color", Color("#74624a"))
	action_points_label.add_theme_font_size_override("font_size", 17)
	cash_label.add_theme_color_override("font_color", Color("#8a5b22"))
	cash_label.add_theme_font_size_override("font_size", 18)
	assets_label.add_theme_color_override("font_color", Color("#2f7a63"))
	assets_label.add_theme_font_size_override("font_size", 18)
	finance_line_label.add_theme_color_override("font_color", Color("#8a5b22"))
	finance_line_label.add_theme_font_size_override("font_size", 14)
	risk_line_label.add_theme_font_size_override("font_size", 14)
	status_hint_label.add_theme_color_override("font_color", Color("#8b7b63"))
	status_hint_label.add_theme_font_size_override("font_size", 13)
	tile_price_label.add_theme_color_override("font_color", Color("#74624a"))
	tile_price_label.add_theme_font_size_override("font_size", 18)
	tile_owner_label.add_theme_font_size_override("font_size", 18)
	tile_hint_label.add_theme_color_override("font_color", Color("#8a6a2b"))
	tile_hint_label.add_theme_font_size_override("font_size", 17)
	asset_title_label.add_theme_color_override("font_color", Color("#5c4a33"))
	asset_title_label.add_theme_font_size_override("font_size", 24)
	asset_subtitle_label.add_theme_color_override("font_color", Color("#8d5b1e"))
	asset_subtitle_label.add_theme_font_size_override("font_size", 14)
	ranking_label.add_theme_color_override("default_color", Color("#6d5c45"))
	ranking_label.add_theme_font_size_override("normal_font_size", 15)
	property_label.add_theme_color_override("default_color", Color("#6d5c45"))
	property_label.add_theme_font_size_override("normal_font_size", 15)
	asset_hint_label.add_theme_color_override("font_color", Color("#8b7b63"))
	asset_hint_label.add_theme_font_size_override("font_size", 14)
	event_log.add_theme_color_override("default_color", Color("#6d5c45"))
	event_log.add_theme_font_size_override("normal_font_size", 14)

	dialog_title_label.add_theme_color_override("font_color", Color("#5c4a33"))
	dialog_title_label.add_theme_font_size_override("font_size", 26)
	dialog_subtitle_label.add_theme_color_override("font_color", Color("#8d5b1e"))
	dialog_subtitle_label.add_theme_font_size_override("font_size", 15)
	dialog_description_label.add_theme_color_override("font_color", Color("#6d5c45"))
	dialog_description_label.add_theme_font_size_override("font_size", 18)
	dialog_hint_label.add_theme_color_override("font_color", Color("#8b7b63"))
	dialog_hint_label.add_theme_font_size_override("font_size", 15)
	_apply_button_style(bank_button, _make_button_style(Color("#f1e3c3"), Color("#d8be8b"), Color("#7f6440"), 3), Color("#6b5a42"))

	_update_dialog_selection()

func _show_dialog() -> void:
	if dialog_tween:
		dialog_tween.kill()
	interaction_dialog.visible = true
	interaction_dialog.modulate = Color(1, 1, 1, 0)
	interaction_dialog.scale = Vector2(0.92, 0.92)
	dialog_tween = create_tween()
	dialog_tween.set_parallel(true)
	dialog_tween.tween_property(interaction_dialog, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	dialog_tween.tween_property(interaction_dialog, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _hide_dialog() -> void:
	if dialog_tween:
		dialog_tween.kill()
	if not interaction_dialog.visible:
		return
	dialog_tween = create_tween()
	dialog_tween.set_parallel(true)
	dialog_tween.tween_property(interaction_dialog, "modulate:a", 0.0, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	dialog_tween.tween_property(interaction_dialog, "scale", Vector2(0.96, 0.96), 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	dialog_tween.finished.connect(func():
		interaction_dialog.visible = false
		interaction_dialog.scale = Vector2.ONE
	)

func _make_panel_style(bg: Color, border: Color, shadow_size: int = 6) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.border_width_left = 3
	style.border_width_top = 3
	style.border_width_right = 3
	style.border_width_bottom = 3
	style.corner_radius_top_left = 20
	style.corner_radius_top_right = 20
	style.corner_radius_bottom_left = 20
	style.corner_radius_bottom_right = 20
	style.shadow_color = Color(0, 0, 0, 0.16)
	style.shadow_size = shadow_size
	style.content_margin_left = 14
	style.content_margin_top = 14
	style.content_margin_right = 14
	style.content_margin_bottom = 14
	return style

func _make_button_style(bg: Color, border: Color, shadow: Color, bottom_width: int = 4) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = bottom_width
	style.corner_radius_top_left = 14
	style.corner_radius_top_right = 14
	style.corner_radius_bottom_left = 14
	style.corner_radius_bottom_right = 14
	style.shadow_color = shadow.darkened(0.18)
	style.shadow_size = 3
	return style
