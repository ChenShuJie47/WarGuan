extends Node

## 用法：godot --headless --path . --scene res://tools/verify_item_acquire.tscn

var _acquired_sources: Array[String] = []

func _ready() -> void:
	await get_tree().process_frame
	Global.initialize_new_game()
	EventBus.instance.item_acquired.connect(_on_item_acquired)
	var registry := CollectionRegistry.new()
	var main_game := (load(ScenePaths.GAME_MAIN) as PackedScene).instantiate()
	get_tree().root.add_child(main_game)
	await get_tree().process_frame

	var touch_pickup := (load(ScenePaths.WORLD_ITEM_PICKUP) as PackedScene).instantiate() as WorldItemPickup
	touch_pickup.item_data = registry.get_item("relic_ancient")
	touch_pickup.amount = 2
	touch_pickup.collect_duration = 0.0
	get_tree().root.add_child(touch_pickup)
	assert(await touch_pickup.collect())
	assert(int(Global.relic_counts.get("relic_ancient", 0)) == 2)

	var interact_pickup := (load(ScenePaths.INTERACT_ITEM_PICKUP) as PackedScene).instantiate() as InteractItemPickup
	interact_pickup.item_data = registry.get_item("quest_glowing_bead")
	interact_pickup.amount = 3
	interact_pickup.collect_duration = 0.0
	get_tree().root.add_child(interact_pickup)
	assert(await interact_pickup.collect())
	assert(TaskManager.get_quest_item_count("quest_glowing_bead") == 3)

	Global.player_coins = 500
	var merchant := (load(ScenePaths.NPC_GRASSLAND_MERCHANT) as PackedScene).instantiate()
	get_tree().root.add_child(merchant)
	assert(bool(merchant.call("purchase", "map")))
	assert(Global.is_ability_unlocked("map"))
	assert(Global.is_item_collected("map"))

	Global.grant_item("key_small", 4)
	assert(Global.key_count == 4)

	var ability_pickup := (load(ScenePaths.ABILITY_ITEM_PICKUP) as PackedScene).instantiate() as AbilityItemPickup
	ability_pickup.setup_ability(registry.get_ability("water_breath"), registry.get_item("odd_pearl"))
	ability_pickup.collect_duration = 0.0
	get_tree().root.add_child(ability_pickup)
	assert(await ability_pickup.collect())
	assert(Global.is_ability_unlocked("water_breath"))
	assert(Global.is_item_collected("odd_pearl"))
	var player: Node = main_game.get_node("Player")
	assert(bool(player.get("water_breathing")))
	assert(_acquired_sources.has("touch"))
	assert(_acquired_sources.has("interact"))
	assert(_acquired_sources.has("shop"))
	assert(_acquired_sources.has("dialogue"))
	print("VERIFY_ITEM_ACQUIRE_OK sources=", _acquired_sources)
	get_tree().quit(0)

func _on_item_acquired(item_id: String, amount: int, context: Dictionary) -> void:
	var source: String = str(context.get("source", ""))
	if source != "":
		_acquired_sources.append(source)
	print("[ITEM_ACQUIRED] id=", item_id, " amount=", amount, " context=", context)
