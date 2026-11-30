extends Node

## 本轮笔记 / NPC / 任务 / 鸟巢 / 宝箱交互回归。

var _failures: Array[String] = []

func _ready() -> void:
	await get_tree().process_frame
	await _test_notes()
	await _test_balloon_options()
	await _test_ninja_master()
	await _test_npc_autowalk()
	await _test_wind_child_and_tycoon()
	await _test_grandma()
	await _test_little_red_and_crimson()
	await _test_new_simple_npcs()
	await _test_bird_nest()
	await _test_chest_prompt_and_coins()
	await _test_region_name_toast()

	if not _failures.is_empty():
		push_error("VERIFY_CURRENT_ROUND_FAILED: " + ", ".join(_failures))
		get_tree().quit(1)
		return
	print("VERIFY_CURRENT_ROUND_OK notes=20px npc_branches=ok chest_prompts=ok coin_textures=ok")
	get_tree().quit(0)

func _reset_progress() -> void:
	Global.initialize_new_game()
	TaskManager.reset_for_new_game()

func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failures.append(label)
		push_error("EXPECT_FAILED: " + label)

func _test_notes() -> void:
	_reset_progress()
	var canvas := CanvasModulate.new()
	canvas.name = "VerifyRoundCanvas"
	get_tree().root.add_child(canvas)
	RoomManager.global_canvas_modulate = canvas
	var page := (load(ScenePaths.UI_GAME_SETTING) as PackedScene).instantiate()
	get_tree().root.add_child(page)
	await get_tree().process_frame
	page.call("set_input_locked", false)

	var progress: RichTextLabel = page.get_node("NotePageRoot/ProgressPage")
	var collection: RichTextLabel = page.get_node("NotePageRoot/CollectionPage")
	var quests: RichTextLabel = page.get_node("NotePageRoot/QuestPage")
	_expect(progress.get_theme_font_size("normal_font_size") == 20, "progress normal font")
	_expect(progress.get_theme_font_size("bold_font_size") == 20, "progress bold font")
	_expect(collection.get_theme_font_size("normal_font_size") == 20, "collection normal font")
	_expect(collection.get_theme_font_size("bold_font_size") == 20, "collection bold font")
	_expect(quests.get_theme_font_size("normal_font_size") == 20, "quest normal font")
	_expect(quests.get_theme_font_size("bold_font_size") == 20, "quest bold font")

	_expect(TaskManager.activate_quest(&"dash_master_beads") == TaskManager.QuestState.ACTIVE, "activate bead quest")
	for _i in range(5):
		Global.grant_item("quest_glowing_bead", 1, "test")
	_expect(TaskManager.is_quest_ready_to_turn_in(&"dash_master_beads"), "beads ready")
	_expect(TaskManager.turn_in_quest(&"dash_master_beads"), "turn in beads")
	_expect(TaskManager.get_quest_item_count("quest_glowing_bead") == 0, "delivered quest items consumed")
	Global.grant_item("floral_red_scarf", 1, "test")
	Global.grant_item("divine_crimson_token", 1, "test")
	page.call("_refresh_note_pages")
	page.call("_show_note_page", 0)
	_expect(progress.text.contains("带有花香的红色围巾"), "scarf in journey log")
	_expect(progress.text.contains("神明会朱令"), "token in journey log")
	_expect(not progress.text.contains("能力图腾"), "ability totem removed")
	page.call("_show_note_page", 1)
	_expect(not collection.text.contains("发光的珠子"), "delivered task item removed from notes")

	get_tree().paused = false
	page.free()
	canvas.free()

