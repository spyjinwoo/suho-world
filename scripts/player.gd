class_name Player
extends CharacterBody3D
## 플레이어 조작: 이동, 달리기, 점프, 다시 태어나기.

signal died

@export var walk_speed := 7.0
@export var run_speed := 11.0
## 점프로 올라가는 높이(미터)
@export var jump_height := 2.3
@export var gravity := 30.0
@export var ground_acceleration := 60.0
@export var air_acceleration := 28.0
@export var turn_speed := 14.0
## 점프하지 않고 걸어서 올라갈 수 있는 턱의 높이
@export var step_height := 0.45
## 이 높이보다 아래로 떨어지면 다시 태어난다.
@export var fall_limit := -25.0

const COYOTE_TIME := 0.1
const JUMP_BUFFER_TIME := 0.12
const RESPAWN_DELAY := 0.7

var _spawn_position := Vector3.ZERO
var _spawn_yaw := 0.0
var _coyote := 0.0
var _jump_buffer := 0.0
var _is_dead := false

@onready var _character: BlockCharacter = $Character
@onready var camera_rig: CameraRig = $CameraRig


func _ready() -> void:
	_spawn_position = global_position
	_spawn_yaw = rotation.y


func _physics_process(delta: float) -> void:
	if _is_dead:
		return
	if global_position.y < fall_limit or Input.is_action_just_pressed("respawn"):
		die()
		return

	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	# 카메라가 보는 방향을 기준으로 움직인다.
	var direction := Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, camera_rig.yaw)
	var top_speed := run_speed if Input.is_action_pressed("run") else walk_speed
	var target := direction * top_speed
	var acceleration := ground_acceleration if is_on_floor() else air_acceleration
	var horizontal := Vector3(velocity.x, 0.0, velocity.z).move_toward(target, acceleration * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z

	if is_on_floor():
		_coyote = COYOTE_TIME
	else:
		_coyote -= delta
		velocity.y -= gravity * delta

	# 발판 끝을 살짝 지나서, 또는 착지 직전에 눌러도 점프가 되게 한다.
	# 누르고 있으면 계속 점프한다.
	_jump_buffer = JUMP_BUFFER_TIME if Input.is_action_pressed("jump") else _jump_buffer - delta
	if _jump_buffer > 0.0 and _coyote > 0.0:
		velocity.y = sqrt(2.0 * gravity * jump_height)
		_jump_buffer = 0.0
		_coyote = 0.0

	_step_up(direction, delta)
	move_and_slide()

	if direction.length_squared() > 0.01:
		var target_yaw := atan2(-direction.x, -direction.z)
		_character.rotation.y = lerp_angle(_character.rotation.y, target_yaw, 1.0 - exp(-turn_speed * delta))

	# 움직이는 발판의 속도는 빼고, 캐릭터가 스스로 걷는 속도만 애니메이션에 쓴다.
	_character.set_motion(horizontal.length(), not is_on_floor(), velocity.y)


## 낮은 턱이 앞을 막으면 그 위로 올려 준다.
func _step_up(direction: Vector3, delta: float) -> void:
	if not is_on_floor() or velocity.y > 0.0 or direction.length_squared() < 0.01:
		return
	var forward := Vector3(velocity.x, 0.0, velocity.z) * delta
	var hit := KinematicCollision3D.new()
	if not test_move(global_transform, forward, hit):
		return
	# 걸어 올라갈 수 있는 경사면은 move_and_slide가 처리한다.
	if hit.get_angle() <= floor_max_angle:
		return
	var raised := global_transform.translated(Vector3.UP * step_height)
	var probe := direction.normalized() * 0.15
	if test_move(global_transform, Vector3.UP * step_height) or test_move(raised, probe):
		return
	var landing := KinematicCollision3D.new()
	if not test_move(raised.translated(probe), Vector3.DOWN * step_height, landing):
		return
	var rise := step_height + landing.get_travel().y
	if rise > 0.01:
		global_position.y += rise


func set_spawn(new_position: Vector3, yaw: float) -> void:
	_spawn_position = new_position
	_spawn_yaw = yaw


func launch(speed: float) -> void:
	velocity.y = speed
	_coyote = 0.0
	_jump_buffer = 0.0


func die() -> void:
	if _is_dead:
		return
	_is_dead = true
	velocity = Vector3.ZERO
	_character.hide()
	died.emit()
	await get_tree().create_timer(RESPAWN_DELAY).timeout
	teleport(_spawn_position, _spawn_yaw)
	_character.show()
	_is_dead = false


func teleport(new_position: Vector3, yaw: float) -> void:
	global_position = new_position
	velocity = Vector3.ZERO
	_coyote = 0.0
	_jump_buffer = 0.0
	_character.rotation.y = yaw
	reset_physics_interpolation()
	camera_rig.snap(yaw)
