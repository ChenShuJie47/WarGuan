extends Node

## 用法：godot --headless --path . --scene res://tools/verify_note_panel.tscn

func _ready() -> void:
	await get_tree().process_frame
	Global.initialize_new_game()
	Global.grant_item("key_small", 2)
	Global.grant_item("relic_ancient", 1)
	var canvas_modulate := CanvasModulate.new()
	canvas_modulate.name = "VerifyCanvasModulate"
	get_tree().root.add_child(canvas_modulate)
	RoomManager.global_canvas_modulate = canvas_modulate
	var scene := load(ScenePaths.UI_GAME_SETTING) as PackedScene
	var page := scene.instantiate()
	assert(page.get_node_or_null("NotePageRoot") != null)
	assert(page.get_node_or_null("NotePageRoot/ProgressPage") != null)
	assert(page.get_node_or_null("NotePageRoot/CollectionPage") != null)
	assert(page.get_node_or_null("NotePageRoot/QuestPage") != null)
	assert(page.get_node_or_null("ContinueButton") != null)
	assert(page.get_node_or_null("SettingsButton") != null)
	assert(page.get_node_or_null("MainMenuButton") != null)
	var continue_button: TextureButton = page.get_node("ContinueButton")
	var settings_button: TextureButton = page.get_node("SettingsButton")
	var main_menu_button: TextureButton = page.get_node("MainMenuButton")
	assert(continue_button != null and settings_button != null and main_menu_button != null)
	get_tree().root.add_child(page)
	var progress_page: RichTextLabel = page.get_node("NotePageRoot/ProgressPage")
	var collection_page: RichTextLabel = page.get_node("NotePageRoot/CollectionPage")
	var quest_page: RichTextLabel = page.get_node("NotePageRoot/QuestPage")
	var previous_button: TextureButton = page.get_node("NotePageRoot/PreviousPageButton")
	var next_button: TextureButton = page.get_node("NotePageRoot/NextPageButton")
	assert(progress_page.text.contains("系统收集"))
	page.call("set_input_locked", false)
	page.call("_show_note_page", 1)
	assert(collection_page.visible and not progress_page.visible)
	assert(collection_page.text.contains("旧钥匙") or collection_page.text.contains("遗物"))
	page.call("_show_note_page", 2)
	assert(quest_page.visible)
	assert(not previous_button.disabled)
	assert(next_button.disabled)
	print("VERIFY_NOTE_PANEL_OK pages=3 original_buttons=preserved")
	get_tree().paused = false
	page.free()
	canvas_modulate.free()
	get_tree().quit(0)
