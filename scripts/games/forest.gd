extends Node3D
## 버려진 숲: 그림자를 피해 시간이 끝날 때까지 살아남는다.
## 발전기를 고치면 남은 시간이 줄어든다.

@export var round_time := 150.0
## 발전기 하나를 고칠 때 줄어드는 시간(초)
@export var time_per_generator := 15.0
## 플레이어가 발전기 하나를 고치는 데 걸리는 시간(초)
@export var repair_time := 6.0
@export var bot_repair_time := 16.0

@export_group("그림자")
@export var killer_speed := 8.4
@export var killer_rest_speed := 3.0
@export var killer_damage := 34.0
@export var sight_range := 32.0
## 시작하고 나서 그림자가 움직이기까지 걸리는 시간(초)
@export var head_start := 5.0

const ATTACK_RANGE := 2.2
const ATTACK_REACH := 3.0
const ATTACK_WINDUP := 0.4
const REST_TIME := 2.2
const FLEE_RANGE := 12.0

var _time_left := 0.0
var _is_over := false
var _is_ready := false
var _stamina := 100.0

## 살아 있는 생존자(Actor) -> 체력(float)
## 키 타입을 적으면 스크립트를 읽는 순서에 따라 오류가 나서 적지 않는다.
var _health: Dictionary = {}
var _flee_points: Dictionary[Bot, Vector3] = {}
var _repair_targets: Dictionary[Bot, Generator] = {}
var _generators: Array[Generator] = []

var _prey: Actor
var _patrol_point := Vector3.ZERO
var _think := 0.0
var _windup := 0.0
var _rest := 0.0

@onready var _player: Player = $Player
@onready var _killer: Bot = $Killer
@onready var _hud: Hud = $HUD
@onready var _navigation: NavigationRegion3D = $Navigation


func _ready() -> void:
	_time_left = round_time
	for node in get_tree().get_nodes_in_group("generators"):
		var generator := node as Generator
		_generators.append(generator)
		generator.repaired.connect(_on_generator_repaired)
	_health[_player] = 100.0
	for bot: Actor in $Survivors.get_children():
		_health[bot] = 100.0
	_patrol_point = _generators[0].global_position
	_rest = head_start
	_hud.setup(_player, "수리")
	_hud.set_health(100.0)
	_hud.set_stamina(100.0)
	_show_status()
	_hud.show_message("그림자를 피해 살아남으세요!\n발전기를 고치면 시간이 줄어요", 3.5)
	_navigation.bake_navigation_mesh(false)
	# 새 길찾기 지도가 반영될 때까지 기다린다.
	await get_tree().physics_frame
	await get_tree().physics_frame
	_is_ready = true


func _physics_process(delta: float) -> void:
	if _is_over or not _is_ready:
		return
	_time_left -= delta
	_update_stamina(delta)
	_update_player_repair(delta)
	for actor: Actor in _health.keys():
		if actor is Bot:
			_update_survivor(actor as Bot, delta)
	_update_killer(delta)
	_show_status()
	if not _is_over and _time_left <= 0.0:
		_finish(true)


func _show_status() -> void:
	_hud.set_status("남은 시간 %s   발전기 %d/%d" % [Hud.format_time(_time_left), _done_count(), _generators.size()])
	var distance := _killer.global_position.distance_to(_player.global_position)
	_hud.set_danger(clampf(1.0 - (distance - 4.0) / 16.0, 0.0, 1.0))


func _done_count() -> int:
	return _generators.filter(func(generator: Generator) -> bool: return generator.is_done).size()


# --- 플레이어 ---

func _update_stamina(delta: float) -> void:
	_stamina += (-22.0 if _player.is_running else 14.0) * delta
	_stamina = clampf(_stamina, 0.0, 100.0)
	if _stamina <= 0.0:
		_player.can_run = false
	elif _stamina > 30.0:
		_player.can_run = true
	_hud.set_stamina(_stamina)


func _update_player_repair(delta: float) -> void:
	if not Input.is_action_pressed("interact") or _player.is_stunned():
		return
	for generator in _generators:
		if not generator.is_done and generator.is_near(_player.global_position):
			generator.repair(delta / repair_time)
			return


# --- 다른 생존자 ---

