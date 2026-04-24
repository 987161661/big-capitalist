class_name GameManager
extends Node

const GlobalsRef = preload("res://scripts/autoload.gd")
const MapManagerRef = preload("res://scripts/map_manager.gd")
const PlayerDataRef = preload("res://scripts/player_data.gd")
const TileTypeRef = preload("res://scripts/tile_type.gd")

signal turn_changed(current_player, turn_number: int)
signal player_bankrupt(player)
signal game_over(winner)
signal tile_purchased(tile, player)
signal tile_upgraded(tile, player)
signal rent_paid(tile, from_player, to_player)
signal player_moved(player, from_pos: Vector2i, to_pos: Vector2i)
signal log_added(message: String)

@onready var map_display = $CanvasLayer/GameView/MapDisplay
@onready var ui_controller = $CanvasLayer/UIController

var map_manager = null
var players: Array = []
var current_player_index: int = 0
var turn_number: int = 1
var is_game_over: bool = false
var event_log: Array[String] = []
var is_processing_ai_turn: bool = false

const MAX_PLAYERS = 4
const MIN_PLAYERS = 2

func _ready():
	map_manager = MapManagerRef.new()
	add_child(map_manager)
	setup_players(_get_configured_player_count())
	_initialize_scene()

func _get_configured_player_count() -> int:
	var globals = get_node_or_null("/root/Globals")
	if globals and globals is GlobalsRef:
		return clampi(globals.selected_player_count, MIN_PLAYERS, MAX_PLAYERS)
	return MIN_PLAYERS

func _initialize_scene() -> void:
	if ui_controller:
		ui_controller.setup(self)
	if map_display:
		map_display.setup(map_manager)
	for message in event_log:
		emit_signal("log_added", message)
	add_log("游戏初始化完成！")

func setup_players(player_count: int) -> void:
	if player_count < MIN_PLAYERS or player_count > MAX_PLAYERS:
		push_error("玩家数量必须在 %d 到 %d 之间" % [MIN_PLAYERS, MAX_PLAYERS])
		return
	
	players.clear()
	var colors = [
		Color("#FF6B6B"),
		Color("#4ECDC4"),
		Color("#FFE66D"),
		Color("#95E1D3")
	]
	var names: Array[String] = ["玩家1", "玩家2", "玩家3", "玩家4"]
	var globals: Node = get_node_or_null("/root/Globals")
	var single_player_mode: bool = globals != null and globals is GlobalsRef and globals.is_single_player_mode()
	
	for i in range(player_count):
		var player = PlayerDataRef.new(i, names[i], colors[i])
		if single_player_mode and i > 0:
			player.player_name = "AI %d" % i
			player.is_ai = true
		players.append(player)
	
	var start_pos = Vector2i(map_manager.MAP_WIDTH / 2, map_manager.MAP_HEIGHT / 2)
	for player in players:
		player.position = start_pos
	
	add_log("游戏开始！%d 名玩家加入游戏" % player_count)
	if single_player_mode:
		add_log("已进入单人标准局，AI 对手已接管其余席位")
	emit_signal("turn_changed", get_current_player(), turn_number)

func get_current_player():
	if current_player_index < players.size():
		return players[current_player_index]
	return null

func move_player(direction: Vector2i) -> bool:
	if is_game_over:
		return false
	
	var player = get_current_player()
	if not player:
		return false
	
	var new_pos = player.position + direction
	if not map_manager.tiles.has(new_pos):
		return false
	
	var cost = map_manager.get_movement_cost(player.position, new_pos)
	if not player.spend_action_points(cost):
		add_log("%s 行动点不足" % player.player_name)
		return false
	
	var old_pos = player.position
	player.position = new_pos
	
	var tile = map_manager.get_tile(new_pos)
	if tile and tile.owner_id != -1 and tile.owner_id != player.player_id:
		handle_tile_interaction(player, tile)
	
	add_log("%s 移动到 %s，剩余行动点: %.1f" % [player.player_name, tile.get_display_name(), player.action_points])
	emit_signal("player_moved", player, old_pos, new_pos)
	return true

func handle_tile_interaction(player, tile) -> void:
	if tile.owner_id == -1 or tile.owner_id == player.player_id:
		return
	
	var toll = tile.calculate_toll()
	if toll > 0:
		var owner = get_player_by_id(tile.owner_id)
		if owner and not owner.is_bankrupt:
			if player.can_afford(int(toll)):
				player.spend_cash(int(toll))
				owner.earn_cash(int(toll))
				add_log("%s 支付过路费 G%d 给 %s" % [player.player_name, int(toll), owner.player_name])
				emit_signal("rent_paid", tile, player, owner)
			else:
				add_log("%s 无法支付过路费！" % player.player_name)
				check_bankruptcy(player)

