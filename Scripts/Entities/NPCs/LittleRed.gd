extends BaseNPC
class_name LittleRed

## 小红帽：前言、朱红花任务、离屋后的礼物任务与最终纪念奖励。

const FLOWER_QUEST: StringName = &"little_red_flowers"
const GIFT_QUEST: StringName = &"little_red_gift"
const FLAG_FLOWERS_READY: String = "little_red_ready_for_gift"
const FLAG_LEFT_ROOM: String = "little_red_left_after_flowers"
const FLAG_GIFT_ACCEPTED: String = "little_red_gift_accepted"
const FLAG_GIFT_REWARDED: String = "little_red_gift_rewarded"

func _ready() -> void:
	npc_id = "LittleRed"
	super._ready()
	_play_default_idle()

func _start_interaction() -> void:
	default_dialogue_title = _resolve_dialogue_title()
	super._start_interaction()

func _resolve_dialogue_title() -> String:
	if TaskManager.is_quest_completed(GIFT_QUEST):
		return "gift_complete" if not TaskManager.has_special_dialogue_been_shown(FLAG_GIFT_REWARDED) else "gift_after"
	if TaskManager.is_quest_active(GIFT_QUEST) or TaskManager.is_quest_ready_to_turn_in(GIFT_QUEST):
		return "gift_progress"
	if TaskManager.has_special_dialogue_been_shown(FLAG_LEFT_ROOM):
		return "gift_offer"
	if TaskManager.is_quest_ready_to_turn_in(FLOWER_QUEST):
		return "flower_turn_in"
	if TaskManager.is_quest_completed(FLOWER_QUEST):
		return "flowers_planted"
	if TaskManager.is_quest_active(FLOWER_QUEST):
		return "flower_progress"
	var count: int = TaskManager.get_npc_dialogue_count(npc_id)
	if count == 0:
		return "first_meeting"
	if count == 1:
		return "flower_smalltalk"
	if count < 5:
		return "flower_story"
	return "flower_request"

## 朱红花请求分支接取任务。
func accept_flower_quest() -> bool:
	return TaskManager.activate_quest(FLOWER_QUEST) != TaskManager.QuestState.INACTIVE

## 朱红花交付分支，同时记录“离屋后进入礼物分支”的前置状态。
func turn_in_flowers() -> bool:
	if not TaskManager.turn_in_quest(FLOWER_QUEST):
		return false
	TaskManager.mark_special_dialogue_shown(FLAG_FLOWERS_READY)
	return true

## 礼物请求分支接取任务，并发放围巾与礼物盒。
func accept_gift_quest() -> bool:
	if TaskManager.activate_quest(GIFT_QUEST) == TaskManager.QuestState.INACTIVE:
		return false
	if not TaskManager.has_special_dialogue_been_shown(FLAG_GIFT_ACCEPTED):
		Global.grant_item("floral_red_scarf", 1, "quest")
		Global.grant_item("quest_red_gift_box", 1, "quest")
		TaskManager.mark_special_dialogue_shown(FLAG_GIFT_ACCEPTED)
	return true

## 礼物完成分支领取两个信徒符石。
func claim_gift_reward() -> bool:
	if not TaskManager.is_quest_completed(GIFT_QUEST):
		return false
	if TaskManager.has_special_dialogue_been_shown(FLAG_GIFT_REWARDED):
		return true
	Global.grant_item("relic_believers_rune", 2, "quest")
	TaskManager.mark_special_dialogue_shown(FLAG_GIFT_REWARDED)
	return true

## 首次离开房间时记录“已离开”，下次交互进入礼物请求。
func _exit_tree() -> void:
	if TaskManager != null and TaskManager.has_special_dialogue_been_shown(FLAG_FLOWERS_READY) \
		and not TaskManager.has_special_dialogue_been_shown(FLAG_GIFT_ACCEPTED):
		TaskManager.mark_special_dialogue_shown(FLAG_LEFT_ROOM)

func _on_dialogue_ended() -> void:
	if not owns_dialogue:
		return
	await get_tree().process_frame
	super._on_dialogue_ended()
	_play_default_idle()
