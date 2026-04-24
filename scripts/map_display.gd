class_name MapDisplay
extends Control

const BoardArtLibraryRef = preload("res://scripts/board_art_library.gd")
const TileTypeRef = preload("res://scripts/tile_type.gd")
const TILE_WORLD_SIZE := 1.9
const TILE_HEIGHT := 0.22
const TOKEN_HEIGHT := 0.55
const DEFAULT_VIEWPORT_SIZE := Vector2i(1280, 720)
const CAMERA_BASE_OFFSET := Vector3(0.0, 22.0, 20.0)
const CAMERA_BASE_ROTATION := Vector3(-52.0, 45.0, 0.0)
const CAMERA_MIN_SIZE := 11.0
const CAMERA_MAX_SIZE := 23.0
const CAMERA_LOOK_AT_HEIGHT := 1.0

var map_manager = null
var game_manager = null
var tile_nodes: Dictionary = {}
var player_tokens: Dictionary = {}
var moving_token_ids: Dictionary = {}
var board_art_library := BoardArtLibraryRef.new()

var viewport_container: SubViewportContainer
var viewport_3d: SubViewport
var world_root: Node3D
var board_root: Node3D
var token_root: Node3D
var current_tile_highlight: MeshInstance3D
var board_camera: Camera3D
var is_dragging_camera: bool = false
var last_mouse_position: Vector2 = Vector2.ZERO

func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_PASS
	resized.connect(_update_viewport_size)
	set_process_input(true)

func setup(mgr) -> void:
	map_manager = mgr
	game_manager = get_tree().current_scene
	if board_art_library == null:
		board_art_library = BoardArtLibraryRef.new()
	_clear_map_display()
	_build_3d_view()
	_generate_board()
	_setup_players()
	if game_manager and not game_manager.player_moved.is_connected(_on_player_moved):
		game_manager.player_moved.connect(_on_player_moved)
	_update_current_tile_highlight()
	_update_camera()
	_update_viewport_size()
	_refresh_viewport_visibility()
	_debug_view_state()
	call_deferred("grab_focus")

func _debug_view_state() -> void:
	print("[MapDisplay] viewport_container=", viewport_container != null, " visible=", viewport_container.visible if viewport_container else false)
	print("[MapDisplay] viewport_size=", viewport_3d.size if viewport_3d else Vector2i.ZERO, " own_world_3d=", viewport_3d.own_world_3d if viewport_3d else false)
	print("[MapDisplay] world_root=", world_root != null, " board_root_children=", board_root.get_child_count() if board_root else -1, " tile_nodes=", tile_nodes.size())
	print("[MapDisplay] camera=", board_camera != null, " current=", board_camera.current if board_camera else false, " pos=", board_camera.position if board_camera else Vector3.ZERO)

func _refresh_viewport_visibility() -> void:
	if viewport_container and is_instance_valid(viewport_container):
		viewport_container.show()

func _clear_map_display() -> void:
	for child in get_children():
		child.queue_free()
	tile_nodes.clear()
	player_tokens.clear()
	moving_token_ids.clear()
	viewport_container = null
	viewport_3d = null
	world_root = null
	board_root = null
	token_root = null
	current_tile_highlight = null
	board_camera = null
	is_dragging_camera = false

func _build_3d_view() -> void:
	viewport_container = SubViewportContainer.new()
	viewport_container.name = "ViewportContainer"
	viewport_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	viewport_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewport_container.size = size if size.x > 64 and size.y > 64 else DEFAULT_VIEWPORT_SIZE
	viewport_container.stretch = true
	add_child(viewport_container)

	viewport_3d = SubViewport.new()
	viewport_3d.name = "Viewport3D"
	viewport_3d.disable_3d = false
	viewport_3d.own_world_3d = true
	viewport_3d.transparent_bg = false
	viewport_3d.handle_input_locally = false
	viewport_3d.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport_3d.size = viewport_container.size
	viewport_container.add_child(viewport_3d)

	world_root = Node3D.new()
	world_root.name = "WorldRoot"
	viewport_3d.add_child(world_root)

	var environment := WorldEnvironment.new()
	var env_resource := Environment.new()
	env_resource.background_mode = Environment.BG_COLOR
	env_resource.background_color = Color("#9ddcff")
	env_resource.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env_resource.ambient_light_color = Color("#fff2d2")
	env_resource.ambient_light_energy = 1.25
	env_resource.fog_enabled = true
	env_resource.fog_light_color = Color("#fff8ea")
	env_resource.fog_light_energy = 0.3
	env_resource.fog_sky_affect = 0.2
	environment.environment = env_resource
	world_root.add_child(environment)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
	sun.light_energy = 1.8
	sun.shadow_enabled = true
	world_root.add_child(sun)

	var fill_light := OmniLight3D.new()
	fill_light.name = "FillLight"
	fill_light.position = Vector3(0.0, 8.0, 0.0)
	fill_light.light_color = Color("#ffd991")
	fill_light.light_energy = 0.55
	fill_light.omni_range = 48.0
	world_root.add_child(fill_light)

	board_camera = Camera3D.new()
	board_camera.name = "BoardCamera"
	board_camera.current = true
	board_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	board_camera.size = 16.5
	board_camera.near = 0.1
	board_camera.far = 500.0
	board_camera.position = CAMERA_BASE_OFFSET
	board_camera.rotation_degrees = CAMERA_BASE_ROTATION
	world_root.add_child(board_camera)

	board_root = Node3D.new()
	board_root.name = "BoardRoot"
	world_root.add_child(board_root)

	token_root = Node3D.new()
	token_root.name = "TokenRoot"
	world_root.add_child(token_root)

	_create_board_base()
	current_tile_highlight = _create_highlight_mesh()
	board_root.add_child(current_tile_highlight)

