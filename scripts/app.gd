extends CanvasLayer
## 어디서나 쓰는 자동 로드(App): 화면 이동과 창 크기 맞춤.

signal portrait_changed(is_portrait: bool)

const HOME_SCENE := "res://scenes/home.tscn"
const FADE_TIME := 0.2

var is_portrait := false

var _is_changing := false

@onready var _fade: ColorRect = $Fade


func _ready() -> void:
	_fade.hide()
	get_window().size_changed.connect(_fit_to_window)
	_fit_to_window()


func go_home() -> void:
	open_scene(HOME_SCENE)


func restart() -> void:
	open_scene(get_tree().current_scene.scene_file_path)


func open_scene(path: String) -> void:
	if _is_changing:
		return
	_is_changing = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_fade.modulate.a = 0.0
	_fade.show()
	var tween := create_tween()
	tween.tween_property(_fade, "modulate:a", 1.0, FADE_TIME)
	await tween.finished
	# 웹에서는 불러오는 동안 화면이 멈추므로 "불러오는 중" 글자가 먼저 그려지게 한다.
	await get_tree().process_frame
	get_tree().change_scene_to_file(path)
	await get_tree().scene_changed
	await get_tree().process_frame
	tween = create_tween()
	tween.tween_property(_fade, "modulate:a", 0.0, FADE_TIME)
	await tween.finished
	_fade.hide()
	_is_changing = false


## 휴대폰을 세로로 들었을 때도 글자와 버튼이 작아지지 않게 한다.
func _fit_to_window() -> void:
	var window := get_window()
	is_portrait = window.size.y > window.size.x
	var base := Vector2i(720, 1280) if is_portrait else Vector2i(1280, 720)
	if window.content_scale_size != base:
		window.content_scale_size = base
	portrait_changed.emit(is_portrait)