func _test_balloon_options() -> void:
	var balloon := (load(ScenePaths.UI_MY_BALLOON) as PackedScene).instantiate()
	get_tree().root.add_child(balloon)
	await get_tree().process_frame
	var option: Button = balloon.get_node("Balloon/ResponsesMenu/ResponseExample")
	_expect(not option.clip_text, "response option does not clip")
	_expect(option.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING, "response option no ellipsis")
	_expect(option.autowrap_mode == TextServer.AUTOWRAP_OFF, "response option stays on one line")
	_expect(option.custom_minimum_size.x >= 180.0, "response option expands horizontally")
	option.text = "这是一段明显超过普通按钮宽度、需要自动换行并增加按钮高度的对话选项"
	await get_tree().process_frame
	_expect(option.get_combined_minimum_size().x > 180.0, "response option expands from text width")
	balloon.free()

func _test_ninja_master() -> void:
	_reset_progress()
	var ninja := (load(ScenePaths.NPC_NINJA_MASTER) as PackedScene).instantiate() as NinjaMaster
	add_child(ninja)
	await get_tree().process_frame
	Global.player_coins = 100
	_expect(not ninja.purchase_backstep(), "backstep rejects insufficient funds")
	_expect(Global.player_coins == 100, "insufficient purchase does not charge")
	_expect(not Global.is_ability_unlocked("backstep"), "insufficient purchase does not unlock")
	Global.player_coins = 3000
	_expect(ninja.purchase_backstep(), "backstep purchase succeeds")
	_expect(Global.player_coins == 600, "backstep price is 2400")
	_expect(Global.is_ability_unlocked("backstep"), "backstep persisted")
	_expect(ninja.purchase_backstep(), "already learned is idempotent")
	_expect(Global.player_coins == 600, "learned backstep does not charge again")
	ninja.free()

func _test_npc_autowalk() -> void:
	_reset_progress()
	var player_body := CharacterBody2D.new()
	player_body.set_script(load("res://tools/verify_npc_autowalk_player.gd"))
	add_child(player_body)
	await get_tree().process_frame
	var player: Node = player_body
	player.set("global_position", Vector2.ZERO)
	_expect(PlayerNPCAutowalkService.begin(player, 32.0, true, 0.4), "npc autowalk starts")
	_expect(bool(player.get("npc_autowalk_active")), "npc autowalk active")
	_expect(int(player.get("current_state")) == 1, "npc autowalk uses move state")
	_expect(bool(player.get("is_control_locked")) and not player.is_processing_input(), "npc autowalk locks input")
	PlayerNPCAutowalkService.finish(player)
	_expect(not bool(player.get("npc_autowalk_active")), "npc autowalk inactive after finish")
	_expect(not bool(player.get("is_control_locked")) and player.is_processing_input(), "npc autowalk restores input")
	_expect(bool(player.get("is_facing_right")), "npc autowalk applies facing")
	player_body.free()

func _test_wind_child_and_tycoon() -> void:
	_reset_progress()
	var heart := (load(ScenePaths.WIND_HEART_PICKUP) as PackedScene).instantiate() as InteractItemPickup
	add_child(heart)
	await get_tree().process_frame
	_expect(heart.visible, "wind heart exists before quest")
	_expect(not _has_map_marker("quest_wind_heart"), "wind heart has no map marker")
	heart.free()

	var wind_child := (load(ScenePaths.NPC_WIND_CHILD) as PackedScene).instantiate() as WindChild
	add_child(wind_child)
	await get_tree().process_frame
	_expect(wind_child.get("npc_id") == "WindChild", "wind child npc id")
	_expect(wind_child.call("_resolve_dialogue_title") == "offer", "wind child offer")
	_expect(wind_child.accept_quest(), "wind child accepts quest")
	_expect(Global.key_count == 1, "wind child grants one key")
	_expect(not wind_child.accept_quest() or Global.key_count == 1, "wind child key not duplicated")
	Global.grant_item("quest_wind_heart", 1, "test")
	_expect(wind_child.call("_resolve_dialogue_title") == "turn_in", "wind child turn in state")
	_expect(wind_child.turn_in_and_reward(), "wind child turn in")
	_expect(TaskManager.get_quest_item_count("quest_wind_heart") == 0, "wind heart consumed")
	_expect(int(Global.relic_counts.get("relic_miracle_medal", 0)) == 1, "wind child medal reward")
	_expect(wind_child.call("_resolve_dialogue_title") == "completed", "wind child completed")
	wind_child.free()

	_reset_progress()
	var egg := (load(ScenePaths.GIANT_BIRD_EGG_PICKUP) as PackedScene).instantiate() as InteractItemPickup
	add_child(egg)
	await get_tree().process_frame
	_expect(egg.visible, "giant egg exists before quest")
	_expect(not _has_map_marker("quest_giant_bird_egg"), "giant egg has no map marker")
	egg.free()
	Global.grant_item("quest_giant_bird_egg", 1, "test")
	var tycoon := (load(ScenePaths.NPC_GRASSLAND_TYCOON) as PackedScene).instantiate() as GrassLandTycoon
	add_child(tycoon)
	await get_tree().process_frame
	_expect(tycoon.call("_resolve_dialogue_title") == "offer", "tycoon egg offer")
	var coins_before: int = Global.player_coins
	_expect(tycoon.sell_giant_egg(), "tycoon sells egg")
	_expect(Global.player_coins == coins_before + 3000, "tycoon pays 3000")
	_expect(TaskManager.get_quest_item_count("quest_giant_bird_egg") == 0, "sold egg consumed")
	_expect(tycoon.call("_resolve_dialogue_title") == "after_sale", "tycoon after sale")
	tycoon.free()

