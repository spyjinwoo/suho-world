class_name TouchControls
extends Control
## 휴대폰용 터치 조작. 화면을 처음 터치하면 나타난다.
## 왼쪽: 조이스틱(끝까지 밀면 달리기) / 오른쪽: 점프 버튼 / 빈 곳 끌기: 시점 / 두 손가락: 확대

signal shown

const STICK_RADIUS := 95.0
const KNOB_RADIUS := 42.0
const JUMP_RADIUS := 78.0
const ACTION_RADIUS := 62.0
const RESPAWN_RADIUS := 36.0
const RUN_THRESHOLD := 0.92
const LOOK_SENSITIVITY := 0.006
const PINCH_SENSITIVITY := 0.02
const MOVE_ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_forward", &"move_back"]

var camera_rig: CameraRig
## 비어 있으면 행동 버튼을 숨긴다. 예: "수리", "때리기"
var action_text := "":
	set(value):
		action_text = value
		queue_redraw()
var show_restart := true:
	set(value):
		show_restart = value
		queue_redraw()

var _stick_finger := -1
var _stick_center := Vector2.ZERO
var _stick_value := Vector2.ZERO
var _jump_finger := -1
var _action_finger := -1
## 시점을 돌리는 손가락 번호 -> 현재 위치
var _look_fingers: Dictionary[int, Vector2] = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()
	if OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios"):
		_activate()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_EXIT_TREE:
		_release_all()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and not touch.canceled:
			_activate()
			_finger_down(touch.index, touch.position)
		else:
			_finger_up(touch.index)
		queue_redraw()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		_finger_moved(drag.index, drag.position, drag.relative)
		queue_redraw()


## 결과 창이 떴을 때처럼 조작을 완전히 끈다.
func turn_off() -> void:
	_release_all()
	set_process_input(false)
	hide()


func _activate() -> void:
	if visible:
		return
	show()
	shown.emit()


func _finger_down(finger: int, point: Vector2) -> void:
	if show_restart and point.distance_to(_respawn_center()) < RESPAWN_RADIUS * 1.3:
		Input.action_press("respawn")
		# 한 번만 눌린 것으로 처리한다.
		await get_tree().physics_frame
		await get_tree().physics_frame
		Input.action_release("respawn")
	elif _jump_finger == -1 and point.distance_to(_jump_center()) < JUMP_RADIUS * 1.25:
		_jump_finger = finger
		Input.action_press("jump")
	elif action_text != "" and _action_finger == -1 and point.distance_to(_action_center()) < ACTION_RADIUS * 1.2:
		_action_finger = finger
		Input.action_press("interact")
	elif _stick_finger == -1 and point.x < size.x * 0.45 and point.y > size.y * 0.4:
		_stick_finger = finger
		_stick_center = point
		_set_stick(Vector2.ZERO)
	else:
		_look_fingers[finger] = point


func _finger_up(finger: int) -> void:
	if finger == _stick_finger:
		_stick_finger = -1
		_set_stick(Vector2.ZERO)
	elif finger == _jump_finger:
		_jump_finger = -1
		Input.action_release("jump")
	elif finger == _action_finger:
		_action_finger = -1
		Input.action_release("interact")
	_look_fingers.erase(finger)


func _finger_moved(finger: int, point: Vector2, relative: Vector2) -> void:
	if finger == _stick_finger:
		_set_stick(((point - _stick_center) / STICK_RADIUS).limit_length(1.0))
	elif _look_fingers.has(finger):
		if _look_fingers.size() == 2:
			var before := _look_finger_distance()
			_look_fingers[finger] = point
			camera_rig.zoom((before - _look_finger_distance()) * PINCH_SENSITIVITY)
		else:
			_look_fingers[finger] = point
			camera_rig.turn(-relative.x * LOOK_SENSITIVITY, -relative.y * LOOK_SENSITIVITY)


func _look_finger_distance() -> float:
	var points := _look_fingers.values()
	return (points[0] as Vector2).distance_to(points[1])


func _set_stick(value: Vector2) -> void:
	_stick_value = value
	var strengths := [-value.x, value.x, -value.y, value.y]
	for i in MOVE_ACTIONS.size():
		if strengths[i] > 0.0:
			Input.action_press(MOVE_ACTIONS[i], strengths[i])
		else:
			Input.action_release(MOVE_ACTIONS[i])
	if value.length() > RUN_THRESHOLD:
		Input.action_press("run")
	else:
		Input.action_release("run")


func _release_all() -> void:
	if not visible:
		return
	_finger_up(_stick_finger)
	_finger_up(_jump_finger)
	_finger_up(_action_finger)
	_look_fingers.clear()


func _jump_center() -> Vector2:
	return size - Vector2(150, 150)


func _action_center() -> Vector2:
	return size - Vector2(150, 320)


func _respawn_center() -> Vector2:
	return Vector2(size.x - 70, 70)


func _draw() -> void:
	var center := _stick_center if _stick_finger != -1 else Vector2(170, size.y - 170)
	draw_circle(center, STICK_RADIUS, Color(0.1, 0.12, 0.18, 0.35))
	draw_circle(center, STICK_RADIUS, Color(1, 1, 1, 0.5), false, 4.0, true)
	draw_circle(center + _stick_value * STICK_RADIUS, KNOB_RADIUS, Color(1, 1, 1, 0.75))
	_draw_button(_jump_center(), JUMP_RADIUS, "점프", 34, _jump_finger != -1)
	if action_text != "":
		_draw_button(_action_center(), ACTION_RADIUS, action_text, 28, _action_finger != -1)
	if show_restart:
		_draw_button(_respawn_center(), RESPAWN_RADIUS, "다시", 20, false)


func _draw_button(center: Vector2, radius: float, text: String, font_size: int, pressed: bool) -> void:
	draw_circle(center, radius, Color(1, 1, 1, 0.55) if pressed else Color(0.1, 0.12, 0.18, 0.45))
	draw_circle(center, radius, Color(1, 1, 1, 0.6), false, 4.0, true)
	var font := get_theme_default_font()
	var baseline := center + Vector2(-radius, (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5)
	draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, font_size)
