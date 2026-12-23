class_name JumpPad
extends Area3D
## 밟으면 위로 튕겨 올라가는 발판.

@export var launch_speed := 22.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		(body as Player).launch(launch_speed)
