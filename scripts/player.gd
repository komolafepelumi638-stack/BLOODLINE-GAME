extends CharacterBody3D

const WALK_SPEED := 4.5
const RUN_SPEED := 7.0
const JUMP_VELOCITY := 5.5
const TURN_SPEED := 10.0

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _mobile_movement := Vector2.ZERO
var _mobile_sprinting := false
var _mobile_jump_requested := false

@onready var _camera: Camera3D = $"../CameraRig/Camera3D"
@onready var _camera_rig: Node3D = $"../CameraRig"


func _ready() -> void:
	var hud := get_node_or_null("../HUD")
	if hud != null:
		hud.connect("movement_input_changed", _on_mobile_movement_changed)
		hud.connect("sprint_changed", _on_mobile_sprint_changed)
		hud.connect("jump_pressed", _on_mobile_jump_pressed)


func _physics_process(delta: float) -> void:
	_camera_rig.global_position = global_position + Vector3.UP * 1.35
	var keyboard_input := Input.get_vector(
		"move_left",
		"move_right",
		"move_forward",
		"move_back"
	)
	var input_vector := (keyboard_input + _mobile_movement).limit_length(1.0)
	var camera_basis := _camera.global_basis
	var move_direction := camera_basis.x * input_vector.x + camera_basis.z * input_vector.y
	move_direction.y = 0.0
	move_direction = move_direction.normalized()

	var is_sprinting := _mobile_sprinting or Input.is_action_pressed("sprint")
	var speed := RUN_SPEED if is_sprinting else WALK_SPEED
	velocity.x = move_direction.x * speed
	velocity.z = move_direction.z * speed

	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif _mobile_jump_requested or Input.is_action_just_pressed("jump"):
		velocity.y = JUMP_VELOCITY
	_mobile_jump_requested = false

	if move_direction.length_squared() > 0.001:
		var target_yaw := atan2(-move_direction.x, -move_direction.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, TURN_SPEED * delta)

	move_and_slide()


func _on_mobile_movement_changed(value: Vector2) -> void:
	_mobile_movement = value


func _on_mobile_sprint_changed(is_sprinting: bool) -> void:
	_mobile_sprinting = is_sprinting


func _on_mobile_jump_pressed() -> void:
	_mobile_jump_requested = true
