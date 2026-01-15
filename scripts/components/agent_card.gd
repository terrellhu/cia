extends PanelContainer
class_name AgentCard
## 特工数据玻璃板组件
## 可拖拽至地图进行任务指派

signal agent_selected(agent_data: Dictionary)
signal drag_started(agent_card: AgentCard)
signal drag_ended(agent_card: AgentCard)

# 颜色定义
const COLOR_NEURON_BLUE := Color("#00F2FF")
const COLOR_CORONA_ORANGE := Color("#FFB000")
const COLOR_STRESS_HIGH := Color("#FF4444")

# 特工数据
var agent_data: Dictionary = {}
var is_dragging := false
var drag_offset := Vector2.ZERO

# 节点引用
@onready var avatar_rect: TextureRect = $MarginContainer/HBoxContainer/Avatar
@onready var name_label: Label = $MarginContainer/HBoxContainer/InfoContainer/NameLabel
@onready var codename_label: Label = $MarginContainer/HBoxContainer/InfoContainer/CodenameLabel
@onready var status_label: Label = $MarginContainer/HBoxContainer/InfoContainer/StatusContainer/StatusLabel
@onready var heart_rate_bar: ProgressBar = $MarginContainer/HBoxContainer/InfoContainer/VitalsContainer/HeartRateBar
@onready var stress_bar: ProgressBar = $MarginContainer/HBoxContainer/InfoContainer/VitalsContainer/StressBar
@onready var cover_bar: ProgressBar = $MarginContainer/HBoxContainer/InfoContainer/CoverBar

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_setup_style()

func _setup_style() -> void:
	# 添加玻璃效果的悬停样式
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)

func setup(data: Dictionary) -> void:
	agent_data = data
	_update_display()

func _update_display() -> void:
	if name_label:
		name_label.text = agent_data.get("name", "Unknown")
	if codename_label:
		codename_label.text = agent_data.get("codename", "N/A")
	if status_label:
		var status: String = agent_data.get("status", "待命")
		status_label.text = status
		status_label.add_theme_color_override("font_color", 
			COLOR_CORONA_ORANGE if status == "任务中" else COLOR_NEURON_BLUE)
	if heart_rate_bar:
		heart_rate_bar.value = agent_data.get("heart_rate", 70)
	if stress_bar:
		var stress: float = agent_data.get("stress", 30)
		stress_bar.value = stress
		# 高压力时变色
		if stress > 70:
			stress_bar.modulate = COLOR_STRESS_HIGH
		else:
			stress_bar.modulate = COLOR_NEURON_BLUE
	if cover_bar:
		cover_bar.value = agent_data.get("cover_strength", 100)

func _on_mouse_entered() -> void:
	modulate = Color(1.2, 1.2, 1.2, 1.0)

func _on_mouse_exited() -> void:
	if not is_dragging:
		modulate = Color.WHITE

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_start_drag(event.global_position)
			else:
				_end_drag()
	elif event is InputEventMouseMotion and is_dragging:
		global_position = event.global_position - drag_offset

func _start_drag(mouse_pos: Vector2) -> void:
	is_dragging = true
	drag_offset = mouse_pos - global_position
	z_index = 100
	modulate = Color(1.0, 1.0, 1.0, 0.8)
	drag_started.emit(self)

func _end_drag() -> void:
	is_dragging = false
	z_index = 0
	modulate = Color.WHITE
	drag_ended.emit(self)

func get_drag_data(_at_position: Vector2) -> Variant:
	# 创建拖拽预览
	var preview := Label.new()
	preview.text = agent_data.get("codename", "Agent")
	preview.add_theme_color_override("font_color", COLOR_NEURON_BLUE)
	set_drag_preview(preview)
	return agent_data
