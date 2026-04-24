class_name MapManager
extends Node2D

const PlayerDataRef = preload("res://scripts/player_data.gd")
const TileDataRef = preload("res://scripts/tile_data.gd")
const TileTypeRef = preload("res://scripts/tile_type.gd")

signal tile_selected(tile)
signal player_moved(player, from: Vector2i, to: Vector2i)

const TILE_SIZE: int = 64
const MAP_WIDTH: int = 20
const MAP_HEIGHT: int = 15

var tiles: Dictionary = {}
var tile_nodes: Dictionary = {}
var traffic_grid: Dictionary = {}
var inflation_rate: float = 1.0
var turn_count: int = 0

func _ready():
	generate_map()

func generate_map() -> void:
	for x in range(MAP_WIDTH):
		for y in range(MAP_HEIGHT):
			var pos = Vector2i(x, y)
			var tile_type = determine_tile_type(x, y)
			var tile_data = TileDataRef.new(pos, tile_type)
			tiles[pos] = tile_data

	calculate_initial_traffic()
	update_all_prices()

func determine_tile_type(x: int, y: int) -> int:
	if y == 0 or y == MAP_HEIGHT - 1 or x == 0 or x == MAP_WIDTH - 1:
		return TileTypeRef.Type.RURAL

	if _is_major_road(x, y) or _is_secondary_road(x, y):
		return TileTypeRef.Type.ROAD

	return _get_district_type(x, y)

func _is_major_road(x: int, y: int) -> bool:
	var center_x := MAP_WIDTH / 2
	var center_y := MAP_HEIGHT / 2
	return x == center_x or y == center_y

func _is_secondary_road(x: int, y: int) -> bool:
	if x <= 1 or x >= MAP_WIDTH - 2 or y <= 1 or y >= MAP_HEIGHT - 2:
		return false
	var vertical_branch := x == 5 or x == MAP_WIDTH - 6
	var horizontal_branch := y == 4 or y == MAP_HEIGHT - 5
	return vertical_branch or horizontal_branch

func _get_district_type(x: int, y: int) -> int:
	var center_x := MAP_WIDTH / 2
	var center_y := MAP_HEIGHT / 2

	if x <= 2 or x >= MAP_WIDTH - 3 or y <= 2 or y >= MAP_HEIGHT - 3:
		return TileTypeRef.Type.RURAL

	if x < center_x and y < center_y:
		return TileTypeRef.Type.INDUSTRIAL if (x + y) % 3 == 0 else TileTypeRef.Type.RESIDENTIAL

	if x > center_x and y < center_y:
		return TileTypeRef.Type.RESIDENTIAL

	if x < center_x and y > center_y:
		return TileTypeRef.Type.BUSINESS

	if x > center_x and y > center_y:
		return TileTypeRef.Type.BUSINESS if (x + y) % 2 == 0 else TileTypeRef.Type.RESIDENTIAL

	return TileTypeRef.Type.RESIDENTIAL

func calculate_initial_traffic() -> void:
	for pos in tiles.keys():
		var tile = tiles[pos]
		if tile.tile_type == TileTypeRef.Type.ROAD:
			traffic_grid[pos] = 0.1
		elif tile.tile_type == TileTypeRef.Type.RESIDENTIAL:
			traffic_grid[pos] = 0.3
		elif tile.tile_type == TileTypeRef.Type.BUSINESS:
			traffic_grid[pos] = 0.5
		elif tile.tile_type == TileTypeRef.Type.INDUSTRIAL:
			traffic_grid[pos] = 0.4
		else:
			traffic_grid[pos] = 0.2
		
		tile.traffic_factor = traffic_grid[pos]

