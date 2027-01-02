extends StaticBody3D

const WALL_COLOR := Color(0.39, 0.4, 0.36, 1.0)


func _ready() -> void:
	_add_box("Floor", Vector3(0, 0.0, 0), Vector3(10, 0.12, 8))
	_add_box("BackWall", Vector3(0, 1.65, -3.85), Vector3(10, 3.3, 0.3))
	_add_box("LeftWall", Vector3(-4.85, 1.65, 0), Vector3(0.3, 3.3, 8))
	_add_box("RightWall", Vector3(4.85, 1.65, 0), Vector3(0.3, 3.3, 8))
	_add_box("FrontLeft", Vector3(-3.3, 1.65, 3.85), Vector3(3.4, 3.3, 0.3))
	_add_box("FrontRight", Vector3(3.3, 1.65, 3.85), Vector3(3.4, 3.3, 0.3))
	_add_box("DoorHeader", Vector3(0, 3.0, 3.85), Vector3(3.3, 0.6, 0.3))
	_add_box("Roof", Vector3(0, 3.4, 0), Vector3(10.6, 0.35, 8.6))


func _add_box(label: String, local_position: Vector3, box_size: Vector3) -> void:
	var mesh := BoxMesh.new()
	mesh.size = box_size
	var material := StandardMaterial3D.new()
	material.albedo_color = WALL_COLOR
	material.roughness = 0.93
	mesh.material = material

	var visual := MeshInstance3D.new()
	visual.name = label
	visual.position = local_position
	visual.mesh = mesh
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(visual)

	var shape := BoxShape3D.new()
	shape.size = box_size
	var collision := CollisionShape3D.new()
	collision.name = "%sCollision" % label
	collision.position = local_position
	collision.shape = shape
	add_child(collision)
