extends CharacterBody3D
class_name EnemyController

signal defeated(enemy: Node)

@export var player_path: NodePath = NodePath("../Player")
@export var patrol_points: Array[Vector3] = []
@export_range(1.0, 50.0, 0.5) var detection_range := 18.0
@export_range(1.0, 20.0, 0.5) var attack_range := 8.0
@export_range(0.5, 10.0, 0.1) var movement_speed := 2.8
@export_range(1, 100, 1) var attack_damage := 8
@export_range(0.2, 5.0, 0.1) var attack_interval := 1.25
@export_range(0.2, 2.0, 0.1) var sensing_interval := 0.45
@export_range(0.5, 10.0, 0.1) var target_memory_duration := 3.5

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _attack_cooldown := 0.0
var _sensing_cooldown := 0.0
var _target_memory := 0.0
var _patrol_index := 0
var _patrol_origin := Vector3.ZERO
var _can_see_player := false
var _player: Node3D

@onready var _health: HealthComponent = $Health


func _ready() -> void:
	_player = get_node_or_null(player_path)
	_patrol_origin = global_position
	add_to_group("mission_enemies")
	_health.died.connect(_on_died)


func _physics_process(delta: float) -> void:
	_attack_cooldown = maxf(_attack_cooldown - delta, 0.0)
	_sensing_cooldown -= delta
	if _sensing_cooldown <= 0.0:
		_sensing_cooldown = sensing_interval
		_update_player_detection()

	if not is_instance_valid(_player):
		_apply_gravity(delta)
		move_and_slide()
		return

	var to_player := _player.global_position - global_position
	var distance := to_player.length()
	var planar_direction := Vector3(to_player.x, 0.0, to_player.z).normalized()
	if _target_memory > 0.0:
		_target_memory = maxf(_target_memory - delta, 0.0)
	if _target_memory <= 0.0:
		_patrol()
	elif distance <= attack_range and _can_see_player:
		velocity.x = 0.0
		velocity.z = 0.0
		if planar_direction.length_squared() > 0.001:
			rotation.y = atan2(-planar_direction.x, -planar_direction.z)
		if _attack_cooldown <= 0.0:
			_player.call("take_damage", attack_damage)
			_attack_cooldown = attack_interval
	else:
		velocity.x = planar_direction.x * movement_speed
		velocity.z = planar_direction.z * movement_speed
		rotation.y = atan2(-planar_direction.x, -planar_direction.z)

	_apply_gravity(delta)
	move_and_slide()


func take_damage(amount: int) -> void:
	_health.take_damage(amount)


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = 0.0


func _update_player_detection() -> void:
	if not is_instance_valid(_player):
		_can_see_player = false
		return
	var distance := global_position.distance_to(_player.global_position)
	_can_see_player = distance <= detection_range and _check_line_of_sight()
	if _can_see_player:
		_target_memory = target_memory_duration


func _check_line_of_sight() -> bool:
	var origin := global_position + Vector3.UP * 1.25
	var target := _player.global_position + Vector3.UP
	var query := PhysicsRayQueryParameters3D.create(origin, target, 0xFFFFFFFF, [get_rid()])
	var result := get_world_3d().direct_space_state.intersect_ray(query)
	return not result.is_empty() and result["collider"] == _player


func _patrol() -> void:
	if patrol_points.is_empty():
		velocity.x = 0.0
		velocity.z = 0.0
		return

	var target := _patrol_origin + patrol_points[_patrol_index]
	var direction := target - global_position
	direction.y = 0.0
	if direction.length() < 1.0:
		_patrol_index = (_patrol_index + 1) % patrol_points.size()
		return
	direction = direction.normalized()
	velocity.x = direction.x * movement_speed * 0.55
	velocity.z = direction.z * movement_speed * 0.55
	rotation.y = atan2(-direction.x, -direction.z)


func _on_died() -> void:
	defeated.emit(self)
	queue_free()
