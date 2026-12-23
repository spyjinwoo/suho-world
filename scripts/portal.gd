class_name Portal
extends Area3D
## 들어가면 destination 위치로 순간이동한다.

@export var destination := Vector3(0, 0.5, 0)


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		(body as Player).teleport(destination, 0.0)