func _test_grandma() -> void:
	_reset_progress()
	var grandma := (load(ScenePaths.NPC_GRASSLAND_GRANDMA) as PackedScene).instantiate() as GrassLandGrandma
	add_child(grandma)
	await get_tree().process_frame
	_expect(grandma.call("_resolve_dialogue_title") == "first_meeting", "grandma first meeting")
	TaskManager.record_npc_dialogue("GrassLandGrandma")
	_expect(grandma.call("_resolve_dialogue_title") == "waiting_for_master_first", "grandma waiting first")
	TaskManager.record_npc_dialogue("GrassLandGrandma")
	_expect(grandma.call("_resolve_dialogue_title") == "waiting_for_master_repeat", "grandma waiting repeat")
	grandma.free()

	_reset_progress()
	grandma = (load(ScenePaths.NPC_GRASSLAND_GRANDMA) as PackedScene).instantiate() as GrassLandGrandma
	add_child(grandma)
	await get_tree().process_frame
	TaskManager.record_npc_dialogue("GrassLandGrandma")
	TaskManager.record_npc_dialogue("SnowOldMaster")
	_expect(grandma.call("_resolve_dialogue_title") == "met_master_first", "grandma met first")
	TaskManager.record_npc_dialogue("GrassLandGrandma")
	_expect(grandma.call("_resolve_dialogue_title") == "met_master_repeat", "grandma met repeat")
	grandma.free()

