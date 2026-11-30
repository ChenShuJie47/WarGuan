extends Node

## 任务与对话进度运行时。任务定义是 Resource，存档只保存 ID、数量和状态。

enum QuestState {
	INACTIVE,
	ACTIVE,
	READY_TO_TURN_IN,
	COMPLETED,
}

## 单例实例
static var instance: TaskManager

## NPC 对话记录：npc_id -> count
var npc_interactions: Dictionary = {}

## 旧任务完成标记，保留 unlock_ 前缀隐式能力解锁约定。
var tasks_completed: Dictionary = {}

## 特殊对话标记。
var special_dialogues_shown: Dictionary = {}

## 任务运行时状态：quest_id -> 状态字典。
var quest_progress: Dictionary = {}

## 任务道具总获得量：item_id -> count。用于激活前已存在的进度补算。
var quest_item_counts: Dictionary = {}

## 运行时任务定义缓存，不写入存档。
var _quest_definitions: Dictionary = {}

## 地图任务标记 ID，用于完成时精准移除。
var _quest_marker_ids: Array[StringName] = []

func _ready() -> void:
	instance = self
	_load_quest_catalog()
	# EventBus 位于 TaskManager 之后的 Autoload 顺序，延迟一帧后再接线。
	_connect_progress_signals.call_deferred()

## 加载 QuestCatalog。资源路径统一走 ScenePaths。
func _load_quest_catalog() -> void:
	var catalog := load(ScenePaths.QUEST_CATALOG) as QuestCatalog
	if catalog == null:
		return
	for definition in catalog.quests:
		register_quest_definition(definition)

## 订阅统一获取/事件信号。重复连接会被过滤。
func _connect_progress_signals() -> void:
	if EventBus == null or EventBus.instance == null:
		return
	if not EventBus.instance.item_acquired.is_connected(_on_item_acquired):
		EventBus.instance.item_acquired.connect(_on_item_acquired)
	if not EventBus.instance.world_event_activated.is_connected(_on_world_event_activated):
		EventBus.instance.world_event_activated.connect(_on_world_event_activated)

## 注册或替换一个任务定义。
func register_quest_definition(definition: QuestDefinition) -> void:
	if definition == null or definition.quest_id == &"":
		return
	_quest_definitions[String(definition.quest_id)] = definition

## 获取任务定义；不存在返回 null。
func get_quest_definition(quest_id: StringName) -> QuestDefinition:
	return _quest_definitions.get(String(quest_id), null) as QuestDefinition

## 获取全部已注册任务，供笔记 UI 使用。
func get_quest_definitions() -> Array[QuestDefinition]:
	var result: Array[QuestDefinition] = []
	for value in _quest_definitions.values():
		var definition: QuestDefinition = value as QuestDefinition
		if definition != null:
			result.append(definition)
	return result

## 记录 NPC 对话。
func record_npc_dialogue(npc_id: String) -> void:
	if npc_id == "":
		return
	npc_interactions[npc_id] = int(npc_interactions.get(npc_id, 0)) + 1

## 获取 NPC 对话次数。
func get_npc_dialogue_count(npc_id: String) -> int:
	return int(npc_interactions.get(npc_id, 0))

## 标记特殊对话已显示。走合并存档，避免交互当帧写盘。
func mark_special_dialogue_shown(dialogue_id: String) -> void:
	if dialogue_id == "":
		return
	special_dialogues_shown[dialogue_id] = true
	if Global.current_save_slot >= 0:
		SaveManager.request_auto_save(false)

## 检查特殊对话是否已显示。
func has_special_dialogue_been_shown(dialogue_id: String) -> bool:
	return dialogue_id in special_dialogues_shown

## 保留旧接口：完成以 unlock_ 开头的任务仍会解锁对应能力。
func complete_task(task_name: String) -> void:
	tasks_completed[task_name] = true
	if task_name.begins_with("unlock_") and Global != null:
		Global.unlock_ability(task_name.replace("unlock_", ""))

## 检查旧任务完成标记。
func is_task_complete(task_name: String) -> bool:
	return bool(tasks_completed.get(task_name, false))

