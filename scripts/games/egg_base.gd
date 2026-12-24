class_name EggBase
extends Node3D
## 알을 모으는 기지. 주인만 여기에 알을 내려놓을 수 있다.

const HALF_SIZE := Vector2(5.5, 5.5)
const COLUMNS := 4
const ROWS := 4

@export var color := Color("4d96ff")

var owner_actor: Actor
var eggs: Array[Egg] = []

@onready var _label: Label3D = $Label


func _ready() -> void:
	($Floor as Block).color = color
	($WallBack as Block).color = color.lightened(0.25)
	($WallLeft as Block).color = color.lightened(0.25)
	($WallRight as Block).color = color.lightened(0.25)


func contains(point: Vector3) -> bool:
	var local := to_local(point)
	return absf(local.x) < HALF_SIZE.x and absf(local.z) < HALF_SIZE.y


func score() -> int:
	var total := 0
	for egg in eggs:
		if egg.carrier == null and egg.dropped_time < 0.0:
			total += egg.value
	return total


## 알을 이 기지의 빈자리에 놓는다. 다른 기지의 알이었다면 주인이 바뀐다.
func place(egg: Egg) -> void:
	if egg.base != null:
		egg.base.eggs.erase(egg)
	egg.base = self
	egg.carrier = null
	egg.dropped_time = -1.0
	egg.slot = _free_slot()
	eggs.append(egg)
	egg.global_position = to_global(_slot_position(egg.slot))
	egg.reset_physics_interpolation()


func hide_label() -> void:
	_label.hide()


func update_label() -> void:
	_label.text = "%s\n%d점" % [owner_actor.display_name, score()]


func _free_slot() -> int:
	var used := eggs.map(func(egg: Egg) -> int: return egg.slot)
	var free_slot := 0
	while used.has(free_slot):
		free_slot += 1
	return free_slot


func _slot_position(index: int) -> Vector3:
	var column := index % COLUMNS
	var row := (index / COLUMNS) % ROWS
	return Vector3(-3.6 + column * 2.4, 0.1, -3.8 + row * 1.9)
