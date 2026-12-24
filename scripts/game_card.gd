@tool
class_name GameCard
extends Button
## 시작 화면의 게임 카드. 누르면 scene_path의 게임을 연다.

@export var title := "게임":
	set(value):
		title = value
		_refresh()
@export var detail := "":
	set(value):
		detail = value
		_refresh()
@export var thumbnail: Texture2D:
	set(value):
		thumbnail = value
		_refresh()
@export_file("*.tscn") var scene_path := ""


func _ready() -> void:
	_refresh()
	if not Engine.is_editor_hint():
		pressed.connect(_on_pressed)


func _on_pressed() -> void:
	App.open_scene(scene_path)


func _refresh() -> void:
	if not is_node_ready():
		return
	($Box/Thumbnail as TextureRect).texture = thumbnail
	($Box/Text/Title as Label).text = title
	($Box/Text/Detail as Label).text = detail