## 激活任务。
## 返回值：激活后的 QuestState。重复调用幂等，不重复生成目标。
func activate_quest(quest_id: StringName) -> int:
	var id: String = String(quest_id)
	var definition: QuestDefinition = get_quest_definition(quest_id)
	if definition == null:
		push_warning("TaskManager: 未注册任务 %s" % id)
		return QuestState.INACTIVE
	var existing_state: int = get_quest_state(quest_id)
	if existing_state != QuestState.INACTIVE:
		return existing_state

	var progress: Dictionary = {
		"state": QuestState.ACTIVE,
		"obtained_ids": [],
		"counts": {},
		"activated_events": [],
		"ready_to_turn_in": false,
	}
	# PRE_EXISTING 允许激活前已获得的任务道具/世界事件直接计入。
	if definition.spawn_mode == QuestDefinition.SpawnMode.PRE_EXISTING:
		var required_ids: Array[String] = _collect_required_item_ids(definition)
		for item_id in required_ids:
			var count: int = get_quest_item_count(item_id)
			if count > 0:
				(progress["obtained_ids"] as Array).append(item_id)
				(progress["counts"] as Dictionary)[item_id] = count
		for objective in definition.objectives:
			if objective == null:
				continue
			for event_id in objective.target_events:
				if Global.world_events.has(String(event_id)) and not String(event_id) in (progress["activated_events"] as Array):
					(progress["activated_events"] as Array).append(String(event_id))
	quest_progress[id] = progress
	_emit_quest_state(quest_id, QuestState.ACTIVE)

	if definition.show_targets_on_map_on_activate:
		_add_quest_markers(definition)
	if definition.spawn_mode == QuestDefinition.SpawnMode.SPAWN_ON_ACTIVATE:
		for objective in definition.objectives:
			if objective != null:
				_emit_spawn_request(quest_id, objective.objective_id)
	_reevaluate_quest(definition)
	_request_save()
	return get_quest_state(quest_id)

## 获取任务状态。无记录返回 INACTIVE。
func get_quest_state(quest_id: StringName) -> int:
	var progress: Dictionary = quest_progress.get(String(quest_id), {})
	return int(progress.get("state", QuestState.INACTIVE))

## 对话条件便捷接口。
func is_quest_active(quest_id: StringName) -> bool:
	return get_quest_state(quest_id) == QuestState.ACTIVE

## 对话条件便捷接口。
func is_quest_ready_to_turn_in(quest_id: StringName) -> bool:
	return get_quest_state(quest_id) == QuestState.READY_TO_TURN_IN

## 对话条件便捷接口。
func is_quest_completed(quest_id: StringName) -> bool:
	return get_quest_state(quest_id) == QuestState.COMPLETED

## 获取任务运行时进度副本，供 UI 读取。
func get_quest_progress(quest_id: StringName) -> Dictionary:
	return (quest_progress.get(String(quest_id), {}) as Dictionary).duplicate(true)

## 获取任务道具总获得数量。
func get_quest_item_count(item_id: String) -> int:
	return int(quest_item_counts.get(item_id, 0))

## 查询并校验任务道具数量。
func has_quest_item(item_id: String, amount: int = 1) -> bool:
	return item_id != "" and get_quest_item_count(item_id) >= maxi(amount, 1)

## 主动消耗任务道具（出售、放置等世界交互）。
func consume_quest_item(item_id: String, amount: int = 1) -> bool:
	var cost: int = maxi(amount, 1)
	if not has_quest_item(item_id, cost):
		return false
	quest_item_counts[item_id] = get_quest_item_count(item_id) - cost
	_request_save()
	return true

## 判断某任务目标是否完成。
func is_objective_complete(quest_id: StringName, objective_id: StringName) -> bool:
	var definition: QuestDefinition = get_quest_definition(quest_id)
	if definition == null:
		return false
	var progress: Dictionary = quest_progress.get(String(quest_id), {})
	for objective in definition.objectives:
		if objective != null and objective.objective_id == objective_id:
			return _is_objective_complete(progress, objective)
	return false

## 交付任务。只有 READY_TO_TURN_IN 可成功。
func turn_in_quest(quest_id: StringName) -> bool:
	if get_quest_state(quest_id) != QuestState.READY_TO_TURN_IN:
		return false
	var definition: QuestDefinition = get_quest_definition(quest_id)
	var progress: Dictionary = quest_progress.get(String(quest_id), {})
	_consume_delivery_items(definition)
	progress["state"] = QuestState.COMPLETED
	progress["ready_to_turn_in"] = false
	tasks_completed[String(quest_id)] = true
	_remove_quest_markers(quest_id)
	_emit_quest_state(quest_id, QuestState.COMPLETED)
	_request_save()
	return true

