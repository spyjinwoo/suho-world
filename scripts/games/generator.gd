class_name Generator
extends Node3D
## 옆에서 "수리"를 누르고 있으면 고쳐지는 발전기.

signal repaired

const REPAIR_RANGE := 3.2

var progress := 0.0
var is_done := false

@onready var _label: Label3D = $Label
@onready var _light: OmniLight3D = $Light
@onready var _lamp: MeshInstance3D = $Lamp


func _ready() -> void:
	_update_look()


func is_near(point: Vector3) -> bool:
	return point.distance_to(global_position) < REPAIR_RANGE


## amount: 1.0이면 전부 고친 것
func repair(amount: float) -> void:
	if is_done:
		return
	progress = minf(progress + amount, 1.0)
	is_done = progress >= 1.0
	_update_look()
	if is_done:
		repaired.emit()


func _update_look() -> void:
	var light_color := Color("4ade80") if is_done else Color("ffb020")
	_label.text = "완료!" if is_done else "발전기 %d%%" % int(progress * 100.0)
	_light.light_color = light_color
	var material := StandardMaterial3D.new()
	material.albedo_color = light_color
	material.emission_enabled = true
	material.emission = light_color
	material.emission_energy_multiplier = 1.5
	_lamp.material_override = material
