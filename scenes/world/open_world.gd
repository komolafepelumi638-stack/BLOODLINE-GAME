extends Node3D

const WORLD_HALF_SIZE := 140.0
const TERRAIN_CELLS := 64
const BUILDING_SCENE: PackedScene = preload("res://scenes/world/settlement_building.tscn")
const TREE_SCENE: PackedScene = preload("res://scenes/world/tree.tscn")
const ROCK_SCENE: PackedScene = preload("res://scenes/world/rock.tscn")
const COVER_SCENE: PackedScene = preload("res://scenes/world/cover_wall.tscn")
const PICKUP_SCENE: PackedScene = preload("res://scenes/world/pickup.tscn")
const ENEMY_SCENE: PackedScene = preload("res://scenes/actors/enemy.tscn")
const SETTLEMENT_CENTERS: Array[Vector2] = [
	Vector2(-12.0, -12.0),
	Vector2(-10.0, -42.0),
	Vector2(13.0, -43.0),
	Vector2(28.0, -39.0),
	Vector2(70.0, 12.0),
]

var _random := RandomNumberGenerator.new()


func _ready() -> void:
	_random.seed = 6382027
	_build_terrain()
	_build_roads()
	_build_settlements()
	_build_cover()
	_build_vegetation()
	_build_rocks()
	_place_pickups()
	_spawn_enemies()


func _build_terrain() -> void:
	var vertex_side := TERRAIN_CELLS + 1
	var vertex_count := vertex_side * vertex_side
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	vertices.resize(vertex_count)
	normals.resize(vertex_count)
	var cell_size := WORLD_HALF_SIZE * 2.0 / float(TERRAIN_CELLS)

	for z_index in vertex_side:
		for x_index in vertex_side:
			var x := -WORLD_HALF_SIZE + float(x_index) * cell_size
			var z := -WORLD_HALF_SIZE + float(z_index) * cell_size
			var index := z_index * vertex_side + x_index
			vertices[index] = Vector3(x, _terrain_height(x, z), z)
			var gradient_x := (
				_terrain_height(x + 0.5, z) - _terrain_height(x - 0.5, z)
			)
			var gradient_z := (
				_terrain_height(x, z + 0.5) - _terrain_height(x, z - 0.5)
			)
			normals[index] = Vector3(-gradient_x, 1.0, -gradient_z).normalized()

	for z_index in TERRAIN_CELLS:
		for x_index in TERRAIN_CELLS:
			var a := z_index * vertex_side + x_index
			var b := a + 1
			var c := a + vertex_side
			var d := c + 1
			indices.append(a)
			indices.append(c)
			indices.append(b)
			indices.append(b)
			indices.append(c)
			indices.append(d)

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var terrain_mesh := ArrayMesh.new()
	terrain_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_color = Color(0.27, 0.33, 0.22, 1.0)
	ground_material.roughness = 1.0
	terrain_mesh.surface_set_material(0, ground_material)

	var ground := StaticBody3D.new()
	ground.name = "WalkableTerrain"
	ground.collision_layer = 1
	ground.collision_mask = 1
	add_child(ground)
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "TerrainMesh"
	mesh_instance.mesh = terrain_mesh
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh_instance.visibility_range_end = 300.0
	ground.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var terrain_collision := ConcavePolygonShape3D.new()
	terrain_collision.set_faces(terrain_mesh.get_faces())
	collision.shape = terrain_collision
	ground.add_child(collision)


func _terrain_height(x: float, z: float) -> float:
	var height := _raw_height(x, z)
	var flatten := 1.0
	flatten = minf(flatten, _clamp01((absf(x) - 3.2) / 5.0))
	flatten = minf(flatten, _clamp01((absf(z + 40.0) - 12.0) / 8.0))
	for settlement in SETTLEMENT_CENTERS:
		var distance := Vector2(x, z).distance_to(settlement)
		flatten = minf(flatten, _clamp01((distance - 8.0) / 6.0))
	return height * flatten


func _raw_height(x: float, z: float) -> float:
	var hills := 1.8 * sin(x * 0.032) * sin(z * 0.027)
	hills += 4.2 * exp(-((x - 76.0) * (x - 76.0) + (z - 48.0) * (z - 48.0)) / 900.0)
	hills += 3.1 * exp(-((x + 74.0) * (x + 74.0) + (z + 70.0) * (z + 70.0)) / 1100.0)
	hills += 2.4 * exp(-((x - 92.0) * (x - 92.0) + (z + 76.0) * (z + 76.0)) / 800.0)
	return hills


