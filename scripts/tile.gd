class_name Tile
extends Control

const TileTypeRef = preload("res://scripts/tile_type.gd")

var tile_data = null

@onready var color_rect: ColorRect = $ColorRect
@onready var name_label: Label = $NameLabel
@onready var owner_indicator: ColorRect = $OwnerIndicator

func setup(data) -> void:
	tile_data = data
	update_display()

func update_display() -> void:
	if not tile_data:
		return
	
	color_rect.color = TileTypeRef.TILE_COLORS[tile_data.tile_type]
	
	if tile_data.building_level != TileTypeRef.BuildingLevel.EMPTY:
		color_rect.color = color_rect.color.lightened(0.2 * (tile_data.building_level - 1))
	
	name_label.text = tile_data.get_display_name()
	name_label.visible = false
	
	if tile_data.owner_id != -1:
		var game_manager = get_tree().current_scene
		if game_manager:
			var owner = game_manager.get_player_by_id(tile_data.owner_id)
			if owner:
				owner_indicator.color = owner.color
				owner_indicator.visible = true
	else:
		owner_indicator.visible = false

func _gui_input(event: InputEvent):
	if event is InputEventMouseMotion:
		name_label.visible = true
	elif event is InputEventMouseButton and not event.pressed:
		name_label.visible = false

func _process(_delta):
	if tile_data and owner_indicator.visible:
		var game_manager = get_tree().current_scene
		if game_manager:
			var owner = game_manager.get_player_by_id(tile_data.owner_id)
			if owner and owner.is_bankrupt:
				owner_indicator.visible = false
