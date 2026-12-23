class_name Checkpoint
extends Area3D
## 밟으면 다시 태어나는 위치가 여기로 바뀐다.

signal activated(message: String)

@export var message := "체크포인트!"
@export var active_color := Color("3ddc84")

var _is_active := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if not body is Player:
		return
	(body as Player).set_spawn(global_position + Vector3.UP * 0.2, global_rotation.y)
	if _is_active:
		return
	_is_active = true
	var material := StandardMaterial3D.new()
	material.albedo_color = active_color
	material.emission_enabled = true
	material.emission = active_color
	material.emission_energy_multiplier = 0.4
	($Pad as MeshInstance3D).material_override = material
	activated.emit(message)
