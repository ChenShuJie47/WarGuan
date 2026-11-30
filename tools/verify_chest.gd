extends Node

## 用法：godot --headless --path . --scene res://tools/verify_chest.tscn

func _ready() -> void:
	await get_tree().process_frame
	Global.initialize_new_game()
	var loot_table := load(ScenePaths.DEFAULT_CHEST_LOOT_TABLE) as ChestLootTable
	var appearance := load(ScenePaths.DEFAULT_CHEST_APPEARANCE) as ChestAppearance
	assert(appearance.closed_texture != null)
	assert(appearance.opened_texture != null)

	var normal_chest := _make_chest("verify_normal", loot_table, appearance)
	var coins_before: int = Global.player_coins
	assert(normal_chest.try_open())
	await normal_chest.open_finished
	assert(Global.player_coins >= coins_before + 5)
	assert(Global.is_chest_opened("verify_normal"))
	assert(get_tree().root.find_children("*", "CoinBurstEffect", true, false).size() >= 1)
	var spawned_pickups: Array[Node] = get_tree().root.find_children("*", "InteractItemPickup", true, false)
	assert(spawned_pickups.size() >= 1)
	assert(str(spawned_pickups[0].get("context_source")) == "chest")
	assert(not normal_chest.try_open())

	var empty_chest := _make_chest("verify_empty", loot_table, appearance)
	empty_chest.is_empty = true
	var empty_coins_before: int = Global.player_coins
	assert(empty_chest.try_open())
	await empty_chest.open_finished
	assert(Global.player_coins == empty_coins_before)

	var locked_chest := _make_chest("verify_locked", loot_table, appearance)
	locked_chest.requires_key = true
	locked_chest.key_cost = 1
	assert(not locked_chest.try_open())
	Global.add_keys(1)
	assert(locked_chest.try_open())
	await locked_chest.open_finished
	assert(Global.key_count == 0)

	var mimic_marker := Node2D.new()
	mimic_marker.name = "Mimic"
	var mimic_scene := PackedScene.new()
	assert(mimic_scene.pack(mimic_marker) == OK)
	mimic_marker.free()
	var mimic_chest := _make_chest("verify_mimic", null, appearance)
	mimic_chest.mimic_scene = mimic_scene
	assert(mimic_chest.try_open())
	await mimic_chest.open_finished
	assert(mimic_chest.get_parent().get_node_or_null("Mimic") != null)

	var save_snapshot: Dictionary = Global.get_save_data()
	Global.initialize_new_game()
	Global.load_save_data(save_snapshot)
	assert(Global.is_chest_opened("verify_normal"))
	normal_chest.free()
	var reopened_instance := _make_chest("verify_normal", loot_table, appearance)
	assert(not reopened_instance.try_open())

	var room := (load(ScenePaths.get_room_path("GrassLand1")) as PackedScene).instantiate()
	get_tree().root.add_child(room)
	var grass_chest := room.get_node("Items/BelieversChest") as Chest
	var grass_coins_before: int = Global.player_coins
	assert(grass_chest.try_open())
	await grass_chest.open_finished
	assert(Global.player_coins == grass_coins_before + 120)
	var relic_spawned: bool = get_tree().root.find_children("*", "InteractItemPickup", true, false).any(
		func(node: Node) -> bool:
			var item: ItemData = node.get("item_data") as ItemData
			return item != null and item.id == "relic_believers_rune"
	)
	assert(relic_spawned)
	print("VERIFY_CHEST_OK normal coins=", Global.player_coins, " opened=", Global.opened_chests.size())
	get_tree().quit(0)

func _make_chest(id: String, table: ChestLootTable, look: ChestAppearance) -> Chest:
	var chest := (load(ScenePaths.CHEST) as PackedScene).instantiate() as Chest
	chest.chest_id = id
	chest.room_id = "verify"
	chest.loot_table = table
	chest.appearance = look
	get_tree().root.add_child(chest)
	return chest
