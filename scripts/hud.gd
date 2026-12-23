class_name Hud
extends CanvasLayer

var _tween: Tween

@onready var _help_label: Label = $HelpLabel
@onready var _touch_controls: TouchControls = $TouchControls
@onready var _coin_label: Label = $CoinPanel/CoinLabel
@onready var _message_label: Label = $MessageLabel


func _ready() -> void:
	_message_label.modulate.a = 0.0
	_help_label.visible = not _touch_controls.visible
	_touch_controls.shown.connect(_help_label.hide)


func set_camera_rig(camera_rig: CameraRig) -> void:
	_touch_controls.camera_rig = camera_rig


func set_coins(count: int, total: int) -> void:
	_coin_label.text = "코인 %d / %d" % [count, total]


func show_message(text: String) -> void:
	_message_label.text = text
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_message_label, "modulate:a", 1.0, 0.15)
	_tween.tween_interval(1.4)
	_tween.tween_property(_message_label, "modulate:a", 0.0, 0.5)
