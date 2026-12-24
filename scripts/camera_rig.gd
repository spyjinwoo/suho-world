class_name CameraRig
extends SpringArm3D
## 3인칭 카메라. 오른쪽 버튼을 누르고 끌면 회전, 휠로 확대/축소.
## SpringArm3D라서 벽에 부딪히면 자동으로 캐릭터 쪽으로 당겨진다.

@export var mouse_sensitivity := 0.005
@export var stick_sensitivity := 2.8
@export var min_distance := 3.0
@export var max_distance := 18.0
@export var head_height := 1.6
@export var follow_speed := 18.0

var yaw := 0.0
var pitch := -0.35

var _distance := 8.0
var _drag_start := Vector2.ZERO

@onready var _target: Node3D = get_parent()


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_excluded_object((_target as CollisionObject3D).get_rid())
	spring_length = _distance
	snap(_target.global_rotation.y)
	App.portrait_changed.connect(_set_portrait)
	_set_portrait(App.is_portrait)


func snap(new_yaw: float) -> void:
	yaw = new_yaw
	global_position = _target.global_position + Vector3.UP * head_height
	rotation = Vector3(pitch, yaw, 0.0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		match button.button_index:
			MOUSE_BUTTON_RIGHT:
				if button.pressed:
					_drag_start = button.position
					Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
				else:
					_release_mouse()
			MOUSE_BUTTON_WHEEL_UP:
				zoom(-1.0)
			MOUSE_BUTTON_WHEEL_DOWN:
				zoom(1.0)
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion := event as InputEventMouseMotion
		turn(-motion.relative.x * mouse_sensitivity, -motion.relative.y * mouse_sensitivity)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_release_mouse()


func _process(delta: float) -> void:
	var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	turn(-stick.x * stick_sensitivity * delta, -stick.y * stick_sensitivity * delta)
	rotation = Vector3(pitch, yaw, 0.0)
	var goal := _target.get_global_transform_interpolated().origin + Vector3.UP * head_height
	global_position = global_position.lerp(goal, 1.0 - exp(-follow_speed * delta))
	spring_length = lerpf(spring_length, _distance, 1.0 - exp(-12.0 * delta))


func _set_portrait(portrait: bool) -> void:
	($Camera as Camera3D).fov = 85.0 if portrait else 65.0


func turn(yaw_amount: float, pitch_amount: float) -> void:
	yaw = wrapf(yaw + yaw_amount, -PI, PI)
	pitch = clampf(pitch + pitch_amount, -1.35, 0.6)


func zoom(amount: float) -> void:
	_distance = clampf(_distance + amount, min_distance, max_distance)


func _release_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	# 웹 브라우저는 마우스 위치를 옮길 수 없다.
	if not OS.has_feature("web"):
		Input.warp_mouse(_drag_start)
