class_name Player
extends Actor
## 플레이어 조작: 이동, 달리기, 점프, 다시 태어나기.

signal died

@export var walk_speed := 7.0
@export var run_speed := 11.0
## 점프로 올라가는 높이(미터)
@export var jump_height := 2.3
@export var ground_acceleration := 60.0
@export var air_acceleration := 28.0
@export var turn_speed := 14.0
## 점프하지 않고 걸어서 올라갈 수 있는 턱의 높이
@export var step_height := 0.45
## 이 높이보다 아래로 떨어지면 다시 태어난다.
@export var fall_limit := -25.0
## 끄면 R 키(다시 버튼)를 쓸 수 없다.
@export var can_restart := true

const COYOTE_TIME := 0.1
const JUMP_BUFFER_TIME := 0.12
const RESPAWN_DELAY := 0.7

## 게임 스크립트가 바꾸는 값
var speed_scale := 1.0
var can_run := true
var frozen := false
## 지금 달리는 중인지 (읽기 전용)
var is_running := false

var _spawn_position := Vector3.ZERO
var _spawn_yaw := 0.0
var _coyote := 0.0
var _jump_buffer := 0.0
var _is_dead := false

@onready var camera_rig: CameraRig = $CameraRig


func _ready() -> void:
	_spawn_position = global_position
	_spawn_yaw = rotation.y


func _physics_process(delta: float) -> void:
	if _is_dead:
		return
	_tick_stun(delta)
	if global_position.y < fall_limit or (can_restart and Input.is_action_just_pressed("respawn")):
		die()
		return

	var can_act := not frozen and not is_stunned()
	var input := Vector2.ZERO
	if can_act:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	# 카메라가 보는 방향을 기준으로 움직인다.
	var direction := Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, camera_rig.yaw)
	is_running = can_run and Input.is_action_pressed("run") and direction.length() > 0.1
	var target := direction * (run_speed if is_running else walk_speed) * speed_scale
	var acceleration := ground_acceleration if is_on_floor() else air_acceleration
	if is_stunned():
		acceleration = 12.0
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
	_jump_buffer = JUMP_BUFFER_TIME if can_act and Input.is_action_pressed("jump") else _jump_buffer - delta
	if _jump_buffer > 0.0 and _coyote > 0.0:
		velocity.y = sqrt(2.0 * gravity * jump_height)
		_jump_buffer = 0.0
		_coyote = 0.0

	_step_up(direction, delta)
	move_and_slide()

	_face(direction, turn_speed, delta)

	# 움직이는 발판의 속도는 빼고, 캐릭터가 스스로 걷는 속도만 애니메이션에 쓴다.
	character.set_motion(horizontal.length(), not is_on_floor(), velocity.y)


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
	character.hide()
	died.emit()
	await get_tree().create_timer(RESPAWN_DELAY).timeout
	teleport(_spawn_position, _spawn_yaw)
	character.show()
	_is_dead = false


func teleport(new_position: Vector3, yaw: float) -> void:
	global_position = new_position
	velocity = Vector3.ZERO
	_coyote = 0.0
	_jump_buffer = 0.0
	character.rotation.y = yaw
	reset_physics_interpolation()
	camera_rig.snap(yaw)
