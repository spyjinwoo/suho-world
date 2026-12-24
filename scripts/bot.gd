class_name Bot
extends Actor
## 길을 찾아 움직이는 봇. 무엇을 할지는 각 게임 스크립트가 정한다.

const REPATH_TIME := 0.25

@export var acceleration := 45.0

## 게임 스크립트가 바꾸는 값
var speed := 6.0
var frozen := false

var _target := Vector3.ZERO
var _has_target := false
var _repath := 0.0
var _stuck_time := 0.0
var _sidestep := 0.0

@onready var _agent: NavigationAgent3D = $Agent


func _ready() -> void:
	# 봇마다 다른 프레임에 길을 찾게 해서 한꺼번에 몰리지 않게 한다.
	_repath = randf() * REPATH_TIME


func go_to(point: Vector3) -> void:
	_target = point
	_has_target = true


func stop() -> void:
	_has_target = false


func _physics_process(delta: float) -> void:
	_tick_stun(delta)
	var direction := Vector3.ZERO
	if _has_target and not frozen and not is_stunned():
		direction = _next_direction(delta)
	var goal := direction * speed
	var rate := 12.0 if is_stunned() else acceleration
	var horizontal := Vector3(velocity.x, 0.0, velocity.z).move_toward(goal, rate * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	velocity.y = 0.0 if is_on_floor() else velocity.y - gravity * delta
	move_and_slide()
	_check_stuck(direction, delta)
	_face(direction, 12.0, delta)
	character.set_motion(horizontal.length(), not is_on_floor(), velocity.y)


func _next_direction(delta: float) -> Vector3:
	_repath -= delta
	if _repath <= 0.0:
		_repath = REPATH_TIME
		_agent.target_position = _target
	var offset := _target - global_position
	offset.y = 0.0
	if offset.length() < 0.4:
		return Vector3.ZERO
	var step := _agent.get_next_path_position() - global_position
	step.y = 0.0
	if step.length() < 0.05:
		return Vector3.ZERO
	var direction := step.normalized()
	if _sidestep > 0.0:
		_sidestep -= delta
		direction = direction.rotated(Vector3.UP, 1.2)
	return direction


## 모서리에 걸리면 잠깐 옆으로 비켜 간다.
func _check_stuck(direction: Vector3, delta: float) -> void:
	if direction == Vector3.ZERO or get_real_velocity().length() > speed * 0.2:
		_stuck_time = 0.0
		return
	_stuck_time += delta
	if _stuck_time > 0.5:
		_stuck_time = 0.0
		_sidestep = 0.35
