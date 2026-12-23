@tool
class_name Block
extends StaticBody3D
## 월드를 만드는 기본 블록. 인스펙터에서 크기와 색만 바꾸면 된다.

const BLOCK_SHADER := preload("res://shaders/block.gdshader")

@export var size := Vector3(4, 1, 4):
	set(value):
		size = value.max(Vector3.ONE * 0.05)
		_rebuild()
@export var color := Color("9aa3ad"):
	set(value):
		color = value
		_rebuild()
## 윗면의 동그란 돌기 무늬
@export var studs := true:
	set(value):
		studs = value
		_rebuild()


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_node_ready():
		return
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = make_material(color, size, studs)
	($Mesh as MeshInstance3D).mesh = mesh
	var shape := BoxShape3D.new()
	shape.size = size
	($Collision as CollisionShape3D).shape = shape


static func make_material(block_color: Color, block_size: Vector3, with_studs: bool) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = BLOCK_SHADER
	material.set_shader_parameter("color", block_color)
	material.set_shader_parameter("block_size", block_size)
	material.set_shader_parameter("studs", 1.0 if with_studs else 0.0)
	return material
