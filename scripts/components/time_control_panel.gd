extends PanelContainer
class_name TimeControlPanel
## 时间推进控制面板
## 显示当前日期和推进按钮

signal advance_day_requested()
signal pause_toggled(is_paused: bool)

# 颜色定义
const COLOR_NEURON_BLUE := Color("#00F2FF")
const COLOR_CORONA_ORANGE := Color("#FFB000")

# 状态
var current_day: int = 1
var is_paused: bool = false
var active_missions: int = 0

# 节点引用
@onready var day_label: Label = $HBoxContainer/DayLabel
@onready var missions_label: Label = $HBoxContainer/MissionsLabel
@onready var advance_btn: Button = $HBoxContainer/AdvanceButton
@onready var pause_btn: Button = $HBoxContainer/PauseButton

func _ready() -> void:
	_setup_signals()
	_update_display()

func _setup_signals() -> void:
	if advance_btn:
		advance_btn.pressed.connect(_on_advance_pressed)
	if pause_btn:
		pause_btn.pressed.connect(_on_pause_pressed)

func set_day(day: int) -> void:
	current_day = day
	_update_display()

func set_active_missions(count: int) -> void:
	active_missions = count
	_update_display()

func _update_display() -> void:
	if day_label:
		day_label.text = "Day %d" % current_day
	
	if missions_label:
		if active_missions > 0:
			missions_label.text = "进行中任务: %d" % active_missions
			missions_label.add_theme_color_override("font_color", COLOR_CORONA_ORANGE)
		else:
			missions_label.text = "无活跃任务"
			missions_label.add_theme_color_override("font_color", COLOR_NEURON_BLUE)
	
	if pause_btn:
		pause_btn.text = "▶" if is_paused else "⏸"

func _on_advance_pressed() -> void:
	# 推进动画
	if advance_btn:
		var tween := create_tween()
		tween.tween_property(advance_btn, "modulate", COLOR_CORONA_ORANGE, 0.1)
		tween.tween_property(advance_btn, "modulate", Color.WHITE, 0.1)
	
	advance_day_requested.emit()

func _on_pause_pressed() -> void:
	is_paused = not is_paused
	_update_display()
	pause_toggled.emit(is_paused)
