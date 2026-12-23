@tool
class_name MovingBlock
extends Block
## 시작 위치에서 travel 만큼 왕복하는 블록. 위에 탄 캐릭터도 함께 움직인다.

@export var travel := Vector3(6, 0, 0)
## 한 번 왕복하는 데 걸리는 시간(초)
@export_range(0.5, 30.0, 0.1) var period := 5.0

var _start := Vector3.ZERO
var _time := 0.0


func _ready() -> void:
	super()
	_start = position


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	position = _start + travel * (0.5 - 0.5 * cos(TAU * _time / period))