func _update_survivor(bot: Bot, delta: float) -> void:
	if bot.global_position.distance_to(_killer.global_position) < FLEE_RANGE:
		if not _flee_points.has(bot) or bot.global_position.distance_to(_flee_points[bot]) < 3.0:
			_flee_points[bot] = _pick_flee_point(bot)
		bot.speed = 7.8
		bot.go_to(_flee_points[bot])
		return
	_flee_points.erase(bot)
	bot.speed = 5.5
	if not _repair_targets.has(bot) or _repair_targets[bot].is_done:
		var open := _generators.filter(func(generator: Generator) -> bool: return not generator.is_done)
		if open.is_empty():
			bot.stop()
			return
		_repair_targets[bot] = open.pick_random()
	var target := _repair_targets[bot]
	if target.is_near(bot.global_position):
		bot.stop()
		target.repair(delta / bot_repair_time)
	else:
		bot.go_to(target.global_position)


## 그림자에게서 멀고, 그림자 쪽을 지나지 않아도 되는 곳을 고른다.
func _pick_flee_point(bot: Bot) -> Vector3:
	var best := bot.global_position
	var best_score := -INF
	var away := (bot.global_position - _killer.global_position).normalized()
	for i in 16:
		var point := Vector3(randf_range(-31.0, 31.0), 0.0, randf_range(-31.0, 31.0))
		var offset := point - bot.global_position
		var score := point.distance_to(_killer.global_position) + offset.normalized().dot(away) * 20.0
		if score > best_score and offset.length() > 8.0:
			best_score = score
			best = point
	return best


# --- 그림자 ---

func _update_killer(delta: float) -> void:
	if _windup > 0.0:
		_windup -= delta
		if _windup <= 0.0:
			_strike()
		return
	if _rest > 0.0:
		_rest -= delta
		_killer.speed = killer_rest_speed
		if _time_left > round_time - head_start:
			_killer.stop()
			return
	else:
		_killer.speed = killer_speed

	_think -= delta
	if _think <= 0.0 or not _health.has(_prey):
		_think = 0.5
		_prey = _choose_prey()
	if _prey == null:
		if _killer.global_position.distance_to(_patrol_point) < 4.0:
			_patrol_point = _generators.pick_random().global_position
		_killer.go_to(_patrol_point)
		return
	_killer.go_to(_prey.global_position)
	if _rest <= 0.0 and _killer.global_position.distance_to(_prey.global_position) < ATTACK_RANGE:
		_windup = ATTACK_WINDUP
		_killer.speed = killer_speed * 0.6
		_killer.character.play_attack()


func _choose_prey() -> Actor:
	var best: Actor = null
	var best_distance := sight_range
	for actor: Actor in _health.keys():
		var distance := _killer.global_position.distance_to(actor.global_position)
		# 쫓던 상대를 조금 더 끈질기게 쫓는다.
		if actor == _prey:
			distance *= 0.75
		if distance < best_distance and (distance < 9.0 or _can_see(actor)):
			best = actor
			best_distance = distance
	return best


func _can_see(actor: Actor) -> bool:
	var query := PhysicsRayQueryParameters3D.create(
		_killer.global_position + Vector3.UP * 1.8, actor.global_position + Vector3.UP * 1.5, 1)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _strike() -> void:
	_rest = REST_TIME if _prey != null else 0.0
	if not _health.has(_prey):
		return
	var offset := _prey.global_position - _killer.global_position
	if offset.length() > ATTACK_REACH:
		_rest = 0.8
		return
	_health[_prey] -= killer_damage
	_prey.velocity += offset.normalized() * 9.0
	if _prey == _player:
		_hud.set_health(_health[_player])
		_hud.show_message("맞았어요! 도망쳐요!", 0.8)
		_stamina = maxf(_stamina, 45.0)
		_player.can_run = true
	if _health[_prey] <= 0.0:
		_knock_out(_prey)


func _knock_out(actor: Actor) -> void:
	_health.erase(actor)
	if actor == _player:
		_finish(false)
		return
	_hud.show_message("%s 탈락!" % actor.display_name)
	(actor as Bot).stop()
	(actor as Bot).frozen = true
	actor.character.fall_down()


# --- 끝 ---

func _on_generator_repaired() -> void:
	_time_left = maxf(_time_left - time_per_generator, 0.0)
	if not _is_over:
		_hud.show_message("발전기 수리 완료! -%d초" % int(time_per_generator))


func _finish(survived: bool) -> void:
	_is_over = true
	_player.frozen = true
	_killer.stop()
	for actor: Actor in _health.keys():
		if actor is Bot:
			(actor as Bot).stop()
	_hud.set_danger(0.0)
	if survived:
		_hud.show_result("살아남았어요!", "발전기 %d개를 고치고, 생존자 %d명이 함께 탈출했어요." % [_done_count(), _health.size()])
	else:
		_player.character.fall_down()
		_hud.show_result("잡혔어요!", "%s 남기고 잡혔어요. 다시 도전해 봐요!" % Hud.format_time(_time_left))
