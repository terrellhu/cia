extends Control
## 主界面场景控制器
## 全息战术控制台 (Tactical Holo-Station)

# 颜色定义
const COLOR_NEURON_BLUE := Color("#00F2FF")
const COLOR_CORONA_ORANGE := Color("#FFB000")
const COLOR_DEEP_BLUE_BLACK := Color("#020A10")

# 场景预加载
const AgentCardScene := preload("res://scenes/components/agent_card.tscn")
const POIDetailPanelScene := preload("res://scenes/components/poi_detail_panel.tscn")
const MissionResultPanelScene := preload("res://scenes/components/mission_result_panel.tscn")
const TimeControlPanelScene := preload("res://scenes/components/time_control_panel.tscn")
const WorldMapScene := preload("res://scenes/components/world_map.tscn")

# 资源引用
@onready var black_budget_value: Label = $MainLayout/VBoxContainer/TopStatusBar/HBoxContainer/ResourcesContainer/BlackBudget/Value
@onready var political_capital_value: Label = $MainLayout/VBoxContainer/TopStatusBar/HBoxContainer/ResourcesContainer/PoliticalCapital/Value
@onready var plausibility_value: Label = $MainLayout/VBoxContainer/TopStatusBar/HBoxContainer/ResourcesContainer/Plausibility/Value
@onready var date_label: Label = $MainLayout/VBoxContainer/TopStatusBar/HBoxContainer/DateTimeContainer/DateLabel
@onready var agent_list: VBoxContainer = $MainLayout/VBoxContainer/ContentArea/LeftAgentPanel/VBoxContainer/AgentList
@onready var map_container: Control = $MainLayout/VBoxContainer/ContentArea/CenterHoloMap/VBoxContainer/MapContainer
@onready var right_panel: VBoxContainer = $MainLayout/VBoxContainer/ContentArea/RightCommandPanel/VBoxContainer/CommandList

# 动态创建的组件
var poi_detail_panel: POIDetailPanel
var mission_result_panel: MissionResultPanel
var world_map: WorldMap
var time_control_panel: TimeControlPanel

# 系统
var mission_manager: MissionManager

# 游戏状态
var current_day: int = 1
var black_budget: int = 50000
var political_capital: int = 75
var plausibility: int = 100

# 特工数据
var agents: Array[Dictionary] = []

# 待处理的任务结果队列
var pending_results: Array[Dictionary] = []

func _ready() -> void:
	_setup_systems()
	_setup_panels()
	_apply_theme_colors()
	_update_resource_display()
	_load_demo_data()
	_spawn_agents()
	_spawn_pois()

func _setup_systems() -> void:
	# 创建任务管理器
	mission_manager = MissionManager.new()
	add_child(mission_manager)
	mission_manager.mission_completed.connect(_on_mission_completed)
	mission_manager.day_advanced.connect(_on_day_advanced)

func _setup_panels() -> void:
	# 创建 POI 详情面板
	poi_detail_panel = POIDetailPanelScene.instantiate()
	add_child(poi_detail_panel)
	poi_detail_panel.mission_started.connect(_on_mission_started)
	
	# 创建任务结果面板
	mission_result_panel = MissionResultPanelScene.instantiate()
	add_child(mission_result_panel)
	mission_result_panel.result_acknowledged.connect(_on_result_acknowledged)
	
	# 创建世界地图并添加到地图容器
	if map_container:
		world_map = WorldMapScene.instantiate()
		map_container.add_child(world_map)
		world_map.poi_clicked.connect(_on_poi_clicked)
		world_map.continent_selected.connect(_on_continent_selected)
	
	# 创建时间控制面板并添加到右侧面板
	time_control_panel = TimeControlPanelScene.instantiate()
	if right_panel:
		right_panel.add_child(time_control_panel)
		right_panel.move_child(time_control_panel, 0)
	time_control_panel.advance_day_requested.connect(_on_advance_day_requested)

func _apply_theme_colors() -> void:
	var labels := get_tree().get_nodes_in_group("ui_labels")
	for label in labels:
		if label is Label:
			label.add_theme_color_override("font_color", COLOR_NEURON_BLUE)

func _load_demo_data() -> void:
	agents = [
		{
			"id": "agent_001",
			"name": "Marcus Chen",
			"codename": "FALCON",
			"status": "待命",
			"heart_rate": 72,
			"stress": 25,
			"cover_strength": 95,
			"skills": {"stealth": 85, "social": 60, "tech": 70}
		},
		{
			"id": "agent_002",
			"name": "Elena Volkov",
			"codename": "SPECTER",
			"status": "待命",
			"heart_rate": 88,
			"stress": 45,
			"cover_strength": 80,
			"skills": {"stealth": 70, "social": 90, "tech": 55}
		},
		{
			"id": "agent_003",
			"name": "James Walker",
			"codename": "PHANTOM",
			"status": "待命",
			"heart_rate": 68,
			"stress": 15,
			"cover_strength": 100,
			"skills": {"stealth": 95, "social": 40, "tech": 60}
		}
	]
	
	# POI数据现在由 world_map 组件管理

func _spawn_agents() -> void:
	if not agent_list:
		return
	
	for child in agent_list.get_children():
		child.queue_free()
	
	for agent_data in agents:
		# 跳过正在执行任务的特工
		if agent_data.get("status") == "任务中":
			continue
		
		var card: AgentCard = AgentCardScene.instantiate()
		agent_list.add_child(card)
		card.setup(agent_data)
		card.drag_ended.connect(_on_agent_drag_ended)

