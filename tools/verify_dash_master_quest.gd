extends Node

## 用法：godot --headless --path . --scene res://tools/verify_dash_master_quest.tscn

func _ready() -> void:
	await get_tree().process_frame
	Global.initialize_new_game()
	TaskManager.reset_for_new_game()
	var definition: QuestDefinition = TaskManager.get_quest_definition(&"dash_master_beads")
	assert(definition != null)
	assert(definition.completion_mode == QuestDefinition.CompletionMode.TURN_IN_REQUIRED)

	var bead_pickup := (load(ScenePaths.GLOWING_BEAD_PICKUP) as PackedScene).instantiate() as InteractItemPickup
	bead_pickup.collect_duration = 0.0
	bead_pickup.global_position = Vector2(144, 96)
	get_tree().root.add_child(bead_pickup)
	assert(not bead_pickup.visible)
	assert(MapManager.get_markers().is_empty())

	assert(TaskManager.activate_quest(&"dash_master_beads") == TaskManager.QuestState.ACTIVE)
	assert(bead_pickup.visible)
	assert(MapManager.get_markers().size() >= 1)
	assert(await bead_pickup.collect())
	for _i in range(4):
		Global.grant_item("quest_glowing_bead", 1, "test")
	assert(TaskManager.get_quest_item_count("quest_glowing_bead") == 5)
	assert(TaskManager.get_quest_state(&"dash_master_beads") == TaskManager.QuestState.READY_TO_TURN_IN)
	assert(TaskManager.turn_in_quest(&"dash_master_beads"))
	Global.grant_item("relic_believer_note", 1, "quest")
	assert(TaskManager.get_quest_state(&"dash_master_beads") == TaskManager.QuestState.COMPLETED)
	assert(int(Global.relic_counts.get("relic_believer_note", 0)) == 1)
	print("VERIFY_DASH_MASTER_QUEST_OK hidden_before_accept / ready_at_5 / relic_granted")
	get_tree().quit(0)
