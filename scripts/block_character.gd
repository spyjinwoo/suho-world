@tool
class_name BlockCharacter
extends Node3D
## 블록 캐릭터의 겉모습과 움직임(서기, 걷기, 달리기, 점프, 손 흔들기).
## 색은 인스펙터에서 바꾼다. 캐릭터의 앞은 -Z 방향이다.

@export var skin_color := Color("ffd2a1"):
	set(value):
		skin_color = value
		_apply_colors()
@export var shirt_color := Color("e8453c"):
	set(value):
		shirt_color = value
		_apply_colors()
@export var pants_color := Color("2b4a8b"):
	set(value):
		pants_color = value
		_apply_colors()
@export var hair_color := Color("4a2f1d"):
	set(value):
		hair_color = value
		_apply_colors()
## 비워 두면 기본 웃는 얼굴을 쓴다.
@export var face: Texture2D:
	set(value):
		face = value
		_apply_face()
## 가만히 서 있을 때 손을 흔든다 (NPC용)
@export var waving := false

## 물건을 머리 위로 들고 있는 자세
var carrying := false
## 비틀거리는 자세
var dizzy := false

var _phase := 0.0
var _attack_left := 0.0
var _time := 0.0
var _speed := 0.0
var _airborne := false
var _rising := false

@onready var _body: Node3D = $Body
@onready var _head: Node3D = $Body/Head
@onready var _arm_l: Node3D = $Body/ArmL
@onready var _arm_r: Node3D = $Body/ArmR
@onready var _leg_l: Node3D = $LegL
@onready var _leg_r: Node3D = $LegR


func _ready() -> void:
	_apply_colors()
	_apply_face()


## 팔을 휘두르는 동작을 한 번 한다.
func play_attack() -> void:
	_attack_left = 0.35


## 바닥에 쓰러진다.
func fall_down() -> void:
	set_physics_process(false)
	var tween := create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(self, "rotation:x", PI / 2.0, 0.4)
	tween.tween_property(self, "position:y", 0.3, 0.4)


## 플레이어가 매 물리 프레임마다 현재 움직임을 알려 준다.
func set_motion(horizontal_speed: float, airborne: bool, vertical_speed: float) -> void:
	_speed = horizontal_speed
	_airborne = airborne
	_rising = vertical_speed > 0.0


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	var arm_l := 0.0
	var arm_r := 0.0
	var arm_r_side := 0.0
	var leg_l := 0.0
	var leg_r := 0.0
	var lean := 0.0
	var bob := 0.0

	if _airborne:
		var reach := 2.7 if _rising else 2.2
		arm_l = reach
		arm_r = reach
		leg_l = 0.35
		leg_r = -0.35
	elif _speed > 0.3:
		_phase += _speed * 1.45 * delta
		var amount := clampf(_speed / 7.0, 0.3, 1.25)
		var swing := sin(_phase) * 0.85 * amount
		leg_l = swing
		leg_r = -swing
		arm_l = -swing
		arm_r = swing
		lean = -0.07 * amount
		bob = absf(cos(_phase)) * 0.05 * amount
	else:
		_phase = 0.0
		arm_l = sin(_time * 1.8) * 0.04
		arm_r = -arm_l
		if waving:
			arm_r = 0.0
			arm_r_side = 2.6 + sin(_time * 7.0) * 0.3

	if carrying:
		arm_l = 2.9
		arm_r = 2.9
		arm_r_side = 0.0
	if dizzy:
		lean = 0.25 + sin(_time * 14.0) * 0.12
		arm_l = 0.8 + sin(_time * 16.0) * 0.4
		arm_r = 0.8 - sin(_time * 16.0) * 0.4
	if _attack_left > 0.0:
		_attack_left -= delta
		arm_r = 2.8 if _attack_left > 0.2 else 0.5

	var blend := 1.0 - exp(-18.0 * delta)
	_arm_l.rotation.x = lerpf(_arm_l.rotation.x, arm_l, blend)
	_arm_r.rotation.x = lerpf(_arm_r.rotation.x, arm_r, blend)
	_arm_r.rotation.z = lerpf(_arm_r.rotation.z, arm_r_side, blend)
	_leg_l.rotation.x = lerpf(_leg_l.rotation.x, leg_l, blend)
	_leg_r.rotation.x = lerpf(_leg_r.rotation.x, leg_r, blend)
	_body.rotation.x = lerpf(_body.rotation.x, lean, blend)
	_body.position.y = lerpf(_body.position.y, 0.72 + bob, blend)
	_head.rotation.x = -_body.rotation.x


func _apply_face() -> void:
	if not is_node_ready() or face == null:
		return
	var material := ($Body/Head/Face as MeshInstance3D).material_override.duplicate() as StandardMaterial3D
	material.albedo_texture = face
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	($Body/Head/Face as MeshInstance3D).material_override = material


func _apply_colors() -> void:
	if not is_node_ready():
		return
	_paint(["Body/Head/Mesh", "Body/ArmL/Hand", "Body/ArmR/Hand"], skin_color)
	_paint(["Body/Torso", "Body/ArmL/Sleeve", "Body/ArmR/Sleeve"], shirt_color)
	_paint(["LegL/Mesh", "LegR/Mesh"], pants_color)
	_paint(["Body/Head/HairTop", "Body/Head/HairBack"], hair_color)


func _paint(paths: Array[String], paint_color: Color) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = paint_color
	material.roughness = 0.6
	for path in paths:
		(get_node(path) as MeshInstance3D).material_override = material
