extends Node

## 用法：godot --headless --path . --scene res://tools/verify_collection_registry.tscn

func _ready() -> void:
	await get_tree().process_frame
	Global.initialize_new_game()
	var registry := CollectionRegistry.new()
	assert(registry.get_total_count(ItemData.Category.SYSTEM) >= 2)
	assert(registry.get_item("odd_pearl") != null)
	assert(registry.get_ability("water_breath") != null)
	assert(registry.get_ids_by_category(ItemData.Category.RELIC).has("relic_ancient"))
	assert(registry.get_item("relic_believers_rune").sell_price == 300)
	assert(registry.get_item("relic_believer_note").sell_price == 800)
	assert(registry.get_item("relic_miracle_medal").sell_price == 2000)
	for item in registry.get_items():
		assert(item.icon != null)
	for ability in registry.get_abilities():
		assert(ability.icon != null)
	registry.get_item("odd_pearl").icon = GradientTexture2D.new()

	var marker_pickup := (load(ScenePaths.WORLD_ITEM_PICKUP) as PackedScene).instantiate() as WorldItemPickup
	marker_pickup.item_data = registry.get_item("quest_glowing_bead")
	marker_pickup.collect_duration = 0.0
	marker_pickup.global_position = Vector2(120, 80)
	get_tree().root.add_child(marker_pickup)
	var marker_count_before: int = MapManager.get_markers().size()
	assert(marker_count_before >= 1)
	assert(await marker_pickup.collect())
	assert(MapManager.get_markers().size() < marker_count_before)

	var pickup := (load(ScenePaths.ABILITY_ITEM_PICKUP) as PackedScene).instantiate() as AbilityItemPickup
	pickup.setup_ability(registry.get_ability("water_breath"), registry.get_item("odd_pearl"))
	pickup.collect_duration = 0.0
	get_tree().root.add_child(pickup)
	assert(await pickup.collect())
	assert(registry.has("odd_pearl"))
	assert(registry.get_obtained_count(ItemData.Category.SYSTEM) >= 1)

	var map_scene := load(ScenePaths.UI_MAP) as PackedScene
	var map_ui := map_scene.instantiate()
	assert(not bool(map_ui.get("show_pending_item_marks")))
	print("VERIFY_COLLECTION_REGISTRY_OK")
	map_ui.free()
	get_tree().quit(0)