func _create_board_base() -> void:
	if not map_manager:
		return

	var board_width: float = map_manager.MAP_WIDTH * TILE_WORLD_SIZE + 4.0
	var board_depth: float = map_manager.MAP_HEIGHT * TILE_WORLD_SIZE + 4.0

	var table := MeshInstance3D.new()
	var table_mesh := BoxMesh.new()
	table_mesh.size = Vector3(board_width, 0.6, board_depth)
	table.mesh = table_mesh
	table.position = Vector3(0.0, -0.4, 0.0)
	table.material_override = _create_material(Color("#f2d89b"), 0.95)
	board_root.add_child(table)

	var felt := MeshInstance3D.new()
	var felt_mesh := BoxMesh.new()
	felt_mesh.size = Vector3(board_width - 1.2, 0.08, board_depth - 1.2)
	felt.mesh = felt_mesh
	felt.position = Vector3(0.0, -0.01, 0.0)
	felt.material_override = _create_material(Color("#e0f1c7"), 0.98)
	board_root.add_child(felt)

	var trim_ring := MeshInstance3D.new()
	var trim_mesh := BoxMesh.new()
	trim_mesh.size = Vector3(board_width - 0.35, 0.16, board_depth - 0.35)
	trim_ring.mesh = trim_mesh
	trim_ring.position = Vector3(0.0, -0.08, 0.0)
	trim_ring.material_override = _create_material(Color("#d8b778"), 0.85)
	board_root.add_child(trim_ring)

	var centerpiece_scene = board_art_library.instantiate_board_scene("centerpiece") if board_art_library else null
	if centerpiece_scene:
		centerpiece_scene.position = Vector3(0.0, 0.0, 0.0)
		_apply_palette_to_scene(centerpiece_scene, [
			Color("#fff0cf"),
			Color("#79d9ff"),
			Color("#ffd86b"),
			Color("#8ecbff"),
		], 0.78)
		board_root.add_child(centerpiece_scene)
		return

	var center_plaza := MeshInstance3D.new()
	var plaza_mesh := CylinderMesh.new()
	plaza_mesh.top_radius = 4.0
	plaza_mesh.bottom_radius = 4.4
	plaza_mesh.height = 0.2
	center_plaza.mesh = plaza_mesh
	center_plaza.position = Vector3(0.0, 0.02, 0.0)
	center_plaza.material_override = _create_material(Color("#fff0cf"), 1.0)
	board_root.add_child(center_plaza)

	var fountain := MeshInstance3D.new()
	var fountain_mesh := CylinderMesh.new()
	fountain_mesh.top_radius = 1.0
	fountain_mesh.bottom_radius = 1.3
	fountain_mesh.height = 0.8
	fountain.mesh = fountain_mesh
	fountain.position = Vector3(0.0, 0.45, 0.0)
	fountain.material_override = _create_material(Color("#79d9ff"), 0.9)
	board_root.add_child(fountain)

func _create_highlight_mesh() -> MeshInstance3D:
	var highlight := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.9
	mesh.bottom_radius = 1.0
	mesh.height = 0.06
	highlight.mesh = mesh
	highlight.position = Vector3(0.0, 0.18, 0.0)
	highlight.material_override = _create_transparent_material(Color("#fff27a"), 0.65)
	return highlight

func _generate_board() -> void:
	if not map_manager:
		return

	for pos in map_manager.tiles.keys():
		var tile_data = map_manager.tiles[pos]
		var tile_root := _create_tile_visual(tile_data)
		tile_root.position = _grid_to_world(pos)
		board_root.add_child(tile_root)
		tile_nodes[pos] = {
			"root": tile_root,
			"tile": tile_data,
			"base": tile_root.get_node("Base"),
			"trim": tile_root.get_node("Trim"),
			"plot_pad": tile_root.get_node_or_null("PlotPad"),
			"owner_marker": tile_root.get_node("OwnerMarker"),
			"status_beacon": tile_root.get_node("StatusBeacon"),
			"building_root": tile_root.get_node("BuildingRoot"),
			"last_owner": tile_data.owner_id,
			"last_level": tile_data.building_level,
		}
		_refresh_tile_visual(tile_nodes[pos])

func _create_tile_visual(tile_data) -> Node3D:
	var tile_root := Node3D.new()
	tile_root.name = "Tile_%s_%s" % [tile_data.grid_position.x, tile_data.grid_position.y]

	var shadow := MeshInstance3D.new()
	var shadow_mesh := CylinderMesh.new()
	shadow_mesh.top_radius = 1.0
	shadow_mesh.bottom_radius = 1.1
	shadow_mesh.height = 0.02
	shadow.mesh = shadow_mesh
	shadow.position = Vector3(0.0, -0.01, 0.0)
	var shadow_color := Color("#7c684d")
	shadow.material_override = _create_transparent_material(shadow_color, 0.35)
	tile_root.add_child(shadow)

	var base := MeshInstance3D.new()
	base.name = "Base"
	var base_mesh := BoxMesh.new()
	base_mesh.size = Vector3(TILE_WORLD_SIZE * 0.92, TILE_HEIGHT, TILE_WORLD_SIZE * 0.92)
	base.mesh = base_mesh
	base.position = Vector3(0.0, TILE_HEIGHT * 0.5, 0.0)
	base.material_override = _create_material(_get_tile_color(tile_data.tile_type), 0.95)
	tile_root.add_child(base)

	var trim := MeshInstance3D.new()
	trim.name = "Trim"
	var trim_mesh := BoxMesh.new()
	trim_mesh.size = Vector3(TILE_WORLD_SIZE * 1.0, 0.05, TILE_WORLD_SIZE * 1.0)
	trim.mesh = trim_mesh
	trim.position = Vector3(0.0, 0.02, 0.0)
	trim.material_override = _create_material(_get_trim_color(tile_data.tile_type), 1.0)
	tile_root.add_child(trim)

	if tile_data.tile_type == TileTypeRef.Type.ROAD:
		_add_road_details(tile_root, tile_data.grid_position)
	else:
		_add_plot_pad(tile_root, tile_data.tile_type)
		_add_district_prop(tile_root, tile_data.tile_type)
	_add_tile_type_marker(tile_root, tile_data.tile_type)

	var owner_marker := MeshInstance3D.new()
	owner_marker.name = "OwnerMarker"
	var owner_mesh := CylinderMesh.new()
	owner_mesh.top_radius = 0.28
	owner_mesh.bottom_radius = 0.32
	owner_mesh.height = 0.1
	owner_marker.mesh = owner_mesh
	owner_marker.position = Vector3(0.0, 0.22, 0.0)
	owner_marker.visible = false
	tile_root.add_child(owner_marker)

	var status_beacon := MeshInstance3D.new()
	status_beacon.name = "StatusBeacon"
	var beacon_mesh := CylinderMesh.new()
	beacon_mesh.top_radius = 0.16
	beacon_mesh.bottom_radius = 0.2
	beacon_mesh.height = 0.45
	status_beacon.mesh = beacon_mesh
	status_beacon.position = Vector3(0.54, 0.34, -0.52)
	status_beacon.visible = false
	tile_root.add_child(status_beacon)

	var building_root := Node3D.new()
	building_root.name = "BuildingRoot"
	building_root.position = Vector3(0.0, 0.22, 0.0)
	tile_root.add_child(building_root)

	return tile_root

func _add_road_details(tile_root: Node3D, grid_position: Vector2i) -> void:
	var connections := _get_road_connections(grid_position)
	var north: bool = connections["north"]
	var south: bool = connections["south"]
	var west: bool = connections["west"]
	var east: bool = connections["east"]
	var vertical := north or south
	var horizontal := west or east

	_add_sidewalk(tile_root, Vector3(0.0, 0.13, -0.74), Vector3(1.55, 0.04, 0.2))
	_add_sidewalk(tile_root, Vector3(0.0, 0.13, 0.74), Vector3(1.55, 0.04, 0.2))
	_add_sidewalk(tile_root, Vector3(-0.74, 0.13, 0.0), Vector3(0.2, 0.04, 1.55))
	_add_sidewalk(tile_root, Vector3(0.74, 0.13, 0.0), Vector3(0.2, 0.04, 1.55))

	if vertical:
		_add_lane_mark(tile_root, Vector3(0.0, 0.131, 0.0), Vector3(0.14, 0.02, 1.15))
	if horizontal:
		_add_lane_mark(tile_root, Vector3(0.0, 0.132, 0.0), Vector3(1.15, 0.02, 0.14))

	if not vertical and not horizontal:
		_add_lane_mark(tile_root, Vector3(0.0, 0.131, 0.0), Vector3(0.25, 0.02, 0.25))

	if vertical and horizontal:
		_add_crosswalk(tile_root, Vector3(0.0, 0.135, -0.44), true)
		_add_crosswalk(tile_root, Vector3(-0.44, 0.136, 0.0), false)

