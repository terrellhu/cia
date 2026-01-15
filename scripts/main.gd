extends Node
## 游戏主控制器
## 负责全局初始化和场景管理

const DESK_SCENE_PATH := "res://scenes/desk_scene.tscn"

func _ready() -> void:
	# 加载主界面场景
	_load_desk_scene()

func _load_desk_scene() -> void:
	var desk_scene := load(DESK_SCENE_PATH) as PackedScene
	if desk_scene:
		var instance := desk_scene.instantiate()
		add_child(instance)
	else:
		push_error("Failed to load desk scene: " + DESK_SCENE_PATH)
