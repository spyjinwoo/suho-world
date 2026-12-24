class_name Egg
extends Node3D
## 훔칠 수 있는 알. 점수와 색은 종류(kind)로 정해진다.

enum Kind { WHITE, BLUE, GOLD }

const VALUES: Dictionary[Kind, int] = {Kind.WHITE: 1, Kind.BLUE: 3, Kind.GOLD: 10}
const COLORS: Dictionary[Kind, Color] = {
	Kind.WHITE: Color("f7f3e8"), Kind.BLUE: Color("4cc2ff"), Kind.GOLD: Color("ffc21a")}

var kind := Kind.WHITE
## 지금 알이 속한 둥지. 가운데 둥지의 새 알이면 null.
var base: EggBase
## 들고 있는 캐릭터
var carrier: Actor
## 바닥에 떨어진 뒤 지난 시간. 떨어져 있지 않으면 -1
var dropped_time := -1.0
## 둥지에 놓여 있는 자리
var slot := -1

var value: int:
	get:
		return VALUES[kind]


func _ready() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = COLORS[kind]
	material.roughness = 0.35
	if kind == Kind.GOLD:
		material.emission_enabled = true
		material.emission = COLORS[kind]
		material.emission_energy_multiplier = 0.4
	($Shell as MeshInstance3D).material_override = material
	($Label as Label3D).text = "%d점" % value