func _add_sidewalk(tile_root: Node3D, pos: Vector3, mesh_size: Vector3) -> void:
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = mesh_size
	mesh_instance.mesh = mesh
	mesh_instance.position = pos
	mesh_instance.material_override = _create_material(Color("#f9f3e7"), 1.0)
	tile_root.add_child(mesh_instance)

func _add_lane_mark(tile_root: Node3D, pos: Vector3, mesh_size: Vector3) -> void:
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = mesh_size
	mesh_instance.mesh = mesh
	mesh_instance.position = pos
	mesh_instance.material_override = _create_material(Color("#fff7d6"), 1.0)
	tile_root.add_child(mesh_instance)

func _add_crosswalk(tile_root: Node3D, start_pos: Vector3, vertical: bool) -> void:
	for i in range(4):
		var stripe := MeshInstance3D.new()
		var stripe_mesh := BoxMesh.new()
		if vertical:
			stripe_mesh.size = Vector3(0.22, 0.02, 0.08)
			stripe.position = start_pos + Vector3((i - 1.5) * 0.22, 0.0, 0.0)
		else:
			stripe_mesh.size = Vector3(0.08, 0.02, 0.22)
			stripe.position = start_pos + Vector3(0.0, 0.0, (i - 1.5) * 0.22)
		stripe.mesh = stripe_mesh
		stripe.material_override = _create_material(Color("#fff7d6"), 1.0)
		tile_root.add_child(stripe)

func _add_plot_pad(tile_root: Node3D, tile_type: int) -> void:
	var pad := MeshInstance3D.new()
	pad.name = "PlotPad"
	var pad_mesh := BoxMesh.new()
	pad_mesh.size = Vector3(1.25, 0.04, 1.25)
	pad.mesh = pad_mesh
	pad.position = Vector3(0.0, 0.14, 0.0)
	pad.material_override = _create_material(_get_plot_pad_color(tile_type), 1.0)
	tile_root.add_child(pad)

func _add_district_prop(tile_root: Node3D, tile_type: int) -> void:
	var district_scene = board_art_library.instantiate_district_scene(tile_type) if board_art_library else null
	if district_scene:
		_apply_palette_to_scene(district_scene, _get_district_palette(tile_type), 0.76)
		tile_root.add_child(district_scene)
		return
	match tile_type:
		TileTypeRef.Type.BUSINESS:
			_add_business_prop(tile_root)
		TileTypeRef.Type.RESIDENTIAL:
			_add_residential_prop(tile_root)
		TileTypeRef.Type.INDUSTRIAL:
			_add_industrial_prop(tile_root)
		TileTypeRef.Type.RURAL:
			_add_rural_prop(tile_root)

func _add_tile_type_marker(tile_root: Node3D, tile_type: int) -> void:
	var badge_base := MeshInstance3D.new()
	badge_base.name = "TileTypeBadgeBase"
	var badge_mesh := CylinderMesh.new()
	badge_mesh.top_radius = 0.23
	badge_mesh.bottom_radius = 0.26
	badge_mesh.height = 0.04
	badge_base.mesh = badge_mesh
	badge_base.position = Vector3(0.55, 0.23, 0.55)
	badge_base.material_override = _create_material(_get_tile_badge_plate_color(tile_type), 0.88)
	tile_root.add_child(badge_base)

	match tile_type:
		TileTypeRef.Type.ROAD:
			var stripe := MeshInstance3D.new()
			var stripe_mesh := BoxMesh.new()
			stripe_mesh.size = Vector3(0.05, 0.02, 0.18)
			stripe.mesh = stripe_mesh
			stripe.position = Vector3(0.55, 0.255, 0.55)
			stripe.material_override = _create_material(Color("#fff2a8"), 0.95)
			tile_root.add_child(stripe)
		TileTypeRef.Type.BUSINESS:
			var tower := MeshInstance3D.new()
			var tower_mesh := BoxMesh.new()
			tower_mesh.size = Vector3(0.12, 0.18, 0.12)
			tower.mesh = tower_mesh
			tower.position = Vector3(0.55, 0.33, 0.55)
			tower.material_override = _create_material(Color("#7fd0ff"), 0.7)
			tile_root.add_child(tower)
		TileTypeRef.Type.RESIDENTIAL:
			var house := MeshInstance3D.new()
			var house_mesh := BoxMesh.new()
			house_mesh.size = Vector3(0.16, 0.1, 0.16)
			house.mesh = house_mesh
			house.position = Vector3(0.55, 0.29, 0.55)
			house.material_override = _create_material(Color("#fff8ef"), 0.88)
			tile_root.add_child(house)
		TileTypeRef.Type.INDUSTRIAL:
			var stack := MeshInstance3D.new()
			var stack_mesh := CylinderMesh.new()
			stack_mesh.top_radius = 0.04
			stack_mesh.bottom_radius = 0.05
			stack_mesh.height = 0.2
			stack.mesh = stack_mesh
			stack.position = Vector3(0.55, 0.34, 0.55)
			stack.material_override = _create_material(Color("#9aa1ad"), 0.82)
			tile_root.add_child(stack)
		TileTypeRef.Type.RURAL:
			var tree := MeshInstance3D.new()
			var tree_mesh := SphereMesh.new()
			tree_mesh.radius = 0.08
			tree.mesh = tree_mesh
			tree.position = Vector3(0.55, 0.31, 0.55)
			tree.material_override = _create_material(Color("#7fd05d"), 0.9)
			tile_root.add_child(tree)

func _add_business_prop(tile_root: Node3D) -> void:
	var tower := MeshInstance3D.new()
	var tower_mesh := BoxMesh.new()
	tower_mesh.size = Vector3(0.58, 0.85, 0.58)
	tower.mesh = tower_mesh
	tower.position = Vector3(-0.18, 0.58, -0.05)
	tower.material_override = _create_material(Color("#d8efff"), 0.5)
	tile_root.add_child(tower)

	var annex := MeshInstance3D.new()
	var annex_mesh := BoxMesh.new()
	annex_mesh.size = Vector3(0.4, 0.45, 0.4)
	annex.mesh = annex_mesh
	annex.position = Vector3(0.24, 0.38, 0.12)
	annex.material_override = _create_material(Color("#7fd0ff"), 0.55)
	tile_root.add_child(annex)

	var sign := MeshInstance3D.new()
	var sign_mesh := BoxMesh.new()
	sign_mesh.size = Vector3(0.34, 0.18, 0.08)
	sign.mesh = sign_mesh
	sign.position = Vector3(0.05, 0.82, 0.32)
	sign.material_override = _create_material(Color("#ffd86b"), 0.9)
	tile_root.add_child(sign)

