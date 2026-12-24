extends Node3D
## 알 훔치기: 다른 기지나 가운데 둥지에서 알을 가져와 내 기지에 모은다.
## 시간이 끝났을 때 기지에 있는 알의 점수가 가장 높으면 이긴다.

const EGG_SCENE := preload("res://scenes/games/egg.tscn")

@export var round_time := 180.0
@export var hatch_time := 9.0
@export var max_center_eggs := 3
## 알을 들고 있을 때의 속도 배율
@export var carry_scale := 0.85
@export var bot_speed := 6.0
@export var bot_chase_speed := 7.2

const PICKUP_RANGE := 1.5
const HIT_RANGE := 2.8
const HIT_COOLDOWN := 1.0
const STUN_TIME := 1.3
## 떨어진 알이 원래 기지로 돌아가기까지 걸리는 시간
const RETURN_TIME := 10.0
const CENTER_RADIUS := 2.0

var _time_left := 0.0
var _is_over := false
var _is_ready := false
var _hatch_left := 0.0
var _eggs: Array[Egg] = []
var _bases: Array[EggBase] = []
var _actors: Array[Actor] = []
## 캐릭터(Actor)별 값. 키 타입을 적으면 스크립트를 읽는 순서에 따라 오류가 나서 적지 않는다.
var _held: Dictionary = {}
var _cooldown: Dictionary = {}
var _goals: Dictionary[Bot, Egg] = {}
## 방금 떨어뜨린 알을 바로 다시 줍지 않게 한다.
var _pickup_wait: Dictionary = {}

@onready var _player: Player = $Player
@onready var _hud: Hud = $HUD
@onready var _navigation: NavigationRegion3D = $Navigation


func _ready() -> void:
	_time_left = round_time
	_actors.assign([_player] + $Bots.get_children())
	_bases.assign(get_tree().get_nodes_in_group("egg_bases"))
	assert(_actors.size() == _bases.size(), "기지 수와 캐릭터 수가 같아야 합니다.")
	# 기지마다 가장 가까이 서 있는 캐릭터가 주인이 된다.
	for base in _bases:
		for actor in _actors:
			if base.contains(actor.global_position):
				base.owner_actor = actor
		for kind: Egg.Kind in [Egg.Kind.WHITE, Egg.Kind.WHITE, Egg.Kind.WHITE, Egg.Kind.BLUE]:
			base.place(_spawn_egg(kind))
	# 내 기지의 점수는 화면 왼쪽 위에 보이니, 시야를 가리는 큰 글자는 숨긴다.
	_base_of(_player).hide_label()
	for actor in _actors:
		_cooldown[actor] = 0.0
		_pickup_wait[actor] = 0.0
	_player.set_spawn(_player.global_position, 0.0)
	_player.died.connect(_drop.bind(_player))
	_hud.setup(_player, "때리기")
	_update_scores()
	_hud.show_message("다른 기지의 알을 훔쳐 오세요!\n도둑은 때려서 막아요", 3.5)
	_navigation.bake_navigation_mesh(false)
	# 새 길찾기 지도가 반영될 때까지 기다린다.
	await get_tree().physics_frame
	await get_tree().physics_frame
	_is_ready = true


func _physics_process(delta: float) -> void:
	if _is_over or not _is_ready:
		return
	_time_left -= delta
	_hatch(delta)
	if Input.is_action_just_pressed("interact"):
		_hit(_player)
	for actor in _actors:
		_cooldown[actor] -= delta
		_pickup_wait[actor] -= delta
		if actor is Bot:
			_update_bot(actor as Bot)
		_update_carrying(actor)
	_update_dropped(delta)
	_update_scores()
	if _time_left <= 0.0:
		_finish()


# --- 알 ---

func _spawn_egg(kind: Egg.Kind) -> Egg:
	var egg: Egg = EGG_SCENE.instantiate()
	egg.kind = kind
	add_child(egg)
	_eggs.append(egg)
	return egg


## 가운데 둥지에 새 알을 낳는다.
func _hatch(delta: float) -> void:
	_hatch_left -= delta
	if _hatch_left > 0.0:
		return
	_hatch_left = hatch_time
	var fresh := _eggs.filter(func(egg: Egg) -> bool: return egg.base == null and egg.carrier == null)
	if fresh.size() >= max_center_eggs:
		return
	var roll := randf()
	var kind := Egg.Kind.GOLD if roll < 0.18 else (Egg.Kind.BLUE if roll < 0.55 else Egg.Kind.WHITE)
	var egg := _spawn_egg(kind)
	var angle := randf() * TAU
	egg.global_position = Vector3(cos(angle), 0.0, sin(angle)) * CENTER_RADIUS + Vector3.UP * 0.1
	egg.reset_physics_interpolation()
	if kind == Egg.Kind.GOLD:
		_hud.show_message("가운데에 황금 알이 나타났어요!")


func _update_carrying(actor: Actor) -> void:
	var egg: Egg = _held.get(actor)
	if egg == null:
		if not actor.is_stunned() and _pickup_wait[actor] <= 0.0:
			_try_pick_up(actor)
		return
	egg.global_position = actor.global_position + Vector3.UP * 2.15
	var home := _base_of(actor)
	if home.contains(actor.global_position):
		_release(actor)
		home.place(egg)
		if actor == _player:
			_hud.show_message("+%d점!" % egg.value, 0.7)