func _build_roads() -> void:
	_add_road(Vector2(0, 12), Vector2(0, -116), 6.0, Color(0.37, 0.32, 0.23, 1))
	_add_road(Vector2(0, -40), Vector2(76, -40), 5.0, Color(0.38, 0.33, 0.24, 1))
	_add_road(Vector2(0, 18), Vector2(-86, 62), 3.2, Color(0.42, 0.36, 0.25, 1))
	_add_road(Vector2(70, -40), Vector2(70, 18), 3.4, Color(0.4, 0.34, 0.24, 1))


func _add_road(start: Vector2, finish: Vector2, width: float, color: Color) -> void:
	var direction := (finish - start).normalized()
	var side := Vector2(-direction.y, direction.x) * width * 0.5
	var segment_count := maxi(ceili(start.distance_to(finish) / 5.0), 1)
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	var normals := PackedVector3Array()
	for segment in range(segment_count + 1):
		var center := start.lerp(finish, float(segment) / float(segment_count))
		var left_edge := center - side
		var right_edge := center + side
		vertices.append(
			Vector3(left_edge.x, _terrain_height(left_edge.x, left_edge.y) + 0.045, left_edge.y)
		)
		vertices.append(
			Vector3(right_edge.x, _terrain_height(right_edge.x, right_edge.y) + 0.045, right_edge.y)
		)
		normals.append(Vector3.UP)
		normals.append(Vector3.UP)
		if segment < segment_count:
			var left := segment * 2
			var right := left + 1
			var next_left := left + 2
			var next_right := left + 3
			indices.append_array(PackedInt32Array([
				left, right, next_left,
				right, next_right, next_left,
			]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var road_mesh := ArrayMesh.new()
	road_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	road_mesh.surface_set_material(0, material)
	var road := MeshInstance3D.new()
	road.name = "DirtRoad"
	road.mesh = road_mesh
	road.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(road)


func _build_settlements() -> void:
	_add_building(Vector3(-12, 0, -12), 0.15)
	_add_building(Vector3(-10, 0, -42), 0.0)
	_add_building(Vector3(13, 0, -43), PI)
	_add_building(Vector3(28, 0, -39), -0.15)
	_add_building(Vector3(70, 0, 12), PI * 0.5)
	_add_ruin(Vector3(76, 0, 12))


func _add_building(world_position: Vector3, yaw: float) -> void:
	var building := BUILDING_SCENE.instantiate() as Node3D
	building.position = Vector3(
		world_position.x,
		_terrain_height(world_position.x, world_position.z),
		world_position.z
	)
	building.rotation.y = yaw
	add_child(building)
	_set_distance_visibility(building, 155.0)


func _add_ruin(world_position: Vector3) -> void:
	var ruin_root := Node3D.new()
	ruin_root.name = "AbandonedRuin"
	ruin_root.position = Vector3(
		world_position.x,
		_terrain_height(world_position.x, world_position.z),
		world_position.z
	)
	add_child(ruin_root)
	_add_box(ruin_root, Vector3(-3.2, 1.3, 0), Vector3(0.35, 2.6, 6), Color(0.32, 0.33, 0.3, 1))
	_add_box(ruin_root, Vector3(3.2, 1.3, -1.5), Vector3(0.35, 2.6, 3), Color(0.32, 0.33, 0.3, 1))
	_add_box(ruin_root, Vector3(0, 2.5, -2.8), Vector3(6.7, 0.35, 0.35), Color(0.32, 0.33, 0.3, 1))
	_set_distance_visibility(ruin_root, 155.0)


func _build_cover() -> void:
	for placement in [
		Vector3(-6, 0, -20), Vector3(7, 0, -28), Vector3(19, 0, -47),
		Vector3(-19, 0, -45), Vector3(61, 0, 8), Vector3(80, 0, 18),
		Vector3(18, 0, -14), Vector3(-27, 0, 2)
	]:
		var cover := COVER_SCENE.instantiate() as Node3D
		cover.position = Vector3(
			placement.x,
			_terrain_height(placement.x, placement.z),
			placement.z
		)
		cover.rotation.y = _random.randf_range(-PI, PI)
		add_child(cover)
		_set_distance_visibility(cover, 135.0)


func _build_vegetation() -> void:
	var forest_center := Vector2(-55, 60)
	for index in 30:
		var x := forest_center.x + _random.randf_range(-27, 27)
		var z := forest_center.y + _random.randf_range(-28, 28)
		if absf(x) < 8.0 or Vector2(x, z).distance_to(Vector2(-12, -12)) < 14.0:
			continue
		var tree := TREE_SCENE.instantiate() as Node3D
		tree.position = Vector3(x, _terrain_height(x, z), z)
		tree.rotation.y = _random.randf_range(0.0, TAU)
		tree.scale = Vector3.ONE * _random.randf_range(0.78, 1.22)
		add_child(tree)
		_set_distance_visibility(tree, 125.0)


func _build_rocks() -> void:
	for index in 28:
		var x := _random.randf_range(-105.0, 105.0)
		var z := _random.randf_range(-110.0, 105.0)
		if absf(x) < 7.0 or absf(x) < 9.0 and z > -116.0 and z < 20.0:
			continue
		if Vector2(x, z).distance_to(Vector2(-12, -12)) < 18.0:
			continue
		var rock := ROCK_SCENE.instantiate() as Node3D
		rock.position = Vector3(x, _terrain_height(x, z), z)
		rock.rotation.y = _random.randf_range(0.0, TAU)
		rock.scale = Vector3(
			_random.randf_range(0.7, 1.8),
			_random.randf_range(0.65, 1.25),
			_random.randf_range(0.7, 1.5)
		)
		add_child(rock)
		_set_distance_visibility(rock, 115.0)


func _place_pickups() -> void:
	_add_pickup(Vector3(-7, 0, -8), 0, 50, 0)
	_add_pickup(Vector3(-4, 0, -33), 0, 40, 0)
	_add_pickup(Vector3(20, 0, -44), 0, 48, 0)
	_add_pickup(Vector3(-15, 0, -36), 1, 45, 0)
	_add_pickup(Vector3(3, 0, -47), 2, 40, 1)
	_add_pickup(Vector3(68, 0, 7), 2, 55, 0)
	_add_pickup(Vector3(77, 0, 14), 1, 40, 0)


func _spawn_enemies() -> void:
	_add_enemy(
		Vector3(18, 0, -28),
		[Vector3.ZERO, Vector3(9, 0, -2), Vector3(7, 0, 9), Vector3(-2, 0, 10)]
	)
	_add_enemy(
		Vector3(-24, 0, -46),
		[Vector3.ZERO, Vector3(8, 0, 0), Vector3(8, 0, 8), Vector3(0, 0, 8)]
	)
	_add_enemy(
		Vector3(61, 0, 18),
		[Vector3.ZERO, Vector3(10, 0, 0), Vector3(10, 0, -10), Vector3(0, 0, -10)]
	)
	_add_enemy(
		Vector3(84, 0, 18),
		[Vector3.ZERO, Vector3(0, 0, -9), Vector3(-9, 0, -9), Vector3(-9, 0, 0)]
	)


func _add_enemy(world_position: Vector3, route: Array) -> void:
	var enemy := ENEMY_SCENE.instantiate() as EnemyController
	enemy.player_path = NodePath("../../Player")
	enemy.position = Vector3(
		world_position.x,
		_terrain_height(world_position.x, world_position.z),
		world_position.z
	)
	for point in route:
		enemy.patrol_points.append(Vector3(point))
	add_child(enemy)
	_set_distance_visibility(enemy, 145.0)


func _add_pickup(world_position: Vector3, kind: int, amount: int, weapon_index: int) -> void:
	var pickup := PICKUP_SCENE.instantiate() as WorldPickup
	pickup.kind = kind
	pickup.amount = amount
	pickup.weapon_index = weapon_index
	pickup.position = Vector3(
		world_position.x,
		_terrain_height(world_position.x, world_position.z),
		world_position.z
	)
	add_child(pickup)
	_set_distance_visibility(pickup, 115.0)


func _add_box(parent: Node3D, position: Vector3, size: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.position = position
	body.collision_layer = 1
	body.collision_mask = 1
	parent.add_child(body)
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	box_mesh.material = material
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = box_mesh
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)


func _set_distance_visibility(node: Node, distance: float) -> void:
	if node is GeometryInstance3D:
		node.visibility_range_end = distance
	for child in node.get_children():
		_set_distance_visibility(child, distance)


func _clamp01(value: float) -> float:
	return clampf(value, 0.0, 1.0)
