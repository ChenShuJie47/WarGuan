extends Node

## 用法：godot --headless --path . --scene res://tools/verify_merchant_items.tscn

func _ready() -> void:
	await get_tree().process_frame
	Global.initialize_new_game()

	var grass_merchant := (load(ScenePaths.NPC_GRASSLAND_MERCHANT) as PackedScene).instantiate() as GrassLandMerchant
	get_tree().root.add_child(grass_merchant)
	assert(grass_merchant.get_item_price("key_super") == 600)
	Global.player_coins = 2000
	assert(grass_merchant.purchase("key_super"))
	assert(grass_merchant.purchase("key_super"))
	assert(Global.key_count == 2)
	assert(not grass_merchant.is_item_available("key_super"))

	var salesclerk := (load(ScenePaths.NPC_MERCHANT) as PackedScene).instantiate() as Salesclerk
	get_tree().root.add_child(salesclerk)
	assert(salesclerk.get_item_price("odd_pearl") == 888)
	Global.player_coins = 1000
	assert(salesclerk.purchase("odd_pearl"))
	assert(Global.is_ability_unlocked("water_breath"))
	assert(Global.is_item_collected("odd_pearl"))

	var wind_merchant := (load(ScenePaths.NPC_WIND_VALLEY_MERCHANT) as PackedScene).instantiate() as WindValleyMerchant
	get_tree().root.add_child(wind_merchant)
	Global.player_coins = 3000
	assert(wind_merchant.get_item_price("key_super") == 900)
	assert(wind_merchant.purchase("key_super"))
	assert(wind_merchant.get_item_price("key_super") == 1600)
	assert(wind_merchant.purchase("key_super"))
	assert(Global.key_count == 4)
	assert(not wind_merchant.is_item_available("key_super"))
	assert(wind_merchant.get_item_price("cat_claw") == 200)
	assert(wind_merchant.purchase("cat_claw"))
	assert(Global.is_ability_unlocked("wall_grip"))

	var shop_snapshot: Dictionary = Global.get_save_data()
	Global.initialize_new_game()
	Global.load_save_data(shop_snapshot)
	var wind_reloaded := (load(ScenePaths.NPC_WIND_VALLEY_MERCHANT) as PackedScene).instantiate() as WindValleyMerchant
	get_tree().root.add_child(wind_reloaded)
	assert(not wind_reloaded.is_item_available("key_super"))
	assert(wind_reloaded.get_item_price("key_super") == 0)
	print("VERIFY_MERCHANT_ITEMS_OK key_prices=600/900/1600")
	get_tree().quit(0)
