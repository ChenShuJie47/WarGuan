extends BaseNPC
class_name CrimsonSister

## 深红：接收小红帽的礼物并赠送神明会朱令。

const GIFT_QUEST: StringName = &"little_red_gift"
const FLAG_MET: String = "crimson_sister_met"
const FLAG_GIFT_DONE: String = "crimson_sister_gift_done"

func _ready() -> void:
	npc_id = "CrimsonSister"
	super._ready()
	_play_default_idle()

func _start_interaction() -> void:
	default_dialogue_title = _resolve_dialogue_title()
	super._start_interaction()

func _resolve_dialogue_title() -> String:
	var has_met: bool = TaskManager.has_special_dialogue_been_shown(FLAG_MET) \
		or TaskManager.get_npc_dialogue_count(npc_id) > 0
	if TaskManager.has_special_dialogue_been_shown(FLAG_GIFT_DONE):
		return "gift_after"
	elif has_met \
		and TaskManager.is_quest_ready_to_turn_in(GIFT_QUEST) \
		and TaskManager.has_quest_item("quest_red_gift_box"):
		return "gift_delivery"
	elif TaskManager.get_npc_dialogue_count(npc_id) == 0:
		return "first_meeting"
	return "repeat_meeting"

func mark_met() -> void:
	TaskManager.mark_special_dialogue_shown(FLAG_MET)

## 礼物交付分支发放神明会朱令。
func accept_gift() -> bool:
	if not TaskManager.has_quest_item("quest_red_gift_box") or not TaskManager.turn_in_quest(GIFT_QUEST):
		return false
	Global.grant_item("divine_crimson_token", 1, "quest")
	TaskManager.mark_special_dialogue_shown(FLAG_GIFT_DONE)
	return true

func _on_dialogue_ended() -> void:
	if not owns_dialogue:
		return
	await get_tree().process_frame
	super._on_dialogue_ended()
	_play_default_idle()
