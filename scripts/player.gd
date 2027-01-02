extends CharacterBody3D

const WALK_SPEED := 4.5
const RUN_SPEED := 7.0
const JUMP_VELOCITY := 5.5
const TURN_SPEED := 10.0
const CAMERA_DEFAULT_POSITION := Vector3(0.0, 1.1, 5.5)
const CAMERA_AIM_POSITION := Vector3(0.68, 0.72, 3.0)
const CAMERA_FIRST_PERSON_POSITION := Vector3(0.0, 0.48, 0.08)

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _mobile_movement := Vector2.ZERO
var _mobile_sprinting := false
var _mobile_jump_requested := false
var _mobile_shooting := false
var _mobile_aiming := false
var _camera_recoil := 0.0
var _active_weapon_index := 0
var _is_first_person := false
var _is_dead := false
var _weapons: Array[WeaponController] = []

@onready var _camera: Camera3D = $"../CameraRig/Camera3D"
@onready var _camera_rig: Node3D = $"../CameraRig"
@onready var _player_mesh: MeshInstance3D = $PlayerMesh
@onready var _health: HealthComponent = $Health
@onready var _hud: GameHUD = $"../HUD"
@onready var _weapon_slots: Node3D = $WeaponSlots


func _ready() -> void:
	_hud.movement_input_changed.connect(_on_mobile_movement_changed)
	_hud.sprint_changed.connect(_on_mobile_sprint_changed)
	_hud.jump_pressed.connect(_on_mobile_jump_pressed)
	_hud.shoot_changed.connect(_on_mobile_shoot_changed)
	_hud.aim_changed.connect(_on_mobile_aim_changed)
	_hud.reload_requested.connect(_on_reload_requested)
	_hud.weapon_switch_requested.connect(_on_weapon_switch_requested)
	_hud.view_switch_requested.connect(_on_view_switch_requested)
	_health.health_changed.connect(_on_health_changed)
	_health.died.connect(_on_player_died)

	for child in _weapon_slots.get_children():
		if child is WeaponController:
			var weapon := child as WeaponController
			_weapons.append(weapon)
			weapon.configure(self, _camera)
			weapon.ammo_changed.connect(_on_weapon_ammo_changed.bind(weapon))
			weapon.shot_fired.connect(_on_weapon_fired)

	_on_health_changed(_health.current_health, _health.maximum_health)
	if not _weapons.is_empty():
		_select_weapon(0)


func _process(delta: float) -> void:
	if _is_dead:
		return

	_camera_rig.global_position = global_position + Vector3.UP * 1.35
	_update_camera(delta)
	_update_weapon_view()
	_process_combat_input()


func _physics_process(delta: float) -> void:
	if _is_dead:
		return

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
	if not _weapons.is_empty() and (_mobile_shooting or Input.is_action_pressed("shoot")):
		_weapons[_active_weapon_index].try_fire()


func take_damage(amount: int) -> void:
	if not _is_dead:
		_health.take_damage(amount)


func apply_pickup(kind: int, amount: int, weapon_index: int) -> bool:
	if _is_dead or amount <= 0:
		return false

	match kind:
		0:
			var total_added := 0
			for weapon in _weapons:
				total_added += weapon.add_reserve_ammo(amount)
			return total_added > 0
		1:
			var previous_health := _health.current_health
			_health.heal(amount)
			return _health.current_health > previous_health
		2:
			if weapon_index < 0 or weapon_index >= _weapons.size():
				return false
			var ammo_added := _weapons[weapon_index].add_reserve_ammo(amount)
			_select_weapon(weapon_index)
			return ammo_added > 0
	return false


func _process_combat_input() -> void:
	if Input.is_action_just_pressed("view_toggle"):
		_toggle_view()
	if Input.is_action_just_pressed("weapon_next"):
		_select_weapon(_active_weapon_index + 1)
	if Input.is_action_just_pressed("weapon_rifle"):
		_select_weapon(0)
	if Input.is_action_just_pressed("weapon_sidearm"):
		_select_weapon(1)
	if Input.is_action_just_pressed("reload"):
		_on_reload_requested()


func _update_camera(delta: float) -> void:
	var target_position := CAMERA_DEFAULT_POSITION
	var target_pitch := -13.0
	if _is_first_person:
		target_position = CAMERA_FIRST_PERSON_POSITION
		target_pitch = -4.0
	elif _is_aiming():
		target_position = CAMERA_AIM_POSITION
		target_pitch = -8.0

	var blend := minf(delta * 9.0, 1.0)
	_camera.position = _camera.position.lerp(target_position, blend)
	var pitch_with_recoil := deg_to_rad(target_pitch + _camera_recoil)
	_camera.rotation.x = lerpf(_camera.rotation.x, pitch_with_recoil, blend)
	_camera.fov = lerpf(_camera.fov, 58.0 if _is_aiming() else 74.0, blend)
	_camera_recoil = move_toward(_camera_recoil, 0.0, delta * 9.0)
	_player_mesh.visible = not _is_first_person


func _is_aiming() -> bool:
	return _mobile_aiming or Input.is_action_pressed("aim")


func _update_weapon_view() -> void:
	if _weapons.is_empty():
		return
	var weapon := _weapons[_active_weapon_index]
	if _is_first_person:
		var camera_offset := Transform3D(Basis.IDENTITY, Vector3(0.3, -0.24, -0.62))
		weapon.set_view_transform(_camera.global_transform * camera_offset)
	else:
		weapon.restore_third_person_transform()


func _select_weapon(index: int) -> void:
	if _weapons.is_empty():
		return
	_active_weapon_index = posmod(index, _weapons.size())
	for weapon_index in _weapons.size():
		var weapon := _weapons[weapon_index]
		weapon.set_active(weapon_index == _active_weapon_index)
		if weapon_index == _active_weapon_index:
			weapon.restore_third_person_transform()
			_on_weapon_ammo_changed(weapon.current_ammo, weapon.reserve_ammo, weapon.is_reloading, weapon)


func _toggle_view() -> void:
	_is_first_person = not _is_first_person


func _on_weapon_ammo_changed(
	current_ammo: int,
	reserve_ammo: int,
	is_reloading: bool,
	weapon: WeaponController
) -> void:
	if weapon == _weapons[_active_weapon_index]:
		_hud.update_ammo(weapon.weapon_name, current_ammo, reserve_ammo, is_reloading)


func _on_weapon_fired() -> void:
	_camera_recoil = minf(_camera_recoil + 1.2, 5.0)


func _on_health_changed(current_health: int, maximum_health: int) -> void:
	_hud.update_health(current_health, maximum_health)


func _on_player_died() -> void:
	_is_dead = true
	_mobile_movement = Vector2.ZERO
	_mobile_shooting = false
	_hud.show_status("YOU ARE DOWN")


func _on_mobile_movement_changed(value: Vector2) -> void:
	_mobile_movement = value


func _on_mobile_sprint_changed(is_sprinting: bool) -> void:
	_mobile_sprinting = is_sprinting


func _on_mobile_jump_pressed() -> void:
	_mobile_jump_requested = true


func _on_mobile_shoot_changed(is_shooting: bool) -> void:
	_mobile_shooting = is_shooting


func _on_mobile_aim_changed(is_aiming: bool) -> void:
	_mobile_aiming = is_aiming


func _on_reload_requested() -> void:
	if not _weapons.is_empty():
		_weapons[_active_weapon_index].request_reload()


func _on_weapon_switch_requested() -> void:
	_select_weapon(_active_weapon_index + 1)


func _on_view_switch_requested() -> void:
	_toggle_view()
