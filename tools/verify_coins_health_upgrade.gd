extends Node

## 用法：godot --headless --path . --scene res://tools/verify_coins_health_upgrade.tscn

func _ready() -> void:
	await get_tree().process_frame
	Global.initialize_new_game()
	var player := Node2D.new()
	player.name = "VerifyPlayer"
	player.add_to_group("player")
	get_tree().root.add_child(player)

	var coins_before: int = Global.player_coins
	var coin_template := (load(ScenePaths.COIN) as PackedScene).instantiate()
	assert(coin_template.get("texture_5") != null)
	assert(coin_template.get("texture_20") != null)
	assert(coin_template.get("texture_50") != null)
	assert(coin_template.get("texture_5") != coin_template.get("texture_20"))
	assert(coin_template.get("texture_20") != coin_template.get("texture_50"))
	coin_template.free()
	for value in [5, 20, 50]:
		var coin := (load(ScenePaths.COIN) as PackedScene).instantiate()
		coin.set("coin_value", value)
		coin.set("collect_duration", 0.0)
		get_tree().root.add_child(coin)
		await coin.call("_on_body_entered", player)
	assert(Global.player_coins == coins_before + 75)

	var player_ui := (load(ScenePaths.PLAYER_UI) as PackedScene).instantiate() as PlayerUI
	get_tree().root.add_child(player_ui)
	await get_tree().process_frame
	var max_before: int = player_ui.max_health
	var health_item := (load(ScenePaths.HEALTH_UPGRADE_ITEM) as PackedScene).instantiate() as HealthUpgradeItem
	get_tree().root.add_child(health_item)
	await health_item.call("_on_body_entered", player)
	assert(player_ui.max_health == max_before + 1)
	assert(Global.is_item_collected("health_upgrade"))
	print("VERIFY_COINS_HEALTH_OK coins=75 health_max=", player_ui.max_health)
	get_tree().quit(0)