## 交付任务时消耗对应任务道具，任务道具页随数量归零自然移除。
func _consume_delivery_items(definition: QuestDefinition) -> void:
	if definition == null:
		return
	var required: Dictionary = {}
	for objective in definition.objectives:
		if objective == null:
			continue
		for index in range(objective.required_item_ids.size()):
			var item_id: String = objective.required_item_ids[index]
			var count: int = 1
			if index < objective.required_counts.size():
				count = maxi(objective.required_counts[index], 1)
			required[item_id] = int(required.get(item_id, 0)) + count
	for item_id: String in required.keys():
		var remaining: int = maxi(get_quest_item_count(item_id) - int(required[item_id]), 0)
		quest_item_counts[item_id] = remaining

## 记录任务道具获得。更新任务道具总表与所有相关任务目标。
func notify_item_acquired(item_id: String, amount: int) -> void:
	if item_id == "" or amount <= 0:
		return
	quest_item_counts[item_id] = get_quest_item_count(item_id) + amount
	for definition in get_quest_definitions():
		var state: int = get_quest_state(definition.quest_id)
		if state != QuestState.ACTIVE and state != QuestState.READY_TO_TURN_IN:
			continue
		if definition.spawn_mode == QuestDefinition.SpawnMode.PRE_EXISTING and state == QuestState.READY_TO_TURN_IN:
			continue
		var progress: Dictionary = quest_progress.get(String(definition.quest_id), {})
		var touched: bool = false
		for objective in definition.objectives:
			if objective == null or not item_id in objective.required_item_ids:
				continue
			(progress["counts"] as Dictionary)[item_id] = get_quest_item_count(item_id)
			if not item_id in (progress["obtained_ids"] as Array):
				(progress["obtained_ids"] as Array).append(item_id)
			_emit_objective_progress(definition.quest_id, objective.objective_id)
			touched = true
		if touched:
			_reevaluate_quest(definition)
	_request_save()

## 记录世界事件激活。
func notify_world_event(event_id: StringName) -> void:
	if event_id == &"":
		return
	for definition in get_quest_definitions():
		var state: int = get_quest_state(definition.quest_id)
		if state != QuestState.ACTIVE and state != QuestState.READY_TO_TURN_IN:
			continue
		if definition.spawn_mode == QuestDefinition.SpawnMode.PRE_EXISTING and state == QuestState.READY_TO_TURN_IN:
			continue
		var progress: Dictionary = quest_progress.get(String(definition.quest_id), {})
		var touched: bool = false
		for objective in definition.objectives:
			if objective == null or not event_id in objective.target_events:
				continue
			var activated: Array = progress["activated_events"]
			if not String(event_id) in activated:
				activated.append(String(event_id))
			_emit_objective_progress(definition.quest_id, objective.objective_id)
			touched = true
		if touched:
			_reevaluate_quest(definition)
	_request_save()

## 清空所有动态任务标记。
func clear_quest_markers() -> void:
	for marker_id in _quest_marker_ids:
		if MapManager != null:
			MapManager.remove_marker(marker_id)
	_quest_marker_ids.clear()

## 重置为新游戏状态。
func reset_for_new_game() -> void:
	npc_interactions = {}
	tasks_completed = {}
	special_dialogues_shown = {}
	quest_progress = {}
	quest_item_counts = {}
	clear_quest_markers()

## 场景重新加载时保留存档进度，只刷新动态标记。
func reset_for_scene_load() -> void:
	clear_quest_markers()
	for definition in get_quest_definitions():
		var state: int = get_quest_state(definition.quest_id)
		if state == QuestState.ACTIVE or state == QuestState.READY_TO_TURN_IN:
			if definition.show_targets_on_map_on_activate:
				_add_quest_markers(definition)

## EventBus 回调：只消费 QUEST 分类，分类由 ItemData 决定。
func _on_item_acquired(item_id: String, amount: int, _context: Dictionary) -> void:
	var item: ItemData = Global.get_collection_registry().get_item(item_id)
	if item != null and item.category == ItemData.Category.QUEST:
		notify_item_acquired(item_id, amount)

## EventBus 回调：世界事件由 TaskManager 统一更新任务目标。
func _on_world_event_activated(event_id: StringName, _context: Dictionary) -> void:
	notify_world_event(event_id)

