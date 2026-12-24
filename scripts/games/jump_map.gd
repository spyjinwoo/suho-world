extends Node3D
## 점프맵: 월드, 플레이어, 화면 표시를 연결한다.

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
	_show_coins()
	_hud.setup(_player)
	_hud.show_message("노란 도착 지점까지 가 보세요!")


func _on_coin_collected() -> void:
	_coins += 1
	_show_coins()
	if _coins == _coin_total:
		_hud.show_message("코인을 전부 모았어요!")


func _show_coins() -> void:
	_hud.set_status("코인 %d / %d" % [_coins, _coin_total])
