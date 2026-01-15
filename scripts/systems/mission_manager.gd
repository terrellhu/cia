extends Node
class_name MissionManager
## 任务管理器
## 处理任务执行、结果计算和时间推进

signal mission_completed(result: Dictionary)
signal day_advanced(new_day: int)
signal resource_changed(resource_type: String, new_value: int)

# 任务状态
enum MissionStatus { PENDING, IN_PROGRESS, SUCCESS, FAILURE, COMPROMISED }

# 活跃任务列表
var active_missions: Array[Dictionary] = []
var completed_missions: Array[Dictionary] = []
var current_day: int = 1

# 任务类型定义
var mission_configs := {
	"surveillance": {
		"name": "监控侦察",
		"duration": 1,
		"base_success": 85,
		"skill_weight": {"stealth": 0.3, "tech": 0.5, "social": 0.2},
		"heat_increase": 5,
		"rewards": {"intel": 1, "us_presence": 5}
	},
	"infiltrate": {
		"name": "渗透行动",
		"duration": 2,
		"base_success": 65,
		"skill_weight": {"stealth": 0.6, "tech": 0.2, "social": 0.2},
		"heat_increase": 15,
		"rewards": {"intel": 3, "us_presence": 10}
	},
	"sabotage": {
		"name": "破坏行动",
		"duration": 2,
		"base_success": 50,
		"skill_weight": {"stealth": 0.4, "tech": 0.4, "social": 0.2},
		"heat_increase": 30,
		"rewards": {"stability_damage": 20, "us_presence": 5}
	},
	"extraction": {
		"name": "人员撤离",
		"duration": 1,
		"base_success": 70,
		"skill_weight": {"stealth": 0.5, "tech": 0.2, "social": 0.3},
		"heat_increase": 20,
		"rewards": {"agent_rescued": true}
	},
	"assassination": {
		"name": "定点清除",
		"duration": 3,
		"base_success": 40,
		"skill_weight": {"stealth": 0.7, "tech": 0.1, "social": 0.2},
		"heat_increase": 50,
		"rewards": {"stability_damage": 40, "political_capital": 10}
	}
}

func start_mission(poi_data: Dictionary, mission_type: String, agent_data: Dictionary) -> Dictionary:
	var config: Dictionary = mission_configs.get(mission_type, {})
	if config.is_empty():
		return {"error": "Invalid mission type"}
	
	var mission := {
		"id": "mission_%d_%s" % [current_day, mission_type],
		"type": mission_type,
		"config": config,
		"poi": poi_data,
		"agent": agent_data,
		"start_day": current_day,
		"end_day": current_day + config.get("duration", 1),
		"status": MissionStatus.IN_PROGRESS,
		"success_chance": _calculate_success_chance(config, agent_data, poi_data)
	}
	
	active_missions.append(mission)
	return mission

func _calculate_success_chance(config: Dictionary, agent: Dictionary, poi: Dictionary) -> float:
	var base: float = config.get("base_success", 50)
	var skills: Dictionary = agent.get("skills", {})
	var weights: Dictionary = config.get("skill_weight", {})
	
	# 技能加成
	var skill_bonus := 0.0
	for skill_name in weights:
		var skill_value: float = skills.get(skill_name, 50)
		var weight: float = weights[skill_name]
		skill_bonus += (skill_value - 50) * weight * 0.5
	
	# 热度惩罚
	var heat: float = poi.get("heat", 0)
	var heat_penalty := heat * 0.2
	
	# 掩护强度加成
	var cover: float = agent.get("cover_strength", 100)
	var cover_bonus := (cover - 50) * 0.1
	
	# 压力惩罚
	var stress: float = agent.get("stress", 0)
	var stress_penalty := stress * 0.15
	
	return clampf(base + skill_bonus + cover_bonus - heat_penalty - stress_penalty, 5, 95)

func advance_day() -> void:
	current_day += 1
	day_advanced.emit(current_day)
	_process_missions()