## 重新计算结果并推进任务状态。
func _reevaluate_quest(definition: QuestDefinition) -> void:
	var state: int = get_quest_state(definition.quest_id)
	if state != QuestState.ACTIVE:
		return
	var progress: Dictionary = quest_progress.get(String(definition.quest_id), {})
	var all_complete: bool = true
	for objective in definition.objectives:
		if objective == null:
			continue
		if not _is_objective_complete(progress, objective):
			all_complete = false
			break
	if not all_complete:
		return
	if definition.completion_mode == QuestDefinition.CompletionMode.AUTO_COMPLETE:
		progress["state"] = QuestState.COMPLETED
		tasks_completed[String(definition.quest_id)] = true
		_remove_quest_markers(definition.quest_id)
		_emit_quest_state(definition.quest_id, QuestState.COMPLETED)
	else:
		progress["state"] = QuestState.READY_TO_TURN_IN
		progress["ready_to_turn_in"] = true
		_emit_quest_state(definition.quest_id, QuestState.READY_TO_TURN_IN)

## 判断单个目标。
func _is_objective_complete(progress: Dictionary, objective: QuestObjective) -> bool:
	var counts: Dictionary = progress.get("counts", {})
	var item_condition: bool = objective.required_item_ids.is_empty()
	if not objective.required_item_ids.is_empty():
		var met_items: int = 0
		for index in range(objective.required_item_ids.size()):
			var item_id: String = objective.required_item_ids[index]
			var required: int = 1
			if index < objective.required_counts.size():
				required = objective.required_counts[index]
			if int(counts.get(item_id, 0)) >= maxi(required, 1):
				met_items += 1
		if objective.require_all:
			item_condition = met_items >= objective.required_item_ids.size()
		else:
			item_condition = met_items >= maxi(objective.required_count_any, 1)

	var event_condition: bool = objective.target_events.is_empty()
	if not objective.target_events.is_empty():
		var activated: Array = progress.get("activated_events", [])
		var met_events: int = 0
		for event_id in objective.target_events:
			if String(event_id) in activated:
				met_events += 1
		if objective.require_all:
			event_condition = met_events >= objective.target_events.size()
		else:
			event_condition = met_events >= maxi(objective.required_count_any, 1)
	return item_condition and event_condition

## 收集定义中出现的全部道具 ID。
func _collect_required_item_ids(definition: QuestDefinition) -> Array[String]:
	var result: Array[String] = []
	for objective in definition.objectives:
		if objective == null:
			continue
		for item_id in objective.required_item_ids:
			if not item_id in result:
				result.append(item_id)
	return result

## 添加任务目标地图标记。
func _add_quest_markers(definition: QuestDefinition) -> void:
	if MapManager == null:
		return
	for objective in definition.objectives:
		if objective == null or not objective.show_on_map or objective.map_icon == null:
			continue
		var marker_id: StringName = StringName("%s:%s" % [definition.quest_id, objective.objective_id])
		MapManager.add_marker(marker_id, objective.target_world_pos, objective.map_icon, "quest")
		if not marker_id in _quest_marker_ids:
			_quest_marker_ids.append(marker_id)

## 移除一个任务的全部地图标记。
func _remove_quest_markers(quest_id: StringName) -> void:
	var prefix: String = String(quest_id) + ":"
	for marker_id in _quest_marker_ids.duplicate():
		if not String(marker_id).begins_with(prefix):
			continue
		if MapManager != null:
			MapManager.remove_marker(marker_id)
		_quest_marker_ids.erase(marker_id)

## 广播任务状态变化。
func _emit_quest_state(quest_id: StringName, state: int) -> void:
	if EventBus != null and EventBus.instance != null:
		EventBus.instance.quest_state_changed.emit(quest_id, state)

## 广播目标进度变化。
func _emit_objective_progress(quest_id: StringName, objective_id: StringName) -> void:
	if EventBus != null and EventBus.instance != null:
		EventBus.instance.quest_objective_progressed.emit(quest_id, objective_id)

## 广播场景生成请求。
func _emit_spawn_request(quest_id: StringName, objective_id: StringName) -> void:
	if EventBus != null and EventBus.instance != null:
		EventBus.instance.quest_spawn_requested.emit(quest_id, objective_id, {"source": "quest"})

## 任务进度使用 SaveManager 合并窗口。
func _request_save() -> void:
	if Global != null and Global.current_save_slot >= 0:
		SaveManager.request_auto_save(false)
