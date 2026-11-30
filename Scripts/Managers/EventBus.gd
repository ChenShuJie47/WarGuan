extends Node

# 能力解锁信号
signal dash_unlocked()
signal double_jump_unlocked() 
signal glide_unlocked()
signal black_dash_unlocked()
signal wall_grip_unlocked()
signal super_dash_unlocked()
signal backstep_unlocked()
signal vertical_dash_unlocked()
signal map_unlocked()
signal water_breath_unlocked()

# 道具 / 任务 / 宝箱统一进度信号
## 某道具获取成功。context 仅用于记录与展示，不参与分类。
signal item_acquired(item_id: String, amount: int, context: Dictionary)
## 世界事件激活，例如法阵、剧情机关。
signal world_event_activated(event_id: StringName, context: Dictionary)
## 任务状态变化。
signal quest_state_changed(quest_id: StringName, new_state: int)
## 某任务目标进度变化。
signal quest_objective_progressed(quest_id: StringName, objective_id: StringName)
## 能力解锁。能力本体仍由 Global.unlocked_abilities 保存。
signal ability_unlocked(ability_id: String, context: Dictionary)
## 宝箱开启成功。
signal chest_opened(chest_id: String, loot_table_id: String, context: Dictionary)
## SPAWN_ON_ACTIVATE 任务要求场景生成目标。
signal quest_spawn_requested(quest_id: StringName, objective_id: StringName, context: Dictionary)

# 竞速挑战：某个阶段刷新了最佳时间时广播（参数：阶段序号、新最佳时间秒数）
signal race_best_time_updated(stage_number: int, best_time: float)

# 单例实例
static var instance: EventBus

## 广播「某阶段刷新了竞速最佳时间」。
## ★ 走这个入口而不是外部直接 emit：信号在声明类里被显式使用，才不会有 UNUSED_SIGNAL 告警。
func notify_race_best_time_updated(stage_number: int, best_time: float) -> void:
	race_best_time_updated.emit(stage_number, best_time)

## 广播世界事件激活。quest_id 等任务进度由 TaskManager 统一消费。
func notify_world_event_activated(event_id: StringName, context: Dictionary = {}) -> void:
	world_event_activated.emit(event_id, context)

## 广播宝箱开启。Global 统一写 opened_chests。
func notify_chest_opened(chest_id: String, loot_table_id: String, context: Dictionary = {}) -> void:
	chest_opened.emit(chest_id, loot_table_id, context)

func _ready():
	instance = self
	
	# 添加这行来"使用"信号，消除警告
	_use_signals()

# 这个函数只是为了使用信号，避免警告
func _use_signals():
	# 这些调用不会执行，只是为了让Godot知道信号被"使用"了
	if false:
		dash_unlocked.emit()
		double_jump_unlocked.emit()
		glide_unlocked.emit()
		black_dash_unlocked.emit()
		wall_grip_unlocked.emit()
		super_dash_unlocked.emit()
		backstep_unlocked.emit()
		vertical_dash_unlocked.emit()
		map_unlocked.emit()
		water_breath_unlocked.emit()
		item_acquired.emit("", 0, {})
		world_event_activated.emit(&"", {})
		quest_state_changed.emit(&"", 0)
		quest_objective_progressed.emit(&"", &"")
		ability_unlocked.emit("", {})
		chest_opened.emit("", "", {})
		quest_spawn_requested.emit(&"", &"", {})
