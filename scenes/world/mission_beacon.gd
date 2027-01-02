extends Area3D
class_name MissionBeacon

signal activated

var _activated := false
var _marker: MeshInstance3D
var _elapsed := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	body_entered.connect(_on_body_entered)

	var area_shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 5.0
	area_shape.shape = sphere
	add_child(area_shape)

	var marker_mesh := CylinderMesh.new()
	marker_mesh.top_radius = 0.12
	marker_mesh.bottom_radius = 0.12
	marker_mesh.height = 3.0
	marker_mesh.radial_segments = 8
	var marker_material := StandardMaterial3D.new()
	marker_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	marker_material.albedo_color = Color(0.15, 0.78, 0.9, 0.82)
	marker_material.emission_enabled = true
	marker_material.emission = Color(0.05, 0.45, 0.62, 1)
	marker_mesh.material = marker_material
	_marker = MeshInstance3D.new()
	_marker.mesh = marker_mesh
	_marker.position.y = 1.5
	add_child(_marker)


func _process(delta: float) -> void:
	_elapsed += delta
	_marker.rotation.y = _elapsed * 0.45
	_marker.position.y = 1.5 + sin(_elapsed * 1.8) * 0.12


func _on_body_entered(body: Node3D) -> void:
	if _activated or not body.is_in_group("players"):
		return
	_activated = true
	activated.emit()