func _process_missions() -> void:
	var to_remove: Array[int] = []
	
	for i in range(active_missions.size()):
		var mission := active_missions[i]
		if mission["end_day"] <= current_day:
			var result := _resolve_mission(mission)
			completed_missions.append(result)
			mission_completed.emit(result)
			to_remove.append(i)
	
	# 从后往前删除以避免索引问题
	for i in range(to_remove.size() - 1, -1, -1):
		active_missions.remove_at(to_remove[i])

func _resolve_mission(mission: Dictionary) -> Dictionary:
	var roll := randf() * 100.0
	var success_chance: float = mission["success_chance"]
	var is_success := roll <= success_chance
	var is_compromised := roll > 90  # 大失败
	
	var result := {
		"mission": mission,
		"success": is_success,
		"compromised": is_compromised and not is_success,
		"roll": roll,
		"success_chance": success_chance,
		"day_completed": current_day,
		"rewards": {},
		"consequences": {}
	}
	
	var config: Dictionary = mission["config"]
	var poi: Dictionary = mission["poi"]
	
	if is_success:
		result["status"] = MissionStatus.SUCCESS
		result["rewards"] = config.get("rewards", {}).duplicate()
		result["report"] = _generate_success_report(mission)
	elif is_compromised:
		result["status"] = MissionStatus.COMPROMISED
		result["consequences"] = {
			"heat_increase": config.get("heat_increase", 10) * 2,
			"cover_damage": 30,
			"plausibility_loss": 15,
			"agent_captured": randf() < 0.3
		}
		result["report"] = _generate_compromised_report(mission)
	else:
		result["status"] = MissionStatus.FAILURE
		result["consequences"] = {
			"heat_increase": config.get("heat_increase", 10),
			"cover_damage": 10
		}
		result["report"] = _generate_failure_report(mission)
	
	return result

func _generate_success_report(mission: Dictionary) -> String:
	var agent_name: String = mission["agent"].get("codename", "特工")
	var poi_name: String = mission["poi"].get("name", "目标地点")
	var mission_name: String = mission["config"].get("name", "任务")
	
	var templates := [
		"%s 在 %s 成功完成了 %s。行动顺利，未引起当地注意。",
		"[机密] %s 已于 %s 完成 %s。目标达成，特工安全撤离。",
		"行动报告：%s 执行 %s（%s）—— 任务成功。"
	]
	return templates[randi() % templates.size()] % [agent_name, poi_name, mission_name]

func _generate_failure_report(mission: Dictionary) -> String:
	var agent_name: String = mission["agent"].get("codename", "特工")
	var poi_name: String = mission["poi"].get("name", "目标地点")
	
	var templates := [
		"%s 在 %s 的行动未能达成预期目标。建议重新评估后再次尝试。",
		"[机密] %s 于 %s 执行任务失败。特工已安全撤离，但目标未完成。",
		"行动报告：任务未成功。%s 在 %s 遭遇意外情况，被迫中止。"
	]
	return templates[randi() % templates.size()] % [agent_name, poi_name]

func _generate_compromised_report(mission: Dictionary) -> String:
	var agent_name: String = mission["agent"].get("codename", "特工")
	var poi_name: String = mission["poi"].get("name", "目标地点")
	
	var templates := [
		"[紧急] %s 在 %s 的行动暴露！当地媒体已开始报道。需要立即进行危机公关。",
		"[红色警报] %s 身份可能已被识破。%s 方面正在调查。建议启动应急协议。",
		"灾难性失败：%s 的行动导致国际关注。%s 局势急剧恶化。"
	]
	return templates[randi() % templates.size()] % [agent_name, poi_name]

func get_active_missions() -> Array[Dictionary]:
	return active_missions

func get_missions_for_agent(agent_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for mission in active_missions:
		if mission["agent"].get("id") == agent_id:
			result.append(mission)
	return result

func get_missions_for_poi(poi_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for mission in active_missions:
		if mission["poi"].get("id") == poi_id:
			result.append(mission)
	return result
