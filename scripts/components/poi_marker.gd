extends Control
class_name POIMarker
## 地图兴趣点(POI)标记组件
## 显示位置信息并支持特工拖放指派

signal poi_clicked(poi_data: Dictionary)
signal agent_assigned(poi_data: Dictionary, agent_data: Dictionary)

# 颜色定义
const COLOR_NEURON_BLUE := Color("#00F2FF")
const COLOR_CORONA_ORANGE := Color("#FFB000")
const COLOR_ALERT_RED := Color("#FF3333")
const COLOR_STABLE_GREEN := Color("#33FF88")

# POI 数据
var poi_data: Dictionary = {}
var is_hovered := false

# 节点引用
@onready var marker_button: Button = $MarkerButton
@onready var label: Label = $Label
@onready var pulse_effect: ColorRect = $PulseEffect
@onready var heat_indicator: ColorRect = $HeatIndicator

func _ready() -> void:
	_setup_signals()

func _setup_signals() -> void:
	if marker_button:
		marker_button.pressed.connect(_on_marker_pressed)
		marker_button.mouse_entered.connect(_on_mouse_entered)
		marker_button.mouse_exited.connect(_on_mouse_exited)

func setup(data: Dictionary) -> void:
	poi_data = data
	_update_display()
	position = data.get("position", Vector2.ZERO)

func _update_display() -> void:
	if label:
		label.text = poi_data.get("name", "Unknown")
	
	# 根据热度值调整颜色
	var heat: float = poi_data.get("heat", 0)
	var stability: float = poi_data.get("stability", 100)
	
	if heat_indicator:
		if heat > 70:
			heat_indicator.color = COLOR_ALERT_RED
			_start_pulse()
		elif heat > 40:
			heat_indicator.color = COLOR_CORONA_ORANGE
		else:
			heat_indicator.color = COLOR_NEURON_BLUE
			_stop_pulse()

func _start_pulse() -> void:
	if pulse_effect:
		var tween := create_tween().set_loops()
		tween.tween_property(pulse_effect, "modulate:a", 0.3, 0.5)
		tween.tween_property(pulse_effect, "modulate:a", 1.0, 0.5)

func _stop_pulse() -> void:
	if pulse_effect:
		pulse_effect.modulate.a = 0.0

func _on_marker_pressed() -> void:
	poi_clicked.emit(poi_data)

func _on_mouse_entered() -> void:
	is_hovered = true
	if label:
		label.visible = true
	scale = Vector2(1.2, 1.2)

func _on_mouse_exited() -> void:
	is_hovered = false
	if label:
		label.visible = false
	scale = Vector2.ONE

func can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	# 接受特工数据拖放
	return data is Dictionary and data.has("codename")

func drop_data(_at_position: Vector2, data: Variant) -> void:
	if data is Dictionary:
		agent_assigned.emit(poi_data, data)

func set_us_presence(value: float) -> void:
	poi_data["us_presence"] = value
	_update_display()

func set_heat(value: float) -> void:
	poi_data["heat"] = clamp(value, 0, 100)
	_update_display()

func set_stability(value: float) -> void:
	poi_data["stability"] = clamp(value, 0, 100)
	_update_display()
