extends Control
class_name WorldMap
## 全球地图管理器
## 支持世界视图和洲级视图的切换

signal continent_selected(continent_id: String)
signal poi_clicked(poi_data: Dictionary)
signal view_changed(view_level: String)

# 视图级别
enum ViewLevel { WORLD, CONTINENT }

# 颜色定义
const COLOR_NEURON_BLUE := Color("#00F2FF")
const COLOR_CORONA_ORANGE := Color("#FFB000")
const COLOR_REGION_DEFAULT := Color(0, 0.6, 0.65, 0.3)
const COLOR_REGION_HOVER := Color(0, 0.95, 1, 0.5)

# 当前视图
var current_view: ViewLevel = ViewLevel.WORLD
var selected_continent: String = ""

# 五大洲定义
var continents := {
	"asia": {
		"name": "亚洲",
		"position": Vector2(0.65, 0.35),
		"color": Color(0.2, 0.6, 0.8, 0.4)
	},
	"europe": {
		"name": "欧洲",
		"position": Vector2(0.5, 0.25),
		"color": Color(0.3, 0.7, 0.5, 0.4)
	},
	"africa": {
		"name": "非洲",
		"position": Vector2(0.5, 0.55),
		"color": Color(0.8, 0.5, 0.3, 0.4)
	},
	"americas": {
		"name": "美洲",
		"position": Vector2(0.2, 0.4),
		"color": Color(0.7, 0.3, 0.5, 0.4)
	},
	"oceania": {
		"name": "大洋洲",
		"position": Vector2(0.8, 0.7),
		"color": Color(0.5, 0.8, 0.7, 0.4)
	}
}

# POI 数据（按洲分类）
var pois_by_continent := {
	"asia": [
		{"id": "poi_002", "name": "北京 - 中南海", "position": Vector2(0.7, 0.35), "stability": 80, "us_presence": 5, "heat": 30},
		{"id": "poi_004", "name": "平壤 - 指挥中心", "position": Vector2(0.75, 0.3), "stability": 60, "us_presence": 0, "heat": 50},
		{"id": "poi_006", "name": "东京 - 防卫省", "position": Vector2(0.85, 0.35), "stability": 90, "us_presence": 80, "heat": 20}
	],
	"europe": [
		{"id": "poi_001", "name": "莫斯科 - 红场", "position": Vector2(0.55, 0.25), "stability": 45, "us_presence": 20, "heat": 75},
		{"id": "poi_005", "name": "柏林 - 联邦议院", "position": Vector2(0.48, 0.22), "stability": 85, "us_presence": 75, "heat": 15}
	],
	"africa": [
		{"id": "poi_007", "name": "开罗 - 情报局", "position": Vector2(0.52, 0.5), "stability": 55, "us_presence": 35, "heat": 45}
	],
	"americas": [
		{"id": "poi_008", "name": "哈瓦那 - 革命广场", "position": Vector2(0.25, 0.42), "stability": 50, "us_presence": 10, "heat": 60}
	],
	"oceania": [],
	"middle_east": [
		{"id": "poi_003", "name": "德黑兰 - 核设施", "position": Vector2(0.58, 0.38), "stability": 35, "us_presence": 15, "heat": 85}
	]
}

# 节点引用
@onready var world_view: Control = $WorldView
@onready var continent_view: Control = $ContinentView
@onready var back_button: Button = $BackButton

# 场景预加载
const ContinentRegionScene := preload("res://scenes/components/continent_region.tscn")
const POIMarkerScene := preload("res://scenes/components/poi_marker.tscn")

func _ready() -> void:
	_setup_world_view()
	_setup_signals()
	show_world_view()

func _setup_signals() -> void:
	if back_button:
		back_button.pressed.connect(_on_back_pressed)
		back_button.visible = false

func _setup_world_view() -> void:
	if not world_view:
		return
	
	# 清空现有内容
	for child in world_view.get_children():
		child.queue_free()
	
	await get_tree().process_frame
	
	var map_size := world_view.size
	
	# 创建洲区域
	for continent_id in continents:
		var continent_data: Dictionary = continents[continent_id]
		var region: ContinentRegion = ContinentRegionScene.instantiate()
		world_view.add_child(region)
		
		var pos: Vector2 = continent_data.get("position", Vector2(0.5, 0.5))
		continent_data["id"] = continent_id
		continent_data["position"] = Vector2(pos.x * map_size.x, pos.y * map_size.y)
		
		region.setup(continent_data)
		region.region_clicked.connect(_on_continent_clicked)

func _setup_continent_view(continent_id: String) -> void:
	if not continent_view:
		return
	
	# 清空现有内容
	for child in continent_view.get_children():
		child.queue_free()
	
	await get_tree().process_frame
	
	var map_size := continent_view.size
	var pois: Array = pois_by_continent.get(continent_id, [])
	
	# 创建 POI 标记
	for poi_data in pois:
		var marker: POIMarker = POIMarkerScene.instantiate()
		continent_view.add_child(marker)
		
		var pos: Vector2 = poi_data.get("position", Vector2(0.5, 0.5))
		poi_data["position"] = Vector2(pos.x * map_size.x, pos.y * map_size.y)
		poi_data["continent"] = continent_id
		
		marker.setup(poi_data)
		marker.poi_clicked.connect(_on_poi_clicked_internal)

func show_world_view() -> void:
	current_view = ViewLevel.WORLD
	selected_continent = ""
	
	if world_view:
		world_view.visible = true
	if continent_view:
		continent_view.visible = false
	if back_button:
		back_button.visible = false
	
	view_changed.emit("world")

func show_continent_view(continent_id: String) -> void:
	selected_continent = continent_id
	current_view = ViewLevel.CONTINENT
	
	_setup_continent_view(continent_id)
	
	if world_view:
		world_view.visible = false
	if continent_view:
		continent_view.visible = true
	if back_button:
		back_button.visible = true
	
	view_changed.emit("continent")

func _on_continent_clicked(continent_id: String) -> void:
	continent_selected.emit(continent_id)
	
	# 动画过渡
	var tween := create_tween()
	tween.tween_property(world_view, "modulate:a", 0.0, 0.2)
	tween.tween_callback(func(): show_continent_view(continent_id))
	tween.tween_property(continent_view, "modulate:a", 1.0, 0.2).from(0.0)

func _on_back_pressed() -> void:
	# 返回世界视图动画
	var tween := create_tween()
	tween.tween_property(continent_view, "modulate:a", 0.0, 0.2)
	tween.tween_callback(func(): show_world_view())
	tween.tween_property(world_view, "modulate:a", 1.0, 0.2).from(0.0)

func _on_poi_clicked_internal(poi_data: Dictionary) -> void:
	poi_clicked.emit(poi_data)

func get_all_pois() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for continent_id in pois_by_continent:
		var pois: Array = pois_by_continent[continent_id]
		for poi in pois:
			result.append(poi)
	return result