func _add_residential_prop(tile_root: Node3D) -> void:
	var house := MeshInstance3D.new()
	var house_mesh := BoxMesh.new()
	house_mesh.size = Vector3(0.65, 0.42, 0.6)
	house.mesh = house_mesh
	house.position = Vector3(0.0, 0.36, 0.0)
	house.material_override = _create_material(Color("#fff4dc"), 0.9)
	tile_root.add_child(house)

	var roof := MeshInstance3D.new()
	var roof_mesh := PrismMesh.new()
	roof_mesh.size = Vector3(0.72, 0.26, 0.68)
	roof.mesh = roof_mesh
	roof.position = Vector3(0.0, 0.7, 0.0)
	roof.rotation_degrees = Vector3(0.0, 90.0, 0.0)
	roof.material_override = _create_material(Color("#ff7b6a"), 0.85)
	tile_root.add_child(roof)

	var yard := MeshInstance3D.new()
	var yard_mesh := CylinderMesh.new()
	yard_mesh.top_radius = 0.12
	yard_mesh.bottom_radius = 0.12
	yard_mesh.height = 0.08
	yard.mesh = yard_mesh
	yard.position = Vector3(-0.28, 0.18, 0.18)
	yard.material_override = _create_material(Color("#7dd05b"), 1.0)
	tile_root.add_child(yard)

func _add_industrial_prop(tile_root: Node3D) -> void:
	var factory := MeshInstance3D.new()
	var factory_mesh := BoxMesh.new()
	factory_mesh.size = Vector3(0.8, 0.42, 0.65)
	factory.mesh = factory_mesh
	factory.position = Vector3(0.0, 0.36, 0.02)
	factory.material_override = _create_material(Color("#d9dde4"), 0.9)
	tile_root.add_child(factory)

	var chimney := MeshInstance3D.new()
	var chimney_mesh := CylinderMesh.new()
	chimney_mesh.top_radius = 0.1
	chimney_mesh.bottom_radius = 0.12
	chimney_mesh.height = 0.65
	chimney.mesh = chimney_mesh
	chimney.position = Vector3(0.24, 0.7, -0.08)
	chimney.material_override = _create_material(Color("#9aa1ad"), 0.9)
	tile_root.add_child(chimney)

	var crate := MeshInstance3D.new()
	var crate_mesh := BoxMesh.new()
	crate_mesh.size = Vector3(0.24, 0.2, 0.24)
	crate.mesh = crate_mesh
	crate.position = Vector3(-0.24, 0.2, 0.22)
	crate.material_override = _create_material(Color("#c58c55"), 1.0)
	tile_root.add_child(crate)

func _add_rural_prop(tile_root: Node3D) -> void:
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.08
	trunk_mesh.bottom_radius = 0.1
	trunk_mesh.height = 0.34
	trunk.mesh = trunk_mesh
	trunk.position = Vector3(-0.1, 0.3, 0.02)
	trunk.material_override = _create_material(Color("#8f5a2b"), 1.0)
	tile_root.add_child(trunk)

	var crown := MeshInstance3D.new()
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 0.28
	crown.mesh = crown_mesh
	crown.position = Vector3(-0.1, 0.62, 0.02)
	crown.material_override = _create_material(Color("#7fd05d"), 0.95)
	tile_root.add_child(crown)

	var hay := MeshInstance3D.new()
	var hay_mesh := CylinderMesh.new()
	hay_mesh.top_radius = 0.18
	hay_mesh.bottom_radius = 0.18
	hay_mesh.height = 0.2
	hay.mesh = hay_mesh
	hay.position = Vector3(0.26, 0.2, -0.12)
	hay.material_override = _create_material(Color("#f7d56f"), 1.0)
	tile_root.add_child(hay)

	var fence := MeshInstance3D.new()
	var fence_mesh := BoxMesh.new()
	fence_mesh.size = Vector3(0.7, 0.08, 0.06)
	fence.mesh = fence_mesh
	fence.position = Vector3(0.05, 0.2, 0.3)
	fence.material_override = _create_material(Color("#fff5df"), 1.0)
	tile_root.add_child(fence)

func _setup_players() -> void:
	if not game_manager:
		return

	for player in game_manager.players:
		var token := _create_player_token(player.color)
		token.position = _player_world_position(player.position, player.player_id)
		token_root.add_child(token)
		player_tokens[player.player_id] = token

func _create_player_token(color: Color) -> Node3D:
	var imported_token = board_art_library.instantiate_token_scene() if board_art_library else null
	if imported_token:
		_apply_palette_to_scene(imported_token, [
			color.darkened(0.18),
			color,
			color.lightened(0.18),
		], 0.74)
		return imported_token as Node3D

	var token_root_node := Node3D.new()

	var base := MeshInstance3D.new()
	var base_mesh := CylinderMesh.new()
	base_mesh.top_radius = 0.28
	base_mesh.bottom_radius = 0.34
	base_mesh.height = 0.16
	base.mesh = base_mesh
	base.position = Vector3(0.0, 0.12, 0.0)
	base.material_override = _create_material(color.darkened(0.12), 0.85)
	token_root_node.add_child(base)

	var body := MeshInstance3D.new()
	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.22
	body_mesh.height = 0.55
	body.mesh = body_mesh
	body.position = Vector3(0.0, TOKEN_HEIGHT, 0.0)
	body.material_override = _create_material(color, 0.75)
	token_root_node.add_child(body)

	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.22
	head_mesh.height = 0.44
	head.mesh = head_mesh
	head.position = Vector3(0.0, TOKEN_HEIGHT + 0.38, 0.0)
	head.material_override = _create_material(color.lightened(0.18), 0.7)
	token_root_node.add_child(head)

	return token_root_node

func _process(_delta: float) -> void:
	if not map_manager or not get_tree().current_scene:
		return

	game_manager = get_tree().current_scene
	_update_player_tokens()
	_update_owned_tiles()
	_update_current_tile_highlight()
	_update_camera()

func _update_player_tokens() -> void:
	if not game_manager or game_manager.players.is_empty():
		return
	
	for player in game_manager.players:
		if not player_tokens.has(player.player_id):
			continue
		var token: Node3D = player_tokens[player.player_id]
		if moving_token_ids.has(player.player_id):
			token.visible = not player.is_bankrupt
			continue
		var target_position := _player_world_position(player.position, player.player_id)
		var bob_offset := sin(Time.get_ticks_msec() / 220.0 + player.player_id) * 0.06
		target_position.y += bob_offset
		token.position = target_position
		token.visible = not player.is_bankrupt

