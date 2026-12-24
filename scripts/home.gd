extends Control
## 시작 화면: 게임을 고른다.

@onready var _cards: GridContainer = %Cards
@onready var _avatar: Node3D = %Avatar


func _ready() -> void:
	App.portrait_changed.connect(_arrange)
	_arrange(App.is_portrait)


func _process(delta: float) -> void:
	_avatar.rotate_y(delta * 0.6)


func _arrange(is_portrait: bool) -> void:
	_cards.columns = 1 if is_portrait else 3
