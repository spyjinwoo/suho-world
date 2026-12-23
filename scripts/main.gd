extends Node3D
## 월드, 플레이어, 화면 표시를 연결한다.

var _coins := 0
var _coin_total := 0

@onready var _player: Player = $Player
@onready var _hud: Hud = $HUD


func _ready() -> void:
	for coin: Coin in get_tree().get_nodes_in_group("coins"):
		_coin_total += 1
		coin.collected.connect(_on_coin_collected)
	for checkpoint: Checkpoint in get_tree().get_nodes_in_group("checkpoints"):
		checkpoint.activated.connect(_hud.show_message)
	_player.died.connect(_hud.show_message.bind("앗! 다시 도전!"))
	_hud.set_coins(0, _coin_total)
	_hud.set_camera_rig(_player.camera_rig)
	get_window().size_changed.connect(_fit_to_window)
	_fit_to_window()


## 휴대폰을 세로로 들었을 때도 글자와 버튼이 작아지지 않게 한다.
func _fit_to_window() -> void:
	var window := get_window()
	var portrait := window.size.y > window.size.x
	var base := Vector2i(720, 1280) if portrait else Vector2i(1280, 720)
	if window.content_scale_size != base:
		window.content_scale_size = base
	_player.camera_rig.set_portrait(portrait)


func _on_coin_collected() -> void:
	_coins += 1
	_hud.set_coins(_coins, _coin_total)
	if _coins == _coin_total:
		_hud.show_message("코인을 전부 모았어요!")
