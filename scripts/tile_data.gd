extends RefCounted

const TileTypeRef = preload("res://scripts/tile_type.gd")

var grid_position: Vector2i
var tile_type: int
var owner_id: int = -1
var building_level: int = TileTypeRef.BuildingLevel.EMPTY
var base_price: int
var current_price: float
var traffic_factor: float = 1.0
var adjacent_bonus: float = 1.0
var hub_bonus: float = 1.0

func _init(pos: Vector2i = Vector2i.ZERO, type: int = TileTypeRef.Type.ROAD):
	grid_position = pos
	tile_type = type
	base_price = TileTypeRef.BASE_PRICES[type]
	current_price = base_price

func calculate_current_price() -> float:
	current_price = base_price * traffic_factor * adjacent_bonus * hub_bonus
	return current_price

func calculate_toll() -> float:
	if owner_id == -1 or building_level == TileTypeRef.BuildingLevel.EMPTY:
		return 0.0
	var base_toll = base_price * TileTypeRef.LEVEL_TOLL_RATES[building_level]
	return base_toll * traffic_factor

func can_upgrade(traffic: float) -> bool:
	if building_level == TileTypeRef.BuildingLevel.LANDMARK:
		return false
	return traffic >= TileTypeRef.LEVEL_REQUIREMENTS[building_level + 1]

func get_upgrade_cost() -> float:
	if building_level == TileTypeRef.BuildingLevel.LANDMARK:
		return 0.0
	return base_price * TileTypeRef.LEVEL_UPGRADE_COSTS[building_level + 1]

func upgrade() -> void:
	if building_level < TileTypeRef.BuildingLevel.LANDMARK:
		building_level = building_level + 1

func is_purchasable() -> bool:
	return tile_type != TileTypeRef.Type.ROAD and owner_id == -1

func get_display_name() -> String:
	var level_str = ""
	if building_level != TileTypeRef.BuildingLevel.EMPTY:
		level_str = " [Lv%d]" % building_level
	return "%s%s" % [TileTypeRef.TILE_NAMES[tile_type], level_str]