func purchase_tile(player) -> bool:
	var tile = map_manager.get_tile(player.position)
	if not tile:
		return false
	
	if not tile.is_purchasable():
		add_log("该地格不可购买")
		return false
	
	var price = int(tile.current_price)
	if not player.can_afford(price):
		add_log("%s 金币不足，无法购买" % player.player_name)
		return false
	
	player.spend_cash(price)
	tile.owner_id = player.player_id
	player.add_property(tile)
	add_log("%s 购买了 %s，花费 G%d" % [player.player_name, tile.get_display_name(), price])
	emit_signal("tile_purchased", tile, player)
	return true

func upgrade_tile(player) -> bool:
	var tile = map_manager.get_tile(player.position)
	if not tile:
		return false
	
	if tile.owner_id != player.player_id:
		add_log("这不是你的地皮")
		return false
	
	if not tile.can_upgrade(tile.traffic_factor):
		add_log("人流量不足，无法升级")
		return false
	
	var cost = int(tile.get_upgrade_cost())
	if not player.can_afford(cost):
		add_log("%s 金币不足，无法升级" % player.player_name)
		return false
	
	player.spend_cash(cost)
	tile.upgrade()
	add_log("%s 升级了 %s 到 Lv%d，花费 G%d" % [player.player_name, tile.get_display_name(), tile.building_level, cost])
	emit_signal("tile_upgraded", tile, player)
	return true

func end_turn() -> void:
	if is_game_over:
		return
	
	var player = get_current_player()
	if not player:
		return
	player.calculate_interest()
	add_log("%s 回合结束" % player.player_name)
	
	check_bankruptcy(player)
	if player.is_bankrupt:
		handle_player_bankruptcy(player)
	
	if is_game_over:
		return
	
	map_manager.apply_inflation()
	map_manager.update_traffic()
	map_manager.update_all_prices()
	
	current_player_index = (current_player_index + 1) % players.size()
	
	if current_player_index == 0:
		turn_number += 1
	
	var next_player = get_current_player()
	while next_player.is_bankrupt:
		current_player_index = (current_player_index + 1) % players.size()
		if current_player_index == 0:
			turn_number += 1
		next_player = get_current_player()
	
	next_player.reset_turn()
	add_log("轮到 %s，行动点已重置" % next_player.player_name)
	emit_signal("turn_changed", next_player, turn_number)
	if next_player.is_ai:
		call_deferred("_run_ai_turn")

func check_bankruptcy(player) -> bool:
	if player.check_bankruptcy():
		player.is_bankrupt = true
		return true
	return false

func handle_player_bankruptcy(player) -> void:
	add_log("%s 破产了！" % player.player_name)
	emit_signal("player_bankrupt", player)
	
	for tile in player.properties:
		tile.owner_id = -1
		tile.building_level = TileTypeRef.BuildingLevel.EMPTY
	player.properties.clear()
	
	var active_players = players.filter(func(p): return not p.is_bankrupt)
	if active_players.size() <= 1:
		is_game_over = true
		var winner = active_players[0]
		add_log("游戏结束！%s 获胜！" % winner.player_name)
		emit_signal("game_over", winner)

func get_player_by_id(id: int):
	for player in players:
		if player.player_id == id:
			return player
	return null

func add_log(message: String) -> void:
	event_log.append(message)
	if event_log.size() > 100:
		event_log.pop_front()
	print(message)
	emit_signal("log_added", message)

func get_active_players() -> Array:
	return players.filter(func(p): return not p.is_bankrupt)

func get_player_rankings() -> Array:
	var sorted_players = players.filter(func(p): return not p.is_bankrupt)
	sorted_players.sort_custom(func(a, b): return a.get_total_assets() > b.get_total_assets())
	return sorted_players

func get_mode_display_name() -> String:
	var globals = get_node_or_null("/root/Globals")
	if globals and globals is GlobalsRef:
		return globals.get_mode_display_name()
	return "本地热座"

func get_next_interest_due(player) -> int:
	if not player:
		return 0
	return player.get_next_loan_interest() - player.get_next_deposit_interest()

func get_max_threat_toll(player) -> int:
	if not player:
		return 0
	var max_toll := 0
	for tile in map_manager.tiles.values():
		if tile.owner_id != -1 and tile.owner_id != player.player_id:
			max_toll = maxi(max_toll, int(tile.calculate_toll()))
	return max_toll

