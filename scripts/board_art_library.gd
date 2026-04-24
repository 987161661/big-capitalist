class_name BoardArtLibrary
extends RefCounted

const TileTypeRef = preload("res://scripts/tile_type.gd")

const SEARCH_ROOTS := [
	"res://resources/art",
	"res://scenes/art",
]

const TILE_TYPE_NAMES := {
	TileTypeRef.Type.BUSINESS: "business",
	TileTypeRef.Type.RESIDENTIAL: "residential",
	TileTypeRef.Type.INDUSTRIAL: "industrial",
	TileTypeRef.Type.RURAL: "rural",
	TileTypeRef.Type.ROAD: "road",
}

var _scene_cache: Dictionary = {}

func get_board_scene(scene_name: String) -> PackedScene:
	return _load_scene_from_paths([
		"board/%s.tscn" % scene_name,
	])

func get_district_scene(tile_type: int) -> PackedScene:
	var tile_name: String = TILE_TYPE_NAMES.get(tile_type, "")
	if tile_name.is_empty():
		return null
	return _load_scene_from_paths([
		"districts/%s.tscn" % tile_name,
		"tiles/%s.tscn" % tile_name,
	])

func get_building_scene(tile_type: int, building_level: int) -> PackedScene:
	var tile_name: String = TILE_TYPE_NAMES.get(tile_type, "")
	if tile_name.is_empty():
		return null
	return _load_scene_from_paths([
		"buildings/%s_lv%d.tscn" % [tile_name, building_level],
		"buildings/%s_level_%d.tscn" % [tile_name, building_level],
		"buildings/%s_default.tscn" % tile_name,
	])

func get_token_scene() -> PackedScene:
	return _load_scene_from_paths([
		"tokens/player_token.tscn",
		"tokens/default_token.tscn",
	])

func get_fx_scene(effect_name: String) -> PackedScene:
	return _load_scene_from_paths([
		"fx/%s.tscn" % effect_name,
	])

func instantiate_scene(scene: PackedScene) -> Node:
	if scene == null:
		return null
	return scene.instantiate()

func instantiate_board_scene(scene_name: String) -> Node:
	return instantiate_scene(get_board_scene(scene_name))

func instantiate_district_scene(tile_type: int) -> Node:
	return instantiate_scene(get_district_scene(tile_type))

func instantiate_building_scene(tile_type: int, building_level: int) -> Node:
	return instantiate_scene(get_building_scene(tile_type, building_level))

func instantiate_token_scene() -> Node:
	return instantiate_scene(get_token_scene())

func instantiate_fx_scene(effect_name: String) -> Node:
	return instantiate_scene(get_fx_scene(effect_name))

func _load_scene_from_paths(relative_paths: Array[String]) -> PackedScene:
	for relative_path in relative_paths:
		for root in SEARCH_ROOTS:
			var full_path: String = "%s/%s" % [root, relative_path]
			var scene: PackedScene = _load_scene(full_path)
			if scene:
				return scene
	return null

func _load_scene(path: String) -> PackedScene:
	if _scene_cache.has(path):
		return _scene_cache[path]
	if not ResourceLoader.exists(path, "PackedScene"):
		_scene_cache[path] = null
		return null
	var scene: PackedScene = load(path) as PackedScene
	_scene_cache[path] = scene
	return scene