func _try_pick_up(actor: Actor) -> void:
	var home := _base_of(actor)
	for egg in _eggs:
		if egg.carrier != null or egg.global_position.distance_to(actor.global_position) > PICKUP_RANGE:
			continue
		if egg.base == home and egg.dropped_time < 0.0:
			continue
		egg.carrier = actor
		egg.dropped_time = -1.0
		_held[actor] = egg
		actor.character.carrying = true
		if actor == _player:
			_player.can_run = false
			_player.speed_scale = carry_scale
		elif egg.base == _base_of(_player):
			_hud.show_message("%s 내 알을 훔쳐 가요!" % _with_subject(actor.display_name))
		return


func _release(actor: Actor) -> void:
	_held.erase(actor)
	actor.character.carrying = false
	if actor == _player:
		_player.can_run = true
		_player.speed_scale = 1.0


func _drop(actor: Actor) -> void:
	var egg: Egg = _held.get(actor)
	if egg == null:
		return
	_release(actor)
	_pickup_wait[actor] = 3.0 if actor is Bot else 1.0
	egg.carrier = null
	egg.dropped_time = 0.0
	egg.global_position = Vector3(actor.global_position.x, 0.05, actor.global_position.z)
	egg.reset_physics_interpolation()


func _update_dropped(delta: float) -> void:
	for egg in _eggs:
		if egg.dropped_time < 0.0:
			continue
		egg.dropped_time += delta
		if egg.dropped_time > RETURN_TIME and egg.base != null:
			egg.base.place(egg)


# --- 때리기 ---

func _hit(attacker: Actor) -> void:
	if _cooldown[attacker] > 0.0 or attacker.is_stunned():
		return
	_cooldown[attacker] = HIT_COOLDOWN
	attacker.character.play_attack()
	var victim: Actor = null
	var nearest := HIT_RANGE
	for actor in _actors:
		var distance := actor.global_position.distance_to(attacker.global_position)
		if actor != attacker and distance < nearest:
			victim = actor
			nearest = distance
	if victim == null:
		return
	var push := (victim.global_position - attacker.global_position).normalized() * 8.0
	push.y = 4.0
	if victim.stun(STUN_TIME, push):
		_drop(victim)


# --- 봇 ---

func _update_bot(bot: Bot) -> void:
	var home := _base_of(bot)
	bot.speed = bot_speed
	if _held.has(bot):
		bot.speed = bot_speed * carry_scale
		bot.go_to(home.global_position)
		return
	var stolen := _stolen_egg_near(home, bot)
	if stolen != null:
		bot.speed = bot_chase_speed
		bot.go_to(stolen.global_position * Vector3(1, 0, 1))
		if stolen.carrier != null and stolen.carrier.global_position.distance_to(bot.global_position) < HIT_RANGE - 0.6:
			_hit(bot)
		return
	var goal: Egg = _goals.get(bot)
	if goal == null or goal.carrier != null or goal.base == home:
		goal = _choose_egg(bot, home)
		_goals[bot] = goal
	if goal == null:
		bot.go_to(home.global_position)
	else:
		bot.go_to(goal.global_position)


func _stolen_egg_near(home: EggBase, bot: Bot) -> Egg:
	for egg in home.eggs:
		var is_away := egg.carrier != null or egg.dropped_time >= 0.0
		if is_away and egg.global_position.distance_to(bot.global_position) < 22.0:
			return egg
	return null


## 점수가 높고 가까운 알을 고르되, 봇마다 조금씩 다르게 고른다.
func _choose_egg(bot: Bot, home: EggBase) -> Egg:
	var best: Egg = null
	var best_score := 0.0
	for egg in _eggs:
		if egg.carrier != null or egg.base == home:
			continue
		var score := egg.value / (egg.global_position.distance_to(bot.global_position) + 10.0) * randf_range(0.4, 1.6)
		if egg.base == _base_of(_player):
			score *= 0.9
		if score > best_score:
			best = egg
			best_score = score
	return best


func _base_of(actor: Actor) -> EggBase:
	for base in _bases:
		if base.owner_actor == actor:
			return base
	return null


# --- 점수와 끝 ---

func _update_scores() -> void:
	_hud.set_status("남은 시간 %s" % Hud.format_time(_time_left))
	var lines := PackedStringArray()
	for base in _ranking():
		base.update_label()
		lines.append("%s  %d점" % [base.owner_actor.display_name, base.score()])
	_hud.set_info("\n".join(lines))


func _ranking() -> Array[EggBase]:
	var ranking := _bases.duplicate()
	ranking.sort_custom(func(a: EggBase, b: EggBase) -> bool: return a.score() > b.score())
	return ranking


func _finish() -> void:
	_is_over = true
	_player.frozen = true
	for actor in _actors:
		if actor is Bot:
			(actor as Bot).stop()
	var my_score := _base_of(_player).score()
	var better := _bases.filter(func(base: EggBase) -> bool: return base.score() > my_score).size()
	var title := "1등이에요!" if better == 0 else "%d등이에요!" % (better + 1)
	_hud.show_result(title, "내 기지에 모은 알: %d점" % my_score)


## 받침이 있으면 "이", 없으면 "가"를 붙인다.
func _with_subject(word: String) -> String:
	var code := word.unicode_at(word.length() - 1) - 0xAC00
	var has_final := code >= 0 and code < 11172 and code % 28 != 0
	return word + ("이" if has_final else "가")
