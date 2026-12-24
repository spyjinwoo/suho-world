class_name Hud
extends CanvasLayer
## 모든 게임이 함께 쓰는 화면 표시: 상태, 안내 글자, 체력, 결과 창, 터치 버튼.

var _tween: Tween

@onready var touch_controls: TouchControls = $TouchControls
@onready var _help_label: Label = $HelpLabel
@onready var _status_panel: Control = $TopLeft/Row/StatusPanel
@onready var _status_label: Label = $TopLeft/Row/StatusPanel/StatusLabel
@onready var _health_bar: ProgressBar = $TopLeft/HealthBar
@onready var _stamina_bar: ProgressBar = $TopLeft/StaminaBar
@onready var _info_panel: Control = $TopLeft/InfoPanel
@onready var _info_label: Label = $TopLeft/InfoPanel/InfoLabel
@onready var _message_label: Label = $MessageLabel
@onready var _danger: ColorRect = $Danger
@onready var _result: Control = $Result


func _ready() -> void:
	_message_label.modulate.a = 0.0
	set_danger(0.0)
	_status_panel.visible = _status_label.text != ""
	_help_label.visible = not touch_controls.visible
	touch_controls.shown.connect(_help_label.hide)
	$TopLeft/Row/HomeButton.pressed.connect(App.go_home)
	$Result/Panel/Box/Buttons/AgainButton.pressed.connect(App.restart)
	$Result/Panel/Box/Buttons/LeaveButton.pressed.connect(App.go_home)


## action_text가 있으면 E 키와 터치 행동 버튼을 안내한다.
func setup(player: Player, action_text := "") -> void:
	touch_controls.camera_rig = player.camera_rig
	touch_controls.show_restart = player.can_restart
	touch_controls.action_text = action_text
	var help := "이동 WASD   달리기 Shift   점프 Space   시점 마우스 오른쪽 버튼 끌기   확대 휠"
	if action_text != "":
		help += "   %s E" % action_text
	if player.can_restart:
		help += "   다시 시작 R"
	_help_label.text = help


func set_status(text: String) -> void:
	_status_label.text = text
	_status_panel.show()


func set_info(text: String) -> void:
	_info_label.text = text
	_info_panel.show()


func set_health(value: float) -> void:
	_health_bar.value = value
	_health_bar.show()


func set_stamina(value: float) -> void:
	_stamina_bar.value = value
	_stamina_bar.show()


## 0이면 안전, 1이면 바로 옆에 위험이 있다.
func set_danger(strength: float) -> void:
	(_danger.material as ShaderMaterial).set_shader_parameter("strength", strength)


func show_message(text: String, seconds := 1.4) -> void:
	_message_label.text = text
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_message_label, "modulate:a", 1.0, 0.15)
	_tween.tween_interval(seconds)
	_tween.tween_property(_message_label, "modulate:a", 0.0, 0.5)


func show_result(title: String, detail: String) -> void:
	touch_controls.turn_off()
	_help_label.hide()
	_message_label.hide()
	($Result/Panel/Box/Title as Label).text = title
	($Result/Panel/Box/Detail as Label).text = detail
	_result.show()


static func format_time(seconds: float) -> String:
	var whole := ceili(maxf(seconds, 0.0))
	return "%d:%02d" % [whole / 60, whole % 60]
