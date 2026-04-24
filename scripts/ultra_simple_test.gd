extends Node2D

func _ready():
	print("=== Ultra Simple Test ===")
	print("Godot version: ", Engine.get_version_info()["string"])
	print("Scene loaded successfully!")
	
	var color = Color(1.0, 0.0, 0.0)
	print("Created color: ", color)
	
	var vector = Vector2i(5, 5)
	print("Created vector: ", vector)
	
	print("\n✅ Ultra simple test passed!")
	get_tree().quit()