func _test_little_red_and_crimson() -> void:
	_reset_progress()
	var red := (load(ScenePaths.NPC_LITTLE_RED) as PackedScene).instantiate() as LittleRed
	add_child(red)
	await get_tree().process_frame
	_expect(red.call("_resolve_dialogue_title") == "first_meeting", "little red first meeting")
	TaskManager.record_npc_dialogue("LittleRed")
	_expect(red.call("_resolve_dialogue_title") == "flower_smalltalk", "little red smalltalk")
	for _i in range(3):
		TaskManager.record_npc_dialogue("LittleRed")
		_expect(red.call("_resolve_dialogue_title") == "flower_story", "little red story")
	TaskManager.record_npc_dialogue("LittleRed")
	_expect(red.call("_resolve_dialogue_title") == "flower_request", "little red request")
	_expect(red.accept_flower_quest(), "flower quest accepted")
	_expect(red.call("_resolve_dialogue_title") == "flower_progress", "little red progress")
	Global.grant_item("quest_red_flower", 3, "test")
	_expect(red.call("_resolve_dialogue_title") == "flower_turn_in", "little red turn in")
	_expect(red.turn_in_flowers(), "flower quest turned in")
	_expect(red.call("_resolve_dialogue_title") == "flowers_planted", "little red planted")
	red.queue_free()
	await get_tree().process_frame

	red = (load(ScenePaths.NPC_LITTLE_RED) as PackedScene).instantiate() as LittleRed
	add_child(red)
	await get_tree().process_frame
	_expect(red.call("_resolve_dialogue_title") == "gift_offer", "little red gift offer after room exit")
	_expect(red.accept_gift_quest(), "gift quest accepted")
	_expect(red.call("_resolve_dialogue_title") == "gift_progress", "little red gift progress")
	_expect(Global.is_item_collected("floral_red_scarf"), "red scarf granted")
	_expect(TaskManager.has_quest_item("quest_red_gift_box"), "gift box granted")

	var crimson := (load(ScenePaths.NPC_CRIMSON_SISTER) as PackedScene).instantiate() as CrimsonSister
	add_child(crimson)
	await get_tree().process_frame
	_expect(crimson.call("_resolve_dialogue_title") == "first_meeting", "crimson first meeting")
	crimson.mark_met()
	_expect(crimson.call("_resolve_dialogue_title") == "gift_delivery", "crimson gift delivery")
	_expect(crimson.accept_gift(), "crimson accepts gift")
	_expect(Global.is_item_collected("divine_crimson_token"), "crimson token granted")
	_expect(not TaskManager.has_quest_item("quest_red_gift_box"), "gift box consumed")
	_expect(crimson.call("_resolve_dialogue_title") == "gift_after", "crimson gift after")
	_expect(red.call("_resolve_dialogue_title") == "gift_complete", "little red gift complete")
	_expect(red.claim_gift_reward(), "little red reward claimed")
	_expect(int(Global.relic_counts.get("relic_believers_rune", 0)) == 2, "little red grants two runes")
	_expect(red.call("_resolve_dialogue_title") == "gift_after", "little red gift after")
	crimson.free()
	red.free()

func _test_new_simple_npcs() -> void:
	_reset_progress()
	var independent_scenes: Array[String] = [
		ScenePaths.NPC_WIND_CHILD,
		ScenePaths.NPC_GRASSLAND_TYCOON,
		ScenePaths.NPC_GRASSLAND_GRANDMA,
		ScenePaths.NPC_LITTLE_RED,
		ScenePaths.NPC_CRIMSON_SISTER,
		ScenePaths.NPC_WOOD,
		ScenePaths.NPC_WANDERER,
		ScenePaths.NPC_FIRST_LOVE,
		ScenePaths.NPC_SUPREME_WISDOM,
		ScenePaths.NPC_DIVINE_POWER,
	]
	for scene_path in independent_scenes:
		var source: String = FileAccess.get_file_as_string(scene_path)
		_expect(not source.contains("instance=ExtResource"), scene_path.get_file() + " is standalone")

	var wood := (load(ScenePaths.NPC_WOOD) as PackedScene).instantiate() as SimpleDialogueNPC
	add_child(wood)
	await get_tree().process_frame
	_expect(wood.get_node("AnimatedSprite2D").sprite_frames != null, "wood has editable sprite frames")
	_expect(wood.call("_resolve_dialogue_title") == "first_meeting", "wood first dialogue")
	TaskManager.record_npc_dialogue("Wood")
	_expect(wood.call("_resolve_dialogue_title") == "repeat_meeting", "wood repeat dialogue")
	wood.free()

	for scene_path in [ScenePaths.NPC_FIRST_LOVE, ScenePaths.NPC_SUPREME_WISDOM, ScenePaths.NPC_DIVINE_POWER]:
		var important := (load(scene_path) as PackedScene).instantiate() as SimpleDialogueNPC
		add_child(important)
		await get_tree().process_frame
		_expect(not String(important.get("npc_id")).is_empty(), scene_path.get_file() + " has npc id")
		_expect(important.get_node("AnimatedSprite2D").sprite_frames != null, scene_path.get_file() + " has sprite frames")
		important.free()

	var wanderer := (load(ScenePaths.NPC_WANDERER) as PackedScene).instantiate() as Wanderer
	wanderer.location_dialogue_title = "grassland_7"
	add_child(wanderer)
	await get_tree().process_frame
	_expect(wanderer.call("_resolve_dialogue_title") == "grassland_7", "wanderer uses instance location")
	wanderer.free()

	var room2 := (load(ScenePaths.get_room_path("GrassLand2")) as PackedScene).instantiate()
	var room7 := (load(ScenePaths.get_room_path("GrassLand7")) as PackedScene).instantiate()
	var wanderer2 := room2.get_node_or_null("NPCs/WandererGrassLand2")
	var wanderer7 := room7.get_node_or_null("NPCs/WandererGrassLand7")
	_expect(wanderer2 != null and String(wanderer2.get("location_dialogue_title")) == "grassland_2", "wanderer placed in GrassLand2")
	_expect(wanderer7 != null and String(wanderer7.get("location_dialogue_title")) == "grassland_7", "wanderer placed in GrassLand7")
	room2.free()
	room7.free()

