extends Node
class_name HealthComponent

signal health_changed(current_health: int, maximum_health: int)
signal died

@export_range(1, 10000, 1) var maximum_health := 100

var current_health := 100


func _ready() -> void:
	current_health = maximum_health
	health_changed.emit(current_health, maximum_health)


func take_damage(amount: int) -> void:
	if amount <= 0 or current_health <= 0:
		return

	current_health = maxi(current_health - amount, 0)
	health_changed.emit(current_health, maximum_health)
	if current_health == 0:
		died.emit()


func heal(amount: int) -> void:
	if amount <= 0 or current_health <= 0:
		return

	current_health = mini(current_health + amount, maximum_health)
	health_changed.emit(current_health, maximum_health)
