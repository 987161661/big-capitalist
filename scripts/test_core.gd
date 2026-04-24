extends Node

const MapManagerRef = preload("res://scripts/map_manager.gd")
const PlayerDataRef = preload("res://scripts/player_data.gd")
const TileDataRef = preload("res://scripts/tile_data.gd")
const TileTypeRef = preload("res://scripts/tile_type.gd")

func _ready():
	print("=== Big Investor Core System Test ===")
	test_tile_system()
	test_player_system()
	test_map_system()
	test_economy_system()
	print("\n✅ All core systems tested!")
	get_tree().quit()

func test_tile_system():
	print("\n--- Testing Tile System ---")
	
	var business_tile = TileDataRef.new(Vector2i(5, 5), TileTypeRef.Type.BUSINESS)
	print("Business tile base price: G%d" % business_tile.base_price)
	print("Business tile toll (Lv1): G%d" % int(business_tile.calculate_toll()))
	
	business_tile.upgrade()
	print("After upgrade to Lv2:")
	print("  Toll: G%d" % int(business_tile.calculate_toll()))
	print("  Can upgrade: %s" % business_tile.can_upgrade(0.6))
	
	business_tile.upgrade()
	business_tile.upgrade()
	print("After upgrade to Lv4:")
	print("  Toll: G%d" % int(business_tile.calculate_toll()))
	print("  Can upgrade: %s" % business_tile.can_upgrade(0.9))

func test_player_system():
	print("\n--- Testing Player System ---")
	
	var player = PlayerDataRef.new(0, "TestPlayer", Color.RED)
	print("Initial cash: G%d" % player.cash)
	print("Initial assets: G%d" % player.get_total_assets())
	
	player.earn_cash(5000)
	print("After earning G5000: G%d" % player.cash)
	
	player.deposit_money(3000)
	print("After depositing G3000:")
	print("  Cash: G%d" % player.cash)
	print("  Deposit: G%d" % player.deposit)
	
	player.take_loan(2000)
	print("After taking loan G2000:")
	print("  Cash: G%d" % player.cash)
	print("  Loan: G%d" % player.loan)
	print("  Total assets: G%d" % player.get_total_assets())

func test_map_system():
	print("\n--- Testing Map System ---")
	
	var map = MapManagerRef.new()
	add_child(map)
	
	print("Map generated with %d tiles" % map.tiles.size())
	
	var center_tile = map.get_tile(Vector2i(10, 7))
	if center_tile:
		print("Center tile type: %s" % TileTypeRef.TILE_NAMES[center_tile.tile_type])
		print("Base price: G%d" % center_tile.base_price)
		print("Current price: G%d" % int(center_tile.current_price))
	
	var business_tile = map.get_random_empty_business_tile()
	if business_tile:
		print("Found business tile at %s" % business_tile.grid_position)
	
	map.queue_free()

func test_economy_system():
	print("\n--- Testing Economy System ---")
	
	var map = MapManagerRef.new()
	add_child(map)
	
	print("Initial inflation rate: %.2f" % map.inflation_rate)
	
	map.apply_inflation()
	print("After inflation cycle: %.2f" % map.inflation_rate)
	
	for i in range(15):
		map.apply_inflation()
	
	print("After 16 inflation cycles: %.2f" % map.inflation_rate)
	
	map.queue_free()
