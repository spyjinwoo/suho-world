@tool
class_name Lava
extends Area3D
## 닿으면 마지막 체크포인트로 돌아가는 위험 블록.

@export var size := Vector3(4, 0.4, 1.5):
	set(value):
		size = value.max(Vector3.ONE * 0.05)
		_rebuild()


func _ready() -> void:
	_rebuild()
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body_entered)


func _rebuild() -> void:
	if not is_node_ready():
		return
	var mesh := BoxMesh.new()
	mesh.size = size
	($Mesh as MeshInstance3D).mesh = mesh
	var shape := BoxShape3D.new()
	shape.size = size
	($Collision as CollisionShape3D).shape = shape


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		(body as Player).die()
