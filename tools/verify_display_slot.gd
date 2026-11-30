extends Node

## 用法：godot --headless --path . --scene res://tools/verify_display_slot.tscn

func _ready() -> void:
	await get_tree().process_frame
	Global.initialize_new_game()

	var slot := (load(ScenePaths.DISPLAY_SLOT) as PackedScene).instantiate() as DisplaySlot
	slot.binding_type = DisplaySlot.BindingType.ITEM
	slot.binding_id = &"relic_ancient"
	get_tree().root.add_child(slot)
	assert(not slot.visible)
	Global.grant_item("relic_ancient", 1)
	assert(slot.visible)

	var key_gate := (load(ScenePaths.ROOM_ACCESS_GATE) as PackedScene).instantiate() as RoomAccessGate
	key_gate.access_mode = RoomAccessGate.AccessMode.KEY
	key_gate.key_cost = 1
	get_tree().root.add_child(key_gate)
	assert(not key_gate.check_access())
	Global.add_keys(1)
	assert(key_gate.check_access())
	assert(key_gate.try_grant_access())
	assert(Global.key_count == 0)

	var token_gate := (load(ScenePaths.ROOM_ACCESS_GATE) as PackedScene).instantiate() as RoomAccessGate
	token_gate.access_mode = RoomAccessGate.AccessMode.TOKEN
	token_gate.token_id = &"verify_token"
	get_tree().root.add_child(token_gate)
	assert(not token_gate.check_access())
	Global.unlock_token(&"verify_token")
	assert(token_gate.check_access())
	print("VERIFY_DISPLAY_SLOT_OK")
	get_tree().quit(0)
