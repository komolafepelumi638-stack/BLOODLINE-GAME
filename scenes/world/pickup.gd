extends Area3D
class_name WorldPickup

enum PickupKind { AMMO, HEALTH, WEAPON }

@export var kind: PickupKind = PickupKind.AMMO
@export_range(1, 1000, 1) var amount := 30
@export var weapon_index := 0

var _mesh: MeshInstance3D
var _elapsed := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	body_entered.connect(_on_body_entered)

	var collision := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.1
	collision.shape = sphere
	add_child(collision)

	_mesh = MeshInstance3D.new()
	var visual := CylinderMesh.new()
	visual.top_radius = 0.42
	visual.bottom_radius = 0.42
	visual.height = 0.65
	visual.radial_segments = 8
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	match kind:
		PickupKind.AMMO:
			material.albedo_color = Color(0.88, 0.65, 0.16, 1)
		PickupKind.HEALTH:
			material.albedo_color = Color(0.72, 0.18, 0.18, 1)
		PickupKind.WEAPON:
			material.albedo_color = Color(0.18, 0.58, 0.74, 1)
	visual.material = material
	_mesh.mesh = visual
	_mesh.position.y = 0.75
	add_child(_mesh)


func _process(delta: float) -> void:
	_elapsed += delta
	_mesh.rotation.y = _elapsed * 0.8
	_mesh.position.y = 0.75 + sin(_elapsed * 2.0) * 0.08


func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group("players") or not body.has_method("apply_pickup"):
		return
	if body.call("apply_pickup", int(kind), amount, weapon_index):
		queue_free()
