extends BaseNPC
class_name WindChild

## 风之子：接取寻回风之心的任务，交付后赠送神迹勋章。

func _ready() -> void:
	npc_id = "WindChild"
	super._ready()
	_play_default_idle()

func _start_interaction() -> void:
	default_dialogue_title = _resolve_dialogue_title()
	super._start_interaction()

func _resolve_dialogue_title() -> String:
	if TaskManager.is_quest_completed(&"wind_child_heart"):
		return "completed"
	elif TaskManager.is_quest_ready_to_turn_in(&"wind_child_heart"):
		return "turn_in"
	elif TaskManager.is_quest_active(&"wind_child_heart"):
		return "progress"
	return "offer"

## 接取任务并只发放一次钥匙。
func accept_quest() -> bool:
	if TaskManager.activate_quest(&"wind_child_heart") == TaskManager.QuestState.INACTIVE:
		return false
	if not TaskManager.has_special_dialogue_been_shown("wind_child_key_granted"):
		Global.grant_item("key_small", 1, "dialogue")
		TaskManager.mark_special_dialogue_shown("wind_child_key_granted")
	return true

## 交付风之心并赠送神迹勋章。
func turn_in_and_reward() -> bool:
	if not TaskManager.turn_in_quest(&"wind_child_heart"):
		return false
	Global.grant_item("relic_miracle_medal", 1, "quest")
	return true

func _on_dialogue_ended() -> void:
	if not owns_dialogue:
		return
	await get_tree().process_frame
	super._on_dialogue_ended()
	_play_default_idle()
