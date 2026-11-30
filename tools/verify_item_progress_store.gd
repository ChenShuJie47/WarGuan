extends Node

## 用法：godot --headless --path . --scene res://tools/verify_item_progress_store.tscn

func _ready() -> void:
	await get_tree().process_frame
	Global.initialize_new_game()
	var old_save: Dictionary = {
		"unlocked_abilities": {"dash": true},
		"collected_items": ["legacy_item"],
	}
	Global.load_save_data(old_save)
	assert(not bool(Global.unlocked_abilities.get("water_breath", true)))
	assert(Global.relic_counts.is_empty())
	assert(Global.key_count == 0)
	assert(Global.unlocked_tokens.is_empty())
	assert(Global.opened_chests.is_empty())
	assert(Global.world_events.is_empty())
	assert(TaskManager.quest_progress.is_empty())
	assert(TaskManager.quest_item_counts.is_empty())

	Global.grant_item("key_small", 2)
	Global.grant_item("relic_ancient", 3)
	Global.grant_item("quest_glowing_bead", 4)
	Global.grant_ability("water_breath")
	Global.activate_world_event(&"verify_world_event")
	if EventBus != null and EventBus.instance != null:
		EventBus.instance.notify_chest_opened("verify_chest", "verify_loot", {"source": "chest"})

	assert(Global.key_count == 2)
	assert(int(Global.relic_counts.get("relic_ancient", 0)) == 3)
	assert(TaskManager.get_quest_item_count("quest_glowing_bead") == 4)
	assert(Global.is_ability_unlocked("water_breath"))
	assert(bool(Global.world_events.get("verify_world_event", false)))
	assert(Global.is_chest_opened("verify_chest"))

	var save_data: Dictionary = Global.get_save_data()
	assert(save_data.has("relic_counts"))
	assert(save_data.has("key_count"))
	assert(save_data.has("quest_progress"))
	assert(save_data.has("quest_item_counts"))
	print("VERIFY_ITEM_PROGRESS_STORE_OK")
	get_tree().quit(0)
