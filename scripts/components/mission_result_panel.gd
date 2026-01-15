extends PanelContainer
class_name MissionResultPanel
## 任务结果面板
## 显示任务完成后的详细报告

signal result_acknowledged()

# 颜色定义
const COLOR_SUCCESS := Color("#33FF88")
const COLOR_FAILURE := Color("#FF8833")
const COLOR_COMPROMISED := Color("#FF3333")
const COLOR_NEURON_BLUE := Color("#00F2FF")

# 节点引用
@onready var title_label: Label = $MarginContainer/VBoxContainer/TitleLabel
@onready var status_label: Label = $MarginContainer/VBoxContainer/StatusLabel
@onready var report_label: Label = $MarginContainer/VBoxContainer/ReportLabel
@onready var stats_container: VBoxContainer = $MarginContainer/VBoxContainer/StatsContainer
@onready var acknowledge_btn: Button = $MarginContainer/VBoxContainer/AcknowledgeButton

var current_result: Dictionary = {}

func _ready() -> void:
	visible = false
	if acknowledge_btn:
		acknowledge_btn.pressed.connect(_on_acknowledge_pressed)

func show_result(result: Dictionary) -> void:
	current_result = result
	_update_display()
	visible = true
	
	# 动画效果
	scale = Vector2(0.8, 0.8)
	modulate.a = 0
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector2.ONE, 0.2).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 1.0, 0.2)

func _update_display() -> void:
	var mission: Dictionary = current_result.get("mission", {})
	var config: Dictionary = mission.get("config", {})
	var agent: Dictionary = mission.get("agent", {})
	var poi: Dictionary = mission.get("poi", {})
	
	if title_label:
		title_label.text = "任务报告 - %s" % config.get("name", "未知任务")
	
	var is_success: bool = current_result.get("success", false)
	var is_compromised: bool = current_result.get("compromised", false)
	
	if status_label:
		if is_success:
			status_label.text = "✓ 任务成功"
			status_label.add_theme_color_override("font_color", COLOR_SUCCESS)
		elif is_compromised:
			status_label.text = "✕ 任务暴露"
			status_label.add_theme_color_override("font_color", COLOR_COMPROMISED)
		else:
			status_label.text = "— 任务失败"
			status_label.add_theme_color_override("font_color", COLOR_FAILURE)
	
	if report_label:
		report_label.text = current_result.get("report", "无详细报告。")
	
	_update_stats()

func _update_stats() -> void:
	if not stats_container:
		return
	
	# 清空现有内容
	for child in stats_container.get_children():
		child.queue_free()
	
	var mission: Dictionary = current_result.get("mission", {})
	var agent: Dictionary = mission.get("agent", {})
	var poi: Dictionary = mission.get("poi", {})
	
	# 基础信息
	_add_stat_line("特工", agent.get("codename", "Unknown"))
	_add_stat_line("地点", poi.get("name", "Unknown"))
	_add_stat_line("成功率", "%.0f%%" % current_result.get("success_chance", 0))
	
	# 奖励或后果
	var rewards: Dictionary = current_result.get("rewards", {})
	var consequences: Dictionary = current_result.get("consequences", {})
	
	if not rewards.is_empty():
		_add_separator()
		_add_stat_line("=== 收益 ===", "", COLOR_SUCCESS)
		for key in rewards:
			_add_stat_line(_translate_key(key), str(rewards[key]), COLOR_SUCCESS)
	
	if not consequences.is_empty():
		_add_separator()
		_add_stat_line("=== 后果 ===", "", COLOR_COMPROMISED)
		for key in consequences:
			_add_stat_line(_translate_key(key), str(consequences[key]), COLOR_COMPROMISED)

func _add_stat_line(label_text: String, value_text: String, color: Color = COLOR_NEURON_BLUE) -> void:
	var hbox := HBoxContainer.new()
	stats_container.add_child(hbox)
	
	var label := Label.new()
	label.text = label_text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", 12)
	hbox.add_child(label)
	
	if not value_text.is_empty():
		var value := Label.new()
		value.text = value_text
		value.add_theme_color_override("font_color", color)
		value.add_theme_font_size_override("font_size", 12)
		hbox.add_child(value)

func _add_separator() -> void:
	var sep := HSeparator.new()
	stats_container.add_child(sep)

func _translate_key(key: String) -> String:
	var translations := {
		"intel": "情报",
		"us_presence": "美国影响力",
		"stability_damage": "稳定性损害",
		"political_capital": "政治筹码",
		"agent_rescued": "特工救援",
		"heat_increase": "热度上升",
		"cover_damage": "掩护受损",
		"plausibility_loss": "可否认性损失",
		"agent_captured": "特工被捕"
	}
	return translations.get(key, key)

func _on_acknowledge_pressed() -> void:
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.15)
	tween.tween_callback(func():
		visible = false
		result_acknowledged.emit()
	)