func _on_player_moved(player, from_pos: Vector2i, to_pos: Vector2i) -> void:
	if not player_tokens.has(player.player_id):
		return

	var token: Node3D = player_tokens[player.player_id]
	moving_token_ids[player.player_id] = true

	var from_world := _player_world_position(from_pos, player.player_id)
	var to_world := _player_world_position(to_pos, player.player_id)
	token.position = from_world

	var move_tween := create_tween()
	move_tween.set_parallel(true)
	move_tween.tween_property(token, "position:x", to_world.x, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	move_tween.tween_property(token, "position:z", to_world.z, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	move_tween.tween_property(token, "position:y", to_world.y + 0.45, 0.11).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	move_tween.chain().tween_property(token, "position:y", to_world.y, 0.11).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	move_tween.finished.connect(func():
		moving_token_ids.erase(player.player_id)
		token.position = to_world
	)

func _update_owned_tiles() -> void:
	for pos in tile_nodes.keys():
		var info: Dictionary = tile_nodes[pos]
		var tile = info["tile"]
		var owner_changed: bool = info["last_owner"] != tile.owner_id
		var level_changed: bool = info["last_level"] != tile.building_level
		if owner_changed or level_changed:
			info["last_owner"] = tile.owner_id
			info["last_level"] = tile.building_level
			_refresh_tile_visual(info)
			_play_tile_growth_feedback(info, owner_changed, level_changed)

func _refresh_tile_visual(info: Dictionary) -> void:
	var tile = info["tile"]
	var base_node: MeshInstance3D = info["base"]
	var trim_node: MeshInstance3D = info["trim"]
	var plot_pad_node: MeshInstance3D = info["plot_pad"]
	var owner_marker: MeshInstance3D = info["owner_marker"]
	var status_beacon: MeshInstance3D = info["status_beacon"]
	var building_root_node: Node3D = info["building_root"]

	for child in building_root_node.get_children():
		child.queue_free()

	base_node.material_override = _create_material(_get_tile_color(tile.tile_type), 0.95)
	trim_node.material_override = _create_material(_get_trim_color(tile.tile_type), 1.0)
	if plot_pad_node:
		plot_pad_node.material_override = _create_material(_get_plot_pad_color(tile.tile_type), 1.0)

	if tile.owner_id == -1:
		owner_marker.visible = false
		status_beacon.visible = false
		return

	var owner = game_manager.get_player_by_id(tile.owner_id) if game_manager else null
	if owner:
		owner_marker.visible = true
		owner_marker.material_override = _create_material(owner.color, 0.75)
		owner_marker.scale = Vector3.ONE * (1.0 + maxf(float(tile.building_level - TileTypeRef.BuildingLevel.EMPTY), 0.0) * 0.08)
		status_beacon.visible = true
		status_beacon.material_override = _create_material(owner.color.lightened(0.12 * tile.building_level), 0.7)
		status_beacon.scale = Vector3.ONE * (0.85 + maxf(float(tile.building_level - TileTypeRef.BuildingLevel.EMPTY), 0.0) * 0.12)
		_apply_owned_palette(tile, owner, base_node, trim_node, plot_pad_node)
		_build_owned_asset_visual(tile, owner, building_root_node)

func _play_tile_growth_feedback(info: Dictionary, owner_changed: bool, level_changed: bool) -> void:
	var root_node: Node3D = info["root"]
	var building_root_node: Node3D = info["building_root"]
	var status_beacon: MeshInstance3D = info["status_beacon"]
	var tile = info["tile"]
	var effect_color := _get_tile_effect_color(tile)
	var pulse_strength: float = 0.16 if owner_changed else 0.1
	var pulse_scale := Vector3.ONE * (1.0 + pulse_strength)

	root_node.scale = Vector3.ONE * 0.82
	building_root_node.scale = Vector3.ONE * 0.2
	building_root_node.position = Vector3(0.0, 0.06, 0.0)

	var root_tween := create_tween()
	root_tween.set_parallel(true)
	root_tween.tween_property(root_node, "scale", pulse_scale, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	root_tween.tween_property(building_root_node, "scale", Vector3.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	root_tween.tween_property(building_root_node, "position", Vector3(0.0, 0.22, 0.0), 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	root_tween.chain().tween_property(root_node, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	if status_beacon.visible:
		var target_scale: Vector3 = status_beacon.scale
		status_beacon.scale = Vector3.ONE * 0.15
		var beacon_tween := create_tween()
		beacon_tween.tween_property(status_beacon, "scale", target_scale, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if owner_changed:
			status_beacon.position = Vector3(0.54, 0.18, -0.52)
			beacon_tween.parallel().tween_property(status_beacon, "position", Vector3(0.54, 0.34, -0.52), 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	if level_changed and not owner_changed:
		var celebration := create_tween()
		celebration.tween_property(root_node, "rotation_degrees:y", 6.0, 0.1)
		celebration.tween_property(root_node, "rotation_degrees:y", -4.0, 0.1)
		celebration.tween_property(root_node, "rotation_degrees:y", 0.0, 0.08)

	if owner_changed:
		_spawn_tile_effect(root_node, "purchase_burst", effect_color, 0.34, 1.35)
	if level_changed:
		_spawn_tile_effect(root_node, "upgrade_burst", effect_color.lightened(0.08), 0.42, 1.55)
		if tile.building_level == TileTypeRef.BuildingLevel.LANDMARK:
			_spawn_tile_effect(root_node, "landmark_burst", _get_landmark_crown_color(tile.tile_type), 0.58, 2.0)

func _update_current_tile_highlight() -> void:
	if not current_tile_highlight or not game_manager:
		return

	var current_player = game_manager.get_current_player()
	if not current_player:
		current_tile_highlight.visible = false
		return

	var tile = map_manager.get_tile(current_player.position)
	current_tile_highlight.visible = true
	var pulse := 1.0 + sin(Time.get_ticks_msec() / 180.0) * 0.08
	current_tile_highlight.position = _grid_to_world(current_player.position) + Vector3(0.0, 0.19 + sin(Time.get_ticks_msec() / 260.0) * 0.03, 0.0)
	current_tile_highlight.scale = Vector3.ONE * pulse
	current_tile_highlight.material_override = _create_transparent_material(_get_highlight_color(tile, current_player), 0.65)

func _update_camera() -> void:
	if not board_camera or not game_manager:
		return

	var current_player = game_manager.get_current_player()
	var focus := Vector3.ZERO
	if current_player:
		focus = _grid_to_world(current_player.position) + Vector3(0.0, CAMERA_LOOK_AT_HEIGHT, 0.0)
	var target_position := focus + CAMERA_BASE_OFFSET
	board_camera.position = target_position
	board_camera.look_at(focus, Vector3.UP)

func _grid_to_world(pos: Vector2i) -> Vector3:
	var offset_x: float = (map_manager.MAP_WIDTH - 1) * TILE_WORLD_SIZE * 0.5
	var offset_z: float = (map_manager.MAP_HEIGHT - 1) * TILE_WORLD_SIZE * 0.5
	return Vector3(pos.x * TILE_WORLD_SIZE - offset_x, 0.0, pos.y * TILE_WORLD_SIZE - offset_z)

func _player_world_position(pos: Vector2i, player_id: int) -> Vector3:
	var base_position := _grid_to_world(pos)
	var offsets := [
		Vector3(-0.35, 0.0, -0.35),
		Vector3(0.35, 0.0, -0.35),
		Vector3(-0.35, 0.0, 0.35),
		Vector3(0.35, 0.0, 0.35),
	]
	var local_offset: Vector3 = offsets[player_id % offsets.size()]
	return base_position + local_offset

func _get_tile_color(tile_type: int) -> Color:
	match tile_type:
		TileTypeRef.Type.ROAD:
			return Color("#1b1b1b")
		TileTypeRef.Type.BUSINESS:
			return Color("#3d7dff")
		TileTypeRef.Type.RESIDENTIAL:
			return Color("#f5f2ea")
		TileTypeRef.Type.INDUSTRIAL:
			return Color("#f2cd3c")
		TileTypeRef.Type.RURAL:
			return Color("#5ebe57")
		_:
			return Color.WHITE

func _get_tile_badge_plate_color(tile_type: int) -> Color:
	match tile_type:
		TileTypeRef.Type.ROAD:
			return Color("#f2e4a8")
		TileTypeRef.Type.BUSINESS:
			return Color("#d8efff")
		TileTypeRef.Type.RESIDENTIAL:
			return Color("#fff3e3")
		TileTypeRef.Type.INDUSTRIAL:
			return Color("#ffe8a8")
		TileTypeRef.Type.RURAL:
			return Color("#e8f6d7")
		_:
			return Color("#fff8ef")

func _get_trim_color(tile_type: int) -> Color:
	match tile_type:
		TileTypeRef.Type.ROAD:
			return Color("#4a4a4a")
		TileTypeRef.Type.BUSINESS:
			return Color("#bad4ff")
		TileTypeRef.Type.RESIDENTIAL:
			return Color("#d7d1c7")
		TileTypeRef.Type.INDUSTRIAL:
			return Color("#ffec99")
		TileTypeRef.Type.RURAL:
			return Color("#c8efc3")
		_:
			return Color("#fff5df")

func _get_plot_pad_color(tile_type: int) -> Color:
	match tile_type:
		TileTypeRef.Type.BUSINESS:
			return Color("#dbe8ff")
		TileTypeRef.Type.RESIDENTIAL:
			return Color("#ffffff")
		TileTypeRef.Type.INDUSTRIAL:
			return Color("#fff6bf")
		TileTypeRef.Type.RURAL:
			return Color("#d7f5ce")
		_:
			return Color("#ffffff")

func _apply_owned_palette(tile, owner, base_node: MeshInstance3D, trim_node: MeshInstance3D, plot_pad_node: MeshInstance3D) -> void:
	var growth_ratio := maxf(float(tile.building_level - TileTypeRef.BuildingLevel.EMPTY), 0.0) / 3.0
	base_node.material_override = _create_material(_get_tile_color(tile.tile_type).darkened(0.08).lerp(owner.color.darkened(0.15), 0.18 + growth_ratio * 0.22), 0.92)
	trim_node.material_override = _create_material(owner.color.lightened(0.25), 0.88)
	if plot_pad_node:
		plot_pad_node.material_override = _create_material(_get_plot_pad_color(tile.tile_type).lerp(owner.color.lightened(0.38), 0.14 + growth_ratio * 0.18), 0.96)

func _build_owned_asset_visual(tile, owner, building_root_node: Node3D) -> void:
	var imported_building = board_art_library.instantiate_building_scene(tile.tile_type, tile.building_level) if board_art_library else null
	if imported_building:
		_apply_palette_to_scene(imported_building, _get_owned_building_palette(tile.tile_type, owner.color), 0.74)
		building_root_node.add_child(imported_building)
		if tile.building_level == TileTypeRef.BuildingLevel.LANDMARK:
			_add_crown_marker(building_root_node, _get_landmark_crown_color(tile.tile_type))
		return
	match tile.tile_type:
		TileTypeRef.Type.BUSINESS:
			_build_business_upgrade(tile, owner, building_root_node)
		TileTypeRef.Type.RESIDENTIAL:
			_build_residential_upgrade(tile, owner, building_root_node)
		TileTypeRef.Type.INDUSTRIAL:
			_build_industrial_upgrade(tile, owner, building_root_node)
		TileTypeRef.Type.RURAL:
			_build_rural_upgrade(tile, owner, building_root_node)

func _build_business_upgrade(tile, owner, root: Node3D) -> void:
	if tile.building_level == TileTypeRef.BuildingLevel.EMPTY:
		_add_billboard(root, owner.color, "lot")
		return

	var tiers: int = tile.building_level - TileTypeRef.BuildingLevel.EMPTY
	for level in range(tiers):
		var tower := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.38 + level * 0.12, 0.55 + level * 0.35, 0.38 + level * 0.12)
		tower.mesh = mesh
		tower.position = Vector3(-0.05 + level * 0.12, 0.28 + level * 0.22, -0.04 + level * 0.04)
		tower.material_override = _create_material(owner.color.lightened(0.08 * level), 0.7)
		root.add_child(tower)
	if tile.building_level == TileTypeRef.BuildingLevel.LANDMARK:
		_add_crown_marker(root, Color("#ffe06b"))

func _build_residential_upgrade(tile, owner, root: Node3D) -> void:
	if tile.building_level == TileTypeRef.BuildingLevel.EMPTY:
		_add_billboard(root, owner.color, "home")
		return

	var house_count: int = tile.building_level - TileTypeRef.BuildingLevel.EMPTY + 1
	for i in range(house_count):
		var house := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.32, 0.26 + i * 0.05, 0.3)
		house.mesh = mesh
		house.position = Vector3(-0.22 + i * 0.22, 0.2 + i * 0.07, 0.02 if i % 2 == 0 else -0.12)
		house.material_override = _create_material(Color("#fff6e6").lerp(owner.color.lightened(0.35), 0.22), 0.85)
		root.add_child(house)
	if tile.building_level >= TileTypeRef.BuildingLevel.ADVANCED:
		_add_garden_ring(root, owner.color)
	if tile.building_level == TileTypeRef.BuildingLevel.LANDMARK:
		_add_crown_marker(root, Color("#ff9a7a"))

func _build_industrial_upgrade(tile, owner, root: Node3D) -> void:
	if tile.building_level == TileTypeRef.BuildingLevel.EMPTY:
		_add_billboard(root, owner.color, "fab")
		return

	var factory := MeshInstance3D.new()
	var factory_mesh := BoxMesh.new()
	factory_mesh.size = Vector3(0.7, 0.28 + (tile.building_level - 1) * 0.12, 0.45)
	factory.mesh = factory_mesh
	factory.position = Vector3(0.0, 0.18 + (tile.building_level - 1) * 0.08, 0.0)
	factory.material_override = _create_material(owner.color.darkened(0.18).lerp(Color("#dfe5ee"), 0.55), 0.9)
	root.add_child(factory)

	for i in range(tile.building_level - TileTypeRef.BuildingLevel.EMPTY + 1):
		var chimney := MeshInstance3D.new()
		var chimney_mesh := CylinderMesh.new()
		chimney_mesh.top_radius = 0.07
		chimney_mesh.bottom_radius = 0.09
		chimney_mesh.height = 0.32 + i * 0.2
		chimney.mesh = chimney_mesh
		chimney.position = Vector3(-0.18 + i * 0.16, 0.28 + i * 0.1, -0.1)
		chimney.material_override = _create_material(owner.color.lightened(0.1), 0.85)
		root.add_child(chimney)
	if tile.building_level == TileTypeRef.BuildingLevel.LANDMARK:
		_add_crown_marker(root, Color("#ffd18a"))

func _build_rural_upgrade(tile, owner, root: Node3D) -> void:
	if tile.building_level == TileTypeRef.BuildingLevel.EMPTY:
		_add_billboard(root, owner.color, "land")
		return

	var silo := MeshInstance3D.new()
	var silo_mesh := CylinderMesh.new()
	silo_mesh.top_radius = 0.18 + (tile.building_level - 2) * 0.04
	silo_mesh.bottom_radius = 0.22 + (tile.building_level - 2) * 0.04
	silo_mesh.height = 0.42 + (tile.building_level - 2) * 0.18
	silo.mesh = silo_mesh
	silo.position = Vector3(-0.12, 0.25 + (tile.building_level - 2) * 0.08, 0.0)
	silo.material_override = _create_material(owner.color.lightened(0.22), 0.9)
	root.add_child(silo)

	var barn := MeshInstance3D.new()
	var barn_mesh := BoxMesh.new()
	barn_mesh.size = Vector3(0.42 + (tile.building_level - 2) * 0.08, 0.24 + (tile.building_level - 2) * 0.06, 0.32)
	barn.mesh = barn_mesh
	barn.position = Vector3(0.18, 0.18 + (tile.building_level - 2) * 0.05, 0.08)
	barn.material_override = _create_material(Color("#fff2da").lerp(owner.color.lightened(0.28), 0.18), 0.9)
	root.add_child(barn)
	if tile.building_level >= TileTypeRef.BuildingLevel.ADVANCED:
		_add_garden_ring(root, Color("#7dd05b"))
	if tile.building_level == TileTypeRef.BuildingLevel.LANDMARK:
		_add_crown_marker(root, Color("#f7d56f"))

func _add_billboard(root: Node3D, accent: Color, kind: String) -> void:
	var post := MeshInstance3D.new()
	var post_mesh := CylinderMesh.new()
	post_mesh.top_radius = 0.04
	post_mesh.bottom_radius = 0.05
	post_mesh.height = 0.42
	post.mesh = post_mesh
	post.position = Vector3(0.0, 0.22, 0.0)
	post.material_override = _create_material(Color("#8b5b31"), 1.0)
	root.add_child(post)

	var board := MeshInstance3D.new()
	var board_mesh := BoxMesh.new()
	board_mesh.size = Vector3(0.42, 0.2, 0.06)
	board.mesh = board_mesh
	board.position = Vector3(0.0, 0.46, 0.0)
	board.material_override = _create_material(accent.lightened(0.2), 0.88)
	root.add_child(board)

	var topper := MeshInstance3D.new()
	var topper_mesh := SphereMesh.new()
	topper_mesh.radius = 0.06 if kind == "lot" else 0.08
	topper.mesh = topper_mesh
	topper.position = Vector3(0.0, 0.6, 0.0)
	topper.material_override = _create_material(accent, 0.85)
	root.add_child(topper)

func _add_crown_marker(root: Node3D, crown_color: Color) -> void:
	var crown := MeshInstance3D.new()
	var crown_mesh := CylinderMesh.new()
	crown_mesh.top_radius = 0.12
	crown_mesh.bottom_radius = 0.2
	crown_mesh.height = 0.14
	crown.mesh = crown_mesh
	crown.position = Vector3(0.0, 1.15, 0.0)
	crown.material_override = _create_material(crown_color, 0.6)
	root.add_child(crown)

func _add_garden_ring(root: Node3D, color: Color) -> void:
	for angle in [0.0, 90.0, 180.0, 270.0]:
		var shrub := MeshInstance3D.new()
		var shrub_mesh := SphereMesh.new()
		shrub_mesh.radius = 0.08
		shrub.mesh = shrub_mesh
		shrub.position = Vector3(cos(deg_to_rad(angle)) * 0.32, 0.12, sin(deg_to_rad(angle)) * 0.32)
		shrub.material_override = _create_material(color.lightened(0.18), 0.95)
		root.add_child(shrub)

func _get_district_palette(tile_type: int) -> Array[Color]:
	match tile_type:
		TileTypeRef.Type.BUSINESS:
			return [Color("#d8efff"), Color("#7fd0ff"), Color("#ffd86b")]
		TileTypeRef.Type.RESIDENTIAL:
			return [Color("#fff4dc"), Color("#ff7b6a"), Color("#7dd05b")]
		TileTypeRef.Type.INDUSTRIAL:
			return [Color("#d9dde4"), Color("#9aa1ad"), Color("#c58c55")]
		TileTypeRef.Type.RURAL:
			return [Color("#8f5a2b"), Color("#7fd05d"), Color("#f7d56f"), Color("#fff5df")]
		_:
			return [Color.WHITE]

func _get_owned_building_palette(tile_type: int, owner_color: Color) -> Array[Color]:
	match tile_type:
		TileTypeRef.Type.BUSINESS:
			return [owner_color.darkened(0.1), owner_color.lightened(0.15), Color("#ffe6a1")]
		TileTypeRef.Type.RESIDENTIAL:
			return [Color("#fff6e6"), owner_color.lightened(0.32), Color("#ff9a7a")]
		TileTypeRef.Type.INDUSTRIAL:
			return [Color("#dfe5ee"), owner_color.lightened(0.1), Color("#ffd18a")]
		TileTypeRef.Type.RURAL:
			return [owner_color.lightened(0.22), Color("#fff2da"), Color("#7dd05b")]
		_:
			return [owner_color]

func _get_landmark_crown_color(tile_type: int) -> Color:
	match tile_type:
		TileTypeRef.Type.BUSINESS:
			return Color("#ffe06b")
		TileTypeRef.Type.RESIDENTIAL:
			return Color("#ff9a7a")
		TileTypeRef.Type.INDUSTRIAL:
			return Color("#ffd18a")
		TileTypeRef.Type.RURAL:
			return Color("#f7d56f")
		_:
			return Color("#ffe06b")

func _apply_palette_to_scene(root: Node, palette: Array[Color], base_roughness: float = 0.82) -> void:
	if root == null:
		return
	var mesh_nodes := _collect_mesh_nodes(root)
	for index in range(mesh_nodes.size()):
		var mesh_node: MeshInstance3D = mesh_nodes[index]
		var color := palette[index % palette.size()]
		var roughness := clampf(base_roughness + float(index % 3) * 0.08, 0.2, 1.0)
		mesh_node.material_override = _create_material(color, roughness)

func _collect_mesh_nodes(root: Node) -> Array[MeshInstance3D]:
	var meshes: Array[MeshInstance3D] = []
	if root is MeshInstance3D:
		meshes.append(root as MeshInstance3D)
	for child in root.get_children():
		meshes.append_array(_collect_mesh_nodes(child))
	return meshes

func _get_highlight_color(tile, current_player) -> Color:
	if tile == null:
		return Color("#fff27a")
	if tile.tile_type == TileTypeRef.Type.ROAD:
		return Color("#fff27a")
	if tile.owner_id == -1:
		return Color("#8de36d")
	if tile.owner_id == current_player.player_id:
		if tile.can_upgrade(tile.traffic_factor):
			return Color("#6ed7ff")
		return Color("#8db7ff")
	return Color("#ff8f8f")

func _get_tile_effect_color(tile) -> Color:
	if tile == null:
		return Color("#fff27a")
	match tile.tile_type:
		TileTypeRef.Type.BUSINESS:
			return Color("#6ec8ff")
		TileTypeRef.Type.RESIDENTIAL:
			return Color("#ffb58f")
		TileTypeRef.Type.INDUSTRIAL:
			return Color("#ffd36b")
		TileTypeRef.Type.RURAL:
			return Color("#8cdd78")
		TileTypeRef.Type.ROAD:
			return Color("#fff27a")
		_:
			return Color("#fff27a")

func _spawn_tile_effect(parent_node: Node3D, effect_name: String, color: Color, height_offset: float, duration: float) -> void:
	var effect_root = board_art_library.instantiate_fx_scene(effect_name) if board_art_library else null
	if effect_root == null:
		return
	parent_node.add_child(effect_root)
	effect_root.position = Vector3(0.0, height_offset, 0.0)
	effect_root.scale = Vector3.ONE * 0.2
	_apply_fx_palette(effect_root, color)

	var rise_target: Vector3 = effect_root.position + Vector3(0.0, 0.22, 0.0)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(effect_root, "scale", Vector3.ONE, duration * 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(effect_root, "position", rise_target, duration * 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(effect_root, "rotation_degrees:y", 42.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var fade_delay: float = max(duration * 0.42, 0.08)
	var fade_time: float = max(duration - fade_delay, 0.12)
	tween.parallel().tween_interval(fade_delay)
	for mesh_node in _collect_mesh_nodes(effect_root):
		var material := mesh_node.material_override
		if material is StandardMaterial3D:
			var fade_tween := create_tween()
			fade_tween.tween_interval(fade_delay)
			fade_tween.tween_method(
				func(alpha: float) -> void:
					var current_material := mesh_node.material_override as StandardMaterial3D
					if current_material:
						var tinted: Color = current_material.albedo_color
						tinted.a = alpha
						current_material.albedo_color = tinted,
				1.0,
				0.0,
				fade_time
			)
	tween.finished.connect(func():
		effect_root.queue_free()
	)

func _apply_fx_palette(root: Node, color: Color) -> void:
	var palette := [
		color.lightened(0.2),
		color,
		color.darkened(0.08),
		Color.WHITE.lerp(color, 0.22),
	]
	var mesh_nodes := _collect_mesh_nodes(root)
	for index in range(mesh_nodes.size()):
		var mesh_node: MeshInstance3D = mesh_nodes[index]
		var material := _create_transparent_material(palette[index % palette.size()], 0.95)
		material.roughness = 0.35
		material.emission_enabled = true
		material.emission = palette[index % palette.size()]
		material.emission_energy_multiplier = 0.55
		mesh_node.material_override = material

func _get_road_connections(pos: Vector2i) -> Dictionary:
	return {
		"north": _is_road(pos + Vector2i(0, -1)),
		"south": _is_road(pos + Vector2i(0, 1)),
		"west": _is_road(pos + Vector2i(-1, 0)),
		"east": _is_road(pos + Vector2i(1, 0)),
	}

func _is_road(pos: Vector2i) -> bool:
	var tile = map_manager.get_tile(pos)
	return tile != null and tile.tile_type == TileTypeRef.Type.ROAD

func _create_material(color: Color, roughness: float = 0.9) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	return material

func _create_transparent_material(color: Color, alpha: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	var tinted := color
	tinted.a = alpha
	material.albedo_color = tinted
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 1.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


func _update_viewport_size() -> void:
	if not viewport_3d or not viewport_container:
		return

	var viewport_size := size
	if viewport_size.x < 64.0 or viewport_size.y < 64.0:
		viewport_size = DEFAULT_VIEWPORT_SIZE

	viewport_container.size = viewport_size
	viewport_3d.size = Vector2i(viewport_size)

func _input(event: InputEvent) -> void:
	if not map_manager or not get_tree().current_scene:
		return

	if event is InputEventKey and event.echo:
		return

	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_RIGHT:
			is_dragging_camera = mouse_event.pressed
			last_mouse_position = mouse_event.position
		elif mouse_event.button_index == MOUSE_BUTTON_WHEEL_UP and mouse_event.pressed and board_camera:
			board_camera.size = maxf(CAMERA_MIN_SIZE, board_camera.size - 1.0)
		elif mouse_event.button_index == MOUSE_BUTTON_WHEEL_DOWN and mouse_event.pressed and board_camera:
			board_camera.size = minf(CAMERA_MAX_SIZE, board_camera.size + 1.0)

	if event is InputEventMouseMotion and is_dragging_camera and board_camera:
		return

	if not game_manager or game_manager.is_game_over:
		return

	var ui_controller = game_manager.ui_controller if game_manager else null
	if ui_controller and ui_controller.has_method("is_interaction_dialog_open") and ui_controller.is_interaction_dialog_open():
		return
	if ui_controller and ui_controller.has_method("is_bank_panel_open") and ui_controller.is_bank_panel_open():
		return

	var player = game_manager.get_current_player()
	if not player:
		return

	var direction := Vector2i.ZERO
	if event.is_action_pressed("move_up"):
		direction = Vector2i(0, -1)
	elif event.is_action_pressed("move_down"):
		direction = Vector2i(0, 1)
	elif event.is_action_pressed("move_left"):
		direction = Vector2i(-1, 0)
	elif event.is_action_pressed("move_right"):
		direction = Vector2i(1, 0)

	if direction != Vector2i.ZERO:
		var move_result = game_manager.move_player(direction)
		if not move_result:
			print("移动失败: ", player.player_name)
		else:
			print("玩家移动: ", player.player_name, " 位置: ", player.position)
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact"):
		handle_interaction(player)
		get_viewport().set_input_as_handled()

func handle_interaction(player) -> void:
	if not game_manager:
		return

	var ui_controller = game_manager.ui_controller if game_manager else null
	if ui_controller and ui_controller.has_method("open_interaction_dialog"):
		ui_controller.open_interaction_dialog(player)
