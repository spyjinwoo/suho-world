class_name Coin
extends Area3D

signal collected

@export var spin_speed := 2.5


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	rotate_y(spin_speed * delta)


func _on_body_entered(body: Node3D) -> void:
	if not body is Player:
		return
	set_deferred("monitoring", false)
	collected.emit()
	var tween := create_tween()
	tween.tween_property($Mesh, "scale", Vector3.ZERO, 0.15)
	tween.tween_callback(queue_free)
