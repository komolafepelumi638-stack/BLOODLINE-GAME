extends Node

@onready var _hud: GameHUD = $"../HUD"
@onready var _beacon: MissionBeacon = $"../MissionBeacon"
@onready var _player_health: HealthComponent = $"../Player/Health"

var _mission_started := false
var _mission_finished := false
var _remaining_enemies := 0


func _ready() -> void:
	_beacon.activated.connect(_on_mission_activated)
	_player_health.died.connect(_on_player_died)
	call_deferred("_connect_enemies")
	_hud.show_status("OBJECTIVE: REACH THE ABANDONED SETTLEMENT")


func _connect_enemies() -> void:
	var enemies := get_tree().get_nodes_in_group("mission_enemies")
	_remaining_enemies = enemies.size()
	for enemy in enemies:
		if enemy.has_signal("defeated"):
			enemy.defeated.connect(_on_enemy_defeated)
	if _remaining_enemies == 0:
		_hud.show_status("MISSION COMPLETE")
		_mission_finished = true


func _on_mission_activated() -> void:
	if _mission_started or _mission_finished:
		return
	_mission_started = true
	_hud.show_status("MISSION: SECURE THE ABANDONED SETTLEMENT")
	if _remaining_enemies == 0:
		_complete_mission()


func _on_enemy_defeated(_enemy: Node) -> void:
	_remaining_enemies = maxi(_remaining_enemies - 1, 0)
	if _mission_started and _remaining_enemies == 0:
		_complete_mission()
	elif _mission_started:
		_hud.show_status("HOSTILES REMAINING: %d" % _remaining_enemies)


func _on_player_died() -> void:
	if _mission_finished:
		return
	_mission_finished = true
	_hud.show_status("MISSION FAILED")


func _complete_mission() -> void:
	_mission_finished = true
	_hud.show_status("MISSION COMPLETE - SETTLEMENT SECURED")
