extends Control
class_name ContinentRegion
## 洲区域组件
## 在世界地图视图中显示可点击的洲区域

signal region_clicked(continent_id: String)

# 颜色定义
const COLOR_DEFAULT := Color(0, 0.6, 0.65, 0.3)
const COLOR_HOVER := Color(0, 0.95, 1, 0.5)

# 区域数据
var continent_data: Dictionary = {}
var is_hovered := false

# 节点引用
@onready var region_button: Button = $RegionButton
@onready var label: Label = $Label
@onready var glow_effect: ColorRect = $GlowEffect

func _ready() -> void:
	_setup_signals()

func _setup_signals() -> void:
	if region_button:
		region_button.pressed.connect(_on_region_pressed)
		region_button.mouse_entered.connect(_on_mouse_entered)
		region_button.mouse_exited.connect(_on_mouse_exited)

func setup(data: Dictionary) -> void:
	continent_data = data
	position = data.get("position", Vector2.ZERO)
	
	if label:
		label.text = data.get("name", "Unknown")
		label.visible = false
	
	if glow_effect:
		var color: Color = data.get("color", COLOR_DEFAULT)
		glow_effect.color = color

func _on_region_pressed() -> void:
	region_clicked.emit(continent_data.get("id", ""))

func _on_mouse_entered() -> void:
	is_hovered = true
	if label:
		label.visible = true
	if glow_effect:
		glow_effect.color = COLOR_HOVER
	
	# 放大效果
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(1.15, 1.15), 0.2)

func _on_mouse_exited() -> void:
	is_hovered = false
	if label:
		label.visible = false
	if glow_effect:
		var color: Color = continent_data.get("color", COLOR_DEFAULT)
		glow_effect.color = color
	
	# 恢复大小
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2.ONE, 0.2)