func _test_bird_nest() -> void:
	_reset_progress()
	Global.grant_item("quest_giant_bird_egg", 1, "test")
	var hostile := Node2D.new()
	hostile.name = "HostileSacredBird"
	hostile.add_to_group("sacred_bird")
	add_child(hostile)
	var nest := (load("res://Scenes/Instances/House/BirdNest.tscn") as PackedScene).instantiate() as BirdNest
	nest.bird_land_duration = 0.02
	add_child(nest)
	await get_tree().process_frame
	_expect(TaskManager.has_quest_item("quest_giant_bird_egg"), "nest requires existing egg")
	_expect(await nest.place_egg(), "nest accepts egg")
	await get_tree().process_frame
	_expect(bool(Global.world_events.get("grassland_nest_egg_placed", false)), "nest event persisted")
	_expect(TaskManager.get_quest_item_count("quest_giant_bird_egg") == 0, "nest egg consumed")
	_expect(not is_instance_valid(hostile), "hostile sacred birds removed")
	_expect(nest.get_parent().get_node_or_null("NestSacredBird") != null, "safe sacred bird landed")
	var safe_bird := nest.get_parent().get_node_or_null("NestSacredBird") as CharacterBody2D
	_expect(safe_bird != null and safe_bird.collision_layer == 0 and safe_bird.collision_mask == 0, "safe bird has no combat body")
	_expect(int(Global.relic_counts.get("relic_believer_note", 0)) >= 1, "nest grants believer note")
	nest.free()