func _spawn_pois() -> void:
	# POI 由 WorldMap 组件管理，这里什么都不需要做
	# world_map 在 _setup_panels() 中已经初始化
	pass

func _on_agent_drag_ended(agent_card: AgentCard) -> void:
	var drop_pos := agent_card.global_position + agent_card.size / 2
	
	# 检查是否拖放到 POI 详情面板
	if poi_detail_panel and poi_detail_panel.visible:
		var panel_rect := Rect2(poi_detail_panel.global_position, poi_detail_panel.size)
		if panel_rect.has_point(drop_pos):
			poi_detail_panel.set_agent(agent_card.agent_data)
			_spawn_agents()
			return
	
	# 检查是否拖放到 POI 标记
	for child in map_container.get_children():
		if child is POIMarker:
			var marker_rect := Rect2(child.global_position - Vector2(20, 20), Vector2(40, 40))
			if marker_rect.has_point(drop_pos):
				_on_poi_clicked(child.poi_data)
				poi_detail_panel.set_agent(agent_card.agent_data)
				break
	
	_spawn_agents()

func _on_continent_selected(continent_id: String) -> void:
	print("洲区域被选中: ", continent_id)

func _on_poi_clicked(poi_data: Dictionary) -> void:
	if poi_detail_panel:
		poi_detail_panel.show_poi(poi_data)

func _on_agent_assigned(poi_data: Dictionary, agent_data: Dictionary) -> void:
	_on_poi_clicked(poi_data)
	poi_detail_panel.set_agent(agent_data)

func _on_mission_started(poi_data: Dictionary, mission_type: String, agent_data: Dictionary) -> void:
	# 计算任务成本
	var costs := {
		"surveillance": 2000,
		"infiltrate": 8000,
		"sabotage": 15000,
		"extraction": 10000,
		"assassination": 25000
	}
	var cost: int = costs.get(mission_type, 5000)
	
	if black_budget < cost:
		print("资金不足！需要 $%d，当前 $%d" % [cost, black_budget])
		return
	
	# 扣除资金
	modify_black_budget(-cost)
	
	# 更新特工状态
	for i in range(agents.size()):
		if agents[i].get("id") == agent_data.get("id"):
			agents[i]["status"] = "任务中"
			break
	
	# 启动任务
	var mission: Dictionary = mission_manager.start_mission(poi_data, mission_type, agent_data)
	print("任务启动: ", mission.get("id"), " 成功率: ", mission.get("success_chance"), "%")
	
	# 刷新显示
	_spawn_agents()
	_update_time_control()

func _on_advance_day_requested() -> void:
	mission_manager.advance_day()

func _on_day_advanced(new_day: int) -> void:
	current_day = new_day
	_update_resource_display()
	_update_time_control()

func _on_mission_completed(result: Dictionary) -> void:
	pending_results.append(result)
	_apply_mission_consequences(result)
	_show_next_result()

func _apply_mission_consequences(result: Dictionary) -> void:
	var mission: Dictionary = result.get("mission", {})
	var agent_id: String = mission.get("agent", {}).get("id", "")
	var poi_id: String = mission.get("poi", {}).get("id", "")
	var consequences: Dictionary = result.get("consequences", {})
	
	# 更新特工状态
	for i in range(agents.size()):
		if agents[i].get("id") == agent_id:
			agents[i]["status"] = "待命"
			
			# 应用后果
			if consequences.has("cover_damage"):
				agents[i]["cover_strength"] = max(0, agents[i].get("cover_strength", 100) - consequences["cover_damage"])
			if consequences.has("agent_captured") and consequences["agent_captured"]:
				agents[i]["status"] = "被捕"
			break
	
	# 更新全局资源
	if consequences.has("plausibility_loss"):
		modify_plausibility(-consequences["plausibility_loss"])
	
	var rewards: Dictionary = result.get("rewards", {})
	if rewards.has("political_capital"):
		modify_political_capital(rewards["political_capital"])
	
	_spawn_agents()

func _show_next_result() -> void:
	if pending_results.is_empty():
		return
	
	if mission_result_panel and not mission_result_panel.visible:
		var result: Dictionary = pending_results.pop_front()
		mission_result_panel.show_result(result)

func _on_result_acknowledged() -> void:
	_show_next_result()
	_update_time_control()

func _update_time_control() -> void:
	if time_control_panel:
		time_control_panel.set_day(current_day)
		time_control_panel.set_active_missions(mission_manager.get_active_missions().size())

func _update_resource_display() -> void:
	if black_budget_value:
		black_budget_value.text = "$%s" % _format_number(black_budget)
	if political_capital_value:
		political_capital_value.text = str(political_capital)
	if plausibility_value:
		plausibility_value.text = str(plausibility)
	if date_label:
		date_label.text = "Day %d" % current_day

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

# 公共接口
func add_day() -> void:
	current_day += 1
	_update_resource_display()

func modify_black_budget(amount: int) -> void:
	black_budget = max(0, black_budget + amount)
	_update_resource_display()

func modify_political_capital(amount: int) -> void:
	political_capital = max(0, political_capital + amount)
	_update_resource_display()

func modify_plausibility(amount: int) -> void:
	plausibility = clamp(plausibility + amount, 0, 100)
	_update_resource_display()
