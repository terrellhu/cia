extends PanelContainer
class_name POIDetailPanel
## POI 详情面板
## 显示地点详细信息和可执行任务

signal mission_started(poi_data: Dictionary, mission_type: String, assigned_agent: Dictionary)
signal panel_closed()

# 颜色定义
const COLOR_NEURON_BLUE := Color("#00F2FF")
const COLOR_CORONA_ORANGE := Color("#FFB000")
const COLOR_ALERT_RED := Color("#FF3333")
const COLOR_STABLE_GREEN := Color("#33FF88")

# 当前数据
var current_poi: Dictionary = {}
var selected_agent: Dictionary = {}

# 节点引用
@onready var title_label: Label = $MarginContainer/VBoxContainer/Header/TitleLabel
@onready var close_button: Button = $MarginContainer/VBoxContainer/Header/CloseButton
@onready var stability_bar: ProgressBar = $MarginContainer/VBoxContainer/StatsContainer/StabilityBar
@onready var us_presence_bar: ProgressBar = $MarginContainer/VBoxContainer/StatsContainer/USPresenceBar
@onready var heat_bar: ProgressBar = $MarginContainer/VBoxContainer/StatsContainer/HeatBar
@onready var stability_label: Label = $MarginContainer/VBoxContainer/StatsContainer/StabilityLabel
@onready var us_presence_label: Label = $MarginContainer/VBoxContainer/StatsContainer/USPresenceLabel
@onready var heat_label: Label = $MarginContainer/VBoxContainer/StatsContainer/HeatLabel
@onready var mission_buttons: VBoxContainer = $MarginContainer/VBoxContainer/MissionButtons
@onready var agent_slot: PanelContainer = $MarginContainer/VBoxContainer/AgentAssignment/AgentSlot
@onready var start_mission_btn: Button = $MarginContainer/VBoxContainer/StartMissionButton

# 任务类型定义
var mission_types := {
	"surveillance": {"name": "监控侦察", "cost": 2000, "risk": "低"},
	"infiltrate": {"name": "渗透行动", "cost": 8000, "risk": "中"},
	"sabotage": {"name": "破坏行动", "cost": 15000, "risk": "高"},
	"extraction": {"name": "人员撤离", "cost": 10000, "risk": "中"},
	"assassination": {"name": "定点清除", "cost": 25000, "risk": "极高"}
}

var selected_mission: String = ""

func _ready() -> void:
	visible = false
	_setup_signals()
	_create_mission_buttons()

func _setup_signals() -> void:
	if close_button:
		close_button.pressed.connect(_on_close_pressed)
	if start_mission_btn:
		start_mission_btn.pressed.connect(_on_start_mission_pressed)
		start_mission_btn.disabled = true

func _create_mission_buttons() -> void:
	if not mission_buttons:
		return
	
	for child in mission_buttons.get_children():
		child.queue_free()
	
	for mission_id in mission_types:
		var mission: Dictionary = mission_types[mission_id]
		var btn := Button.new()
		btn.text = "%s ($%s) [%s风险]" % [mission["name"], _format_number(mission["cost"]), mission["risk"]]
		btn.pressed.connect(_on_mission_selected.bind(mission_id))
		mission_buttons.add_child(btn)

func show_poi(poi_data: Dictionary) -> void:
	current_poi = poi_data
	selected_mission = ""
	selected_agent = {}
	_update_display()
	visible = true
	
	# 动画效果
	modulate.a = 0
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.2)

func _update_display() -> void:
	if title_label:
		title_label.text = current_poi.get("name", "Unknown Location")
	
	var stability: float = current_poi.get("stability", 50)
	var us_presence: float = current_poi.get("us_presence", 0)
	var heat: float = current_poi.get("heat", 0)
	
	if stability_bar:
		stability_bar.value = stability
		stability_bar.modulate = COLOR_STABLE_GREEN if stability > 60 else (COLOR_CORONA_ORANGE if stability > 30 else COLOR_ALERT_RED)
	if stability_label:
		stability_label.text = "稳定性: %d%%" % int(stability)
	
	if us_presence_bar:
		us_presence_bar.value = us_presence
	if us_presence_label:
		us_presence_label.text = "美国影响力: %d%%" % int(us_presence)
	
	if heat_bar:
		heat_bar.value = heat
		heat_bar.modulate = COLOR_ALERT_RED if heat > 70 else (COLOR_CORONA_ORANGE if heat > 40 else COLOR_NEURON_BLUE)
	if heat_label:
		heat_label.text = "热度: %d%%" % int(heat)
	
	_update_start_button()

func _on_mission_selected(mission_id: String) -> void:
	selected_mission = mission_id
	
	# 高亮选中的任务按钮
	var keys: Array = mission_types.keys()
	for i in range(mission_buttons.get_child_count()):
		var btn := mission_buttons.get_child(i) as Button
		var mid: String = keys[i] as String
		if mid == mission_id:
			btn.modulate = COLOR_CORONA_ORANGE
		else:
			btn.modulate = Color.WHITE
	
	_update_start_button()

func set_agent(agent_data: Dictionary) -> void:
	selected_agent = agent_data
	if agent_slot:
		# 显示已指派的特工
		for child in agent_slot.get_children():
			child.queue_free()
		
		if not agent_data.is_empty():
			var label := Label.new()
			label.text = agent_data.get("codename", "Unknown")
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			agent_slot.add_child(label)
	
	_update_start_button()

func _update_start_button() -> void:
	if start_mission_btn:
		var can_start := not selected_mission.is_empty() and not selected_agent.is_empty()
		start_mission_btn.disabled = not can_start
		
		if can_start:
			var cost: int = mission_types[selected_mission]["cost"]
			start_mission_btn.text = "开始任务 (-$%s)" % _format_number(cost)
		else:
			start_mission_btn.text = "请选择任务和特工"

func _on_start_mission_pressed() -> void:
	if selected_mission.is_empty() or selected_agent.is_empty():
		return
	
	mission_started.emit(current_poi, selected_mission, selected_agent)
	_close_panel()

func _on_close_pressed() -> void:
	_close_panel()

func _close_panel() -> void:
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.15)
	tween.tween_callback(func(): visible = false)
	panel_closed.emit()

func can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return data is Dictionary and data.has("codename")

func drop_data(_at_position: Vector2, data: Variant) -> void:
	if data is Dictionary:
		set_agent(data)

func _format_number(value: int) -> String:
	var s := str(value)
	var result := ""
	var count := 0
	for i in range(s.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			result = "," + result
		result = s[i] + result
		count += 1
	return result