func _test_chest_prompt_and_coins() -> void:
	_reset_progress()
	var player := CharacterBody2D.new()
	player.name = "VerifyPlayer"
	player.collision_layer = 1
	player.collision_mask = 0
	player.add_to_group("player")
	var player_shape := CollisionShape2D.new()
	var player_rect := RectangleShape2D.new()
	player_rect.size = Vector2(24, 32)
	player_shape.shape = player_rect
	player.add_child(player_shape)
	add_child(player)

	var chest := (load(ScenePaths.CHEST) as PackedScene).instantiate() as Chest
	chest.chest_id = "verify_round_chest"
	chest.room_id = "verify"
	chest.loot_table = load(ScenePaths.DEFAULT_CHEST_LOOT_TABLE)
	chest.appearance = load(ScenePaths.DEFAULT_CHEST_APPEARANCE)
	add_child(chest)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var prompt := chest.get_node("InteractionPrompt") as Sprite2D
	_expect(prompt.visible, "chest prompt visible in range")
	_expect(prompt.texture != null and prompt.texture == load(ScenePaths.UI_INTERACTION_PROMPT), "chest prompt uses shared texture")
	_expect(prompt.has_meta("prompt_float_started") and not prompt.region_enabled, "chest prompt styled")

	_expect(chest.try_open(), "chest opens")
	_expect(not prompt.visible, "chest prompt hides immediately")
	await chest.open_finished
	_expect(is_instance_valid(chest), "opened chest remains visible in current room")
	var effects := get_tree().root.find_children("*", "CoinBurstEffect", true, false)
	_expect(not effects.is_empty(), "chest spawned coin effects")
	if not effects.is_empty():
		var effect := effects[0]
		var sprite: Sprite2D = effect.get("_coin_sprite")
		var trail: Line2D = effect.get("_trail")
		_expect(sprite != null and sprite.texture != null, "coin effect uses coin texture")
		_expect(trail != null and trail.get_point_count() >= 1, "coin effect has trail")
	await get_tree().process_frame
	chest.free()
	await get_tree().process_frame
	_expect(not is_instance_valid(chest), "old opened chest test instance released")

	var reopened_this_session := (load(ScenePaths.CHEST) as PackedScene).instantiate() as Chest
	reopened_this_session.chest_id = "verify_round_chest"
	reopened_this_session.room_id = "verify"
	reopened_this_session.loot_table = load(ScenePaths.DEFAULT_CHEST_LOOT_TABLE)
	reopened_this_session.appearance = load(ScenePaths.DEFAULT_CHEST_APPEARANCE)
	add_child(reopened_this_session)
	await get_tree().process_frame
	_expect(bool(reopened_this_session.get("_opened")), "opened chest remains open across room reload")
	_expect(reopened_this_session.get_node("VisualRoot/OpenedSprite").visible, "room reload keeps opened texture")
	reopened_this_session.free()

	var save_snapshot: Dictionary = Global.get_save_data()
	Global.load_save_data(save_snapshot)
	var cleaned_after_restart := (load(ScenePaths.CHEST) as PackedScene).instantiate() as Chest
	cleaned_after_restart.chest_id = "verify_round_chest"
	cleaned_after_restart.room_id = "verify"
	cleaned_after_restart.loot_table = load(ScenePaths.DEFAULT_CHEST_LOOT_TABLE)
	cleaned_after_restart.appearance = load(ScenePaths.DEFAULT_CHEST_APPEARANCE)
	add_child(cleaned_after_restart)
	await get_tree().process_frame
	_expect(not is_instance_valid(cleaned_after_restart), "opened chest removed after entering game again")

	var pickup := (load(ScenePaths.INTERACT_ITEM_PICKUP) as PackedScene).instantiate() as InteractItemPickup
	var item := Global.get_collection_registry().get_item("relic_ancient")
	pickup.setup_item(item, 1)
	add_child(pickup)
	await get_tree().process_frame
	pickup.call("_on_body_entered", player)
	var pickup_prompt := pickup.get_node("InteractionPrompt") as Sprite2D
	_expect(pickup_prompt.visible, "interact pickup prompt visible in range")
	_expect(pickup_prompt.has_meta("prompt_float_started"), "interact pickup prompt styled")
	pickup.free()
	player.free()

func _test_region_name_toast() -> void:
	var player_ui := Node.new()
	player_ui.add_to_group("player_ui")
	add_child(player_ui)
	AchievementToast.set("_current_region_key", "GrassLand")
	AchievementToast.call("_on_player_room_entered", "SnowMountain1", "GrassLand7")
	await get_tree().process_frame
	var region_label: Label = AchievementToast.get_node("RegionToast")
	_expect(region_label.visible, "region toast visible")
	_expect(region_label.text == "雪山区域（待命名）", "region toast uses configured text")
	AchievementToast.show_save_hint()
	await get_tree().process_frame
	_expect(region_label.visible and AchievementToast.get_node("SaveHint").visible, "region and save hints coexist")
	player_ui.free()

func _has_map_marker(item_id: String) -> bool:
	for marker_id in MapManager.get_markers().keys():
		if String(marker_id).contains("item:" + item_id):
			return true
	return false
