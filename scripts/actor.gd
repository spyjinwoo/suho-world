class_name Actor
extends CharacterBody3D
## 플레이어와 봇이 함께 쓰는 부분: 기절, 밀려나기, 때리기 동작.

const STUN_IMMUNITY := 2.0

@export var display_name := ""
@export var gravity := 30.0

var _stun_left := 0.0
var _immune_left := 0.0

@onready var character: BlockCharacter = $Character


func is_stunned() -> bool:
	return _stun_left > 0.0


## 기절시키고 push 방향으로 밀어낸다. 방금 기절했던 상대에게는 통하지 않는다.
func stun(seconds: float, push := Vector3.ZERO) -> bool:
	if _immune_left > 0.0:
		return false
	_stun_left = seconds
	_immune_left = seconds + STUN_IMMUNITY
	velocity = push
	character.dizzy = true
	return true


func _tick_stun(delta: float) -> void:
	_immune_left -= delta
	if _stun_left > 0.0:
		_stun_left -= delta
		if _stun_left <= 0.0:
			character.dizzy = false


func _face(direction: Vector3, turn_speed: float, delta: float) -> void:
	if direction.length_squared() < 0.01:
		return
	var target_yaw := atan2(-direction.x, -direction.z)
	character.rotation.y = lerp_angle(character.rotation.y, target_yaw, 1.0 - exp(-turn_speed * delta))
