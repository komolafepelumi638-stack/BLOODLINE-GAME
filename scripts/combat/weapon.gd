extends Node3D
class_name WeaponController

signal ammo_changed(current_ammo: int, reserve_ammo: int, is_reloading: bool)
signal shot_fired

@export var weapon_name := "Rifle"
@export_range(1, 120, 1) var magazine_capacity := 30
@export_range(0, 999, 1) var reserve_ammo := 90
@export_range(1, 200, 1) var damage := 22
@export_range(0.5, 30.0, 0.1) var shots_per_second := 8.0
@export_range(0.1, 6.0, 0.1) var reload_duration := 1.4
@export_range(10.0, 500.0, 1.0) var effective_range := 120.0
@export var shot_sound: AudioStream

var current_ammo := 0
var is_reloading := false
var _shooter: Node3D
var _aim_camera: Camera3D
var _cooldown := 0.0
var _reload_time_left := 0.0
var _flash_time_left := 0.0
var _recoil_offset := 0.0
var _third_person_transform: Transform3D
var _base_model_position := Vector3.ZERO

@onready var _weapon_model: Node3D = $WeaponModel
@onready var _muzzle_flash: Node3D = $MuzzleFlash
@onready var _shot_audio: AudioStreamPlayer3D = $ShotAudio


func _ready() -> void:
	current_ammo = magazine_capacity
	_third_person_transform = transform
	_base_model_position = _weapon_model.position
	_muzzle_flash.visible = false
	_shot_audio.stream = shot_sound if shot_sound != null else _create_shot_sound()
	ammo_changed.emit(current_ammo, reserve_ammo, false)


func _process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	_recoil_offset = move_toward(_recoil_offset, 0.0, delta * 0.55)
	_weapon_model.position = _base_model_position + Vector3(0.0, 0.0, _recoil_offset)

	if _flash_time_left > 0.0:
		_flash_time_left -= delta
		if _flash_time_left <= 0.0:
			_muzzle_flash.visible = false

	if is_reloading:
		_reload_time_left -= delta
		if _reload_time_left <= 0.0:
			var rounds_to_load := mini(magazine_capacity - current_ammo, reserve_ammo)
			current_ammo += rounds_to_load
			reserve_ammo -= rounds_to_load
			is_reloading = false
			ammo_changed.emit(current_ammo, reserve_ammo, false)


func configure(shooter: Node3D, aim_camera: Camera3D) -> void:
	_shooter = shooter
	_aim_camera = aim_camera


func set_active(is_active: bool) -> void:
	visible = is_active


func set_view_transform(view_transform: Transform3D) -> void:
	global_transform = view_transform


func restore_third_person_transform() -> void:
	transform = _third_person_transform


func try_fire() -> void:
	if not visible or is_reloading or _cooldown > 0.0:
		return
	if current_ammo <= 0:
		request_reload()
		return
	if _shooter == null or _aim_camera == null:
		return

	current_ammo -= 1
	_cooldown = 1.0 / shots_per_second
	_recoil_offset = 0.08
	_flash_time_left = 0.055
	_muzzle_flash.visible = true
	_shot_audio.play()
	ammo_changed.emit(current_ammo, reserve_ammo, false)
	shot_fired.emit()
	_raycast_shot()


func request_reload() -> void:
	if is_reloading or current_ammo >= magazine_capacity or reserve_ammo <= 0:
		return

	is_reloading = true
	_reload_time_left = reload_duration
	ammo_changed.emit(current_ammo, reserve_ammo, true)


func add_reserve_ammo(amount: int) -> int:
	if amount <= 0:
		return 0
	var previous_ammo := reserve_ammo
	reserve_ammo = mini(reserve_ammo + amount, 999)
	if reserve_ammo != previous_ammo:
		ammo_changed.emit(current_ammo, reserve_ammo, is_reloading)
	return reserve_ammo - previous_ammo


func _raycast_shot() -> void:
	var viewport_size := _aim_camera.get_viewport().get_visible_rect().size
	var screen_center := viewport_size * 0.5
	var ray_origin := _aim_camera.project_ray_origin(screen_center)
	var ray_direction := _aim_camera.project_ray_normal(screen_center)
	var ray_end := ray_origin + ray_direction * effective_range
	var query := PhysicsRayQueryParameters3D.create(
		ray_origin,
		ray_end,
		0xFFFFFFFF,
		[_shooter.get_rid()]
	)
	var result := get_world_3d().direct_space_state.intersect_ray(query)
	if result.is_empty():
		return

	var hit_position: Vector3 = result["position"]
	_spawn_hit_effect(hit_position)
	var collider: Object = result["collider"]
	if collider.has_method("take_damage"):
		collider.call("take_damage", damage)


func _spawn_hit_effect(hit_position: Vector3) -> void:
	var effect := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.075
	sphere.height = 0.15
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(1.0, 0.48, 0.12, 1.0)
	material.emission_enabled = true
	material.emission = Color(1.0, 0.25, 0.035, 1.0)
	sphere.material = material
	effect.mesh = sphere
	effect.global_position = hit_position

	var effect_parent := get_tree().current_scene
	if effect_parent == null:
		effect_parent = get_tree().root
	effect_parent.add_child(effect)
	var tween := get_tree().create_tween()
	tween.tween_property(effect, "scale", Vector3.ZERO, 0.16)
	tween.tween_callback(effect.queue_free)


func _create_shot_sound() -> AudioStreamWAV:
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_8_BITS
	sound.mix_rate = 11025
	var frame_count := 992
	var samples := PackedByteArray()
	samples.resize(frame_count)
	for frame in frame_count:
		var time := float(frame) / float(sound.mix_rate)
		var envelope := exp(-time * 38.0)
		var tone := sin(TAU * 128.0 * time) * 0.58 + sin(TAU * 73.0 * time) * 0.42
		samples[frame] = clampi(roundi(128.0 + tone * envelope * 54.0), 0, 255)
	sound.data = samples
	return sound
