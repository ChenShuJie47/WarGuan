extends Node

## 用法：godot --headless --path . --scene res://tools/verify_quest_flow.tscn

var _spawn_requests: int = 0

func _ready() -> void:
	await get_tree().process_frame
	Global.initialize_new_game()
	TaskManager.reset_for_new_game()
	EventBus.instance.quest_spawn_requested.connect(_on_spawn_requested)

	var same_item_quest := _make_quest(&"verify_same_item", QuestDefinition.CompletionMode.AUTO_COMPLETE, QuestDefinition.SpawnMode.PRE_EXISTING)
	var same_objective := QuestObjective.new()
	same_objective.objective_id = &"collect_herbs"
	same_objective.required_item_ids.assign(["quest_herb"])
	same_objective.required_counts.assign([3])
	same_item_quest.objectives.append(same_objective)
	TaskManager.register_quest_definition(same_item_quest)
	assert(TaskManager.activate_quest(same_item_quest.quest_id) == TaskManager.QuestState.ACTIVE)
	TaskManager.notify_item_acquired("quest_herb", 3)
	assert(TaskManager.get_quest_state(same_item_quest.quest_id) == TaskManager.QuestState.COMPLETED)

	var distinct_quest := _make_quest(&"verify_distinct_items", QuestDefinition.CompletionMode.TURN_IN_REQUIRED, QuestDefinition.SpawnMode.PRE_EXISTING)
	var distinct_objective := QuestObjective.new()
	distinct_objective.objective_id = &"collect_set"
	distinct_objective.required_item_ids.assign(["quest_herb", "quest_gear", "quest_letter"])
	distinct_objective.required_counts.assign([1, 1, 1])
	distinct_objective.require_all = true
	distinct_quest.objectives.append(distinct_objective)
	TaskManager.register_quest_definition(distinct_quest)
	TaskManager.notify_item_acquired("quest_herb", 1)
	TaskManager.notify_item_acquired("quest_gear", 1)
	TaskManager.notify_item_acquired("quest_letter", 1)
	assert(TaskManager.activate_quest(distinct_quest.quest_id) == TaskManager.QuestState.READY_TO_TURN_IN)
	assert(TaskManager.turn_in_quest(distinct_quest.quest_id))
	assert(TaskManager.get_quest_state(distinct_quest.quest_id) == TaskManager.QuestState.COMPLETED)

	var event_quest := _make_quest(&"verify_events", QuestDefinition.CompletionMode.AUTO_COMPLETE, QuestDefinition.SpawnMode.PRE_EXISTING)
	var event_objective := QuestObjective.new()
	event_objective.objective_id = &"activate_two"
	event_objective.target_events.assign([&"event_a", &"event_b", &"event_c"])
	event_objective.require_all = false
	event_objective.required_count_any = 2
	event_objective.show_on_map = true
	event_objective.target_world_pos = Vector2(64, 96)
	event_objective.map_icon = GradientTexture2D.new()
	event_quest.objectives.append(event_objective)
	event_quest.show_targets_on_map_on_activate = true
	TaskManager.register_quest_definition(event_quest)
	TaskManager.activate_quest(event_quest.quest_id)
	assert(MapManager.get_markers().has(StringName("verify_events:activate_two")))
	Global.activate_world_event(&"event_a")
	Global.activate_world_event(&"event_b")
	assert(TaskManager.get_quest_state(event_quest.quest_id) == TaskManager.QuestState.COMPLETED)
	assert(not MapManager.get_markers().has(StringName("verify_events:activate_two")))

	var pre_event_quest := _make_quest(&"verify_pre_events", QuestDefinition.CompletionMode.AUTO_COMPLETE, QuestDefinition.SpawnMode.PRE_EXISTING)
	var pre_event_objective := QuestObjective.new()
	pre_event_objective.objective_id = &"existing_events"
	pre_event_objective.target_events.assign([&"event_a", &"event_b"])
	pre_event_quest.objectives.append(pre_event_objective)
	TaskManager.register_quest_definition(pre_event_quest)
	assert(TaskManager.activate_quest(pre_event_quest.quest_id) == TaskManager.QuestState.COMPLETED)

	var spawn_quest := _make_quest(&"verify_spawn", QuestDefinition.CompletionMode.AUTO_COMPLETE, QuestDefinition.SpawnMode.SPAWN_ON_ACTIVATE)
	var spawn_objective := QuestObjective.new()
	spawn_objective.objective_id = &"spawn_target"
	spawn_quest.objectives.append(spawn_objective)
	TaskManager.register_quest_definition(spawn_quest)
	TaskManager.activate_quest(spawn_quest.quest_id)
	assert(_spawn_requests == 1)

	print("VERIFY_QUEST_FLOW_OK same_item=COMPLETED distinct=TURNED_IN events=COMPLETED")
	get_tree().quit(0)

func _make_quest(quest_id: StringName, completion_mode: int, spawn_mode: int) -> QuestDefinition:
	var quest := QuestDefinition.new()
	quest.quest_id = quest_id
	quest.title = String(quest_id)
	quest.completion_mode = completion_mode
	quest.spawn_mode = spawn_mode
	return quest

func _on_spawn_requested(_quest_id: StringName, _objective_id: StringName, _context: Dictionary) -> void:
	_spawn_requests += 1