func get_risk_summary(player) -> Dictionary:
	if not player:
		return {
			"level": "安全",
			"color": Color("#2f9d61"),
			"message": "暂无风险"
		}

	var next_interest: int = player.get_next_loan_interest()
	var max_toll: int = get_max_threat_toll(player)
	var after_interest_cash: int = player.cash - next_interest
	var after_shock_cash: int = player.cash - next_interest - max_toll
	var level: String = "安全"
	var color: Color = Color("#2f9d61")
	var message: String = "现金链稳定，可继续扩张。"

	if player.loan > 0 and after_shock_cash < 0:
		level = "危险"
		color = Color("#c45151")
		message = "若吃到高额过路费，可能直接断裂现金链。"
	elif player.loan > 0 and after_interest_cash < max_toll:
		level = "紧张"
		color = Color("#d68a1f")
		message = "利息后缓冲偏薄，建议先保留现金。"
	elif player.cash < max_toll:
		level = "警戒"
		color = Color("#c9871e")
		message = "当前现金扛不住场上最高收费。"

	return {
		"level": level,
		"color": color,
		"message": message,
		"next_interest": next_interest,
		"max_toll": max_toll,
		"after_interest_cash": after_interest_cash,
		"after_shock_cash": after_shock_cash,
	}

func _run_ai_turn() -> void:
	if is_processing_ai_turn or is_game_over:
		return
	var ai_player = get_current_player()
	if not ai_player or not ai_player.is_ai or ai_player.is_bankrupt:
		return

	is_processing_ai_turn = true
	add_log("%s 开始评估本回合行动" % ai_player.player_name)

	var action_taken: bool = false
	var safety_cash: int = get_max_threat_toll(ai_player) + ai_player.get_next_loan_interest() + 300

	for _step in range(4):
		var current_tile = map_manager.get_tile(ai_player.position)
		if current_tile and current_tile.is_purchasable() and ai_player.cash - int(current_tile.current_price) >= safety_cash:
			action_taken = purchase_tile(ai_player) or action_taken
			break
		if current_tile and current_tile.owner_id == ai_player.player_id and current_tile.can_upgrade(current_tile.traffic_factor):
			var upgrade_cost: int = int(current_tile.get_upgrade_cost())
			if ai_player.cash - upgrade_cost >= safety_cash / 2:
				action_taken = upgrade_tile(ai_player) or action_taken
				break
		if ai_player.action_points < 0.5:
			break
		var direction: Vector2i = _choose_ai_direction(ai_player)
		if direction == Vector2i.ZERO or not move_player(direction):
			break
		action_taken = true

	var tile_after_move = map_manager.get_tile(ai_player.position)
	if tile_after_move and tile_after_move.is_purchasable() and ai_player.can_afford(int(tile_after_move.current_price)):
		if ai_player.cash - int(tile_after_move.current_price) >= safety_cash / 2:
			action_taken = purchase_tile(ai_player) or action_taken

	if not action_taken:
		add_log("%s 选择保守收缩，结束回合" % ai_player.player_name)
	end_turn()
	is_processing_ai_turn = false

func _choose_ai_direction(player) -> Vector2i:
	var directions := [
		Vector2i(0, -1),
		Vector2i(1, 0),
		Vector2i(0, 1),
		Vector2i(-1, 0),
	]
	var best_direction := Vector2i.ZERO
	var best_score := -INF
	for direction in directions:
		var target_pos = player.position + direction
		if not map_manager.tiles.has(target_pos):
			continue
		var cost: float = map_manager.get_movement_cost(player.position, target_pos)
		if cost > player.action_points:
			continue
		var score: float = _score_ai_tile(map_manager.get_tile(target_pos), player)
		if score > best_score:
			best_score = score
			best_direction = direction
	return best_direction

func _score_ai_tile(tile, player) -> float:
	if tile == null:
		return -INF
	var score: float = tile.current_price * 0.01
	if tile.owner_id == -1 and tile.tile_type != TileTypeRef.Type.ROAD:
		score += 35.0 + tile.traffic_factor * 25.0
	if tile.owner_id == player.player_id:
		score += 18.0
		if tile.can_upgrade(tile.traffic_factor):
			score += 24.0
	elif tile.owner_id != -1:
		score -= float(tile.calculate_toll()) * 0.03
	if tile.tile_type == TileTypeRef.Type.ROAD:
		score -= 6.0
	return score
