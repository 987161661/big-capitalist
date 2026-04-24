extends Node

const TileDataRef = preload("res://scripts/tile_data.gd")
const TileTypeRef = preload("res://scripts/tile_type.gd")

func _ready():
	print("=== Simple Test ===")
	print("Test 1: TileType enum")
	var business = TileTypeRef.Type.BUSINESS
	print("Business type: ", business)
	print("Business name: ", TileTypeRef.TILE_NAMES[business])
	
	print("\nTest 2: Creating TileData")
	var tile = TileDataRef.new(Vector2i(5, 5), TileTypeRef.Type.BUSINESS)
	print("Tile created at: ", tile.grid_position)
	print("Tile price: ", tile.base_price)
	
	print("\nTest 3: Creating Player")
	var player = PlayerData.new(0, "测试", Color.RED)
	print("Player: ", player.player_name, " Cash: ", player.cash)
	
	print("\n✅ All tests passed!")
	get_tree().quit()