func update_traffic() -> void:
	var residential_tiles: Array[Vector2i] = []
	for pos in tiles.keys():
		if tiles[pos].tile_type == TileTypeRef.Type.RESIDENTIAL:
			residential_tiles.append(pos)
	
	for pos in tiles.keys():
		var tile = tiles[pos]
		if tile.tile_type == TileTypeRef.Type.ROAD:
			traffic_grid[pos] = 0.1
			continue
		
		var nearby_residential = 0
		for residential_pos in residential_tiles:
			var distance = pos.distance_to(residential_pos)
			if distance <= 3:
				nearby_residential += 1
		
		var base_traffic = traffic_grid[pos]
		var residential_bonus = nearby_residential * 0.1
		
		if tile.tile_type == TileTypeRef.Type.BUSINESS:
			traffic_grid[pos] = mini(0.9, base_traffic * (1.0 + residential_bonus))
		elif tile.tile_type == TileTypeRef.Type.INDUSTRIAL:
			traffic_grid[pos] = mini(0.8, base_traffic * (1.0 + residential_bonus * 0.5))
		elif tile.tile_type == TileTypeRef.Type.RESIDENTIAL:
			traffic_grid[pos] = mini(0.7, base_traffic * (1.0 + residential_bonus * 0.3))
		else:
			traffic_grid[pos] = mini(0.5, base_traffic * (1.0 + residential_bonus * 0.2))
		
		tile.traffic_factor = traffic_grid[pos]

func calculate_adjacent_bonus(tile) -> float:
	var bonus = 1.0
	var neighbors = get_neighbor_positions(tile.grid_position)
	
	for neighbor_pos in neighbors:
		if tiles.has(neighbor_pos):
			var neighbor = tiles[neighbor_pos]
			if neighbor.owner_id != -1:
				if neighbor.tile_type == TileTypeRef.Type.BUSINESS:
					bonus += 0.15
				elif neighbor.tile_type == TileTypeRef.Type.RESIDENTIAL:
					bonus += 0.10
				elif neighbor.tile_type == TileTypeRef.Type.INDUSTRIAL and tile.tile_type == TileTypeRef.Type.BUSINESS:
					bonus -= 0.05
	
	return bonus

func calculate_hub_bonus(tile) -> float:
	var center_x = MAP_WIDTH / 2
	var center_y = MAP_HEIGHT / 2
	var dist_to_center = tile.grid_position.distance_to(Vector2i(center_x, center_y))
	
	if dist_to_center <= 2:
		return 1.30
	elif dist_to_center <= 4:
		return 1.20
	else:
		return 1.0

func update_all_prices() -> void:
	for pos in tiles.keys():
		var tile = tiles[pos]
		tile.adjacent_bonus = calculate_adjacent_bonus(tile)
		tile.hub_bonus = calculate_hub_bonus(tile)
		tile.calculate_current_price()
		tile.current_price *= inflation_rate

func apply_inflation() -> void:
	turn_count += 1
	if turn_count % 15 == 0:
		var inflation = randf_range(0.10, 0.20)
		inflation_rate *= (1.0 + inflation)
		update_all_prices()
		print("通货膨胀！当前通胀率: %.1f%%" % ((inflation_rate - 1.0) * 100))

func get_tile(pos: Vector2i):
	return tiles.get(pos)

func get_neighbor_positions(pos: Vector2i) -> Array[Vector2i]:
	var neighbors: Array[Vector2i] = []
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			if dx == 0 and dy == 0:
				continue
			var neighbor_pos = Vector2i(pos.x + dx, pos.y + dy)
			if tiles.has(neighbor_pos):
				neighbors.append(neighbor_pos)
	return neighbors

func can_move_to(pos: Vector2i, player) -> bool:
	if not tiles.has(pos):
		return false
	
	var tile = tiles[pos]
	var cost = TileTypeRef.ACTION_COSTS[tile.tile_type]
	return player.spend_action_points(cost)

func get_movement_cost(from: Vector2i, to: Vector2i) -> float:
	if not tiles.has(to):
		return INF
	return TileTypeRef.ACTION_COSTS[tiles[to].tile_type]

func get_random_empty_business_tile():
	var business_tiles: Array = []
	for tile in tiles.values():
		if tile.tile_type == TileTypeRef.Type.BUSINESS and tile.owner_id == -1:
			business_tiles.append(tile)
	
	if business_tiles.size() > 0:
		return business_tiles[randi() % business_tiles.size()]
	return null

func get_random_question_tile():
	var question_tiles: Array = []
	for tile in tiles.values():
		if tile.tile_type != TileTypeRef.Type.ROAD and randf() < 0.05:
			question_tiles.append(tile)
	
	if question_tiles.size() > 0:
		return question_tiles[randi() % question_tiles.size()]
	return null
