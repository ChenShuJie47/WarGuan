extends BaseNPC
class_name GrassLandTycoon

## 草原富豪：购买巨型鸟蛋，或者见证玩家把鸟蛋送回鸟巢。

func _ready() -> void:
	npc_id = "GrassLandTycoon"
	super._ready()
	_play_default_idle()

func _start_interaction() -> void:
	default_dialogue_title = _resolve_dialogue_title()
	super._start_interaction()

func _resolve_dialogue_title() -> String:
	if TaskManager.has_special_dialogue_been_shown("grassland_tycoon_sold_egg"):
		return "after_sale"
	elif TaskManager.has_quest_item("quest_giant_bird_egg"):
		return "offer"
	return "no_egg"

## 出售一个巨型鸟蛋，获得 3000 钱币。
func sell_giant_egg() -> bool:
	if not TaskManager.consume_quest_item("quest_giant_bird_egg", 1):
		return false
	Global.add_coins(3000)
	TaskManager.mark_special_dialogue_shown("grassland_tycoon_sold_egg")
	return true

func _on_dialogue_ended() -> void:
	if not owns_dialogue:
		return
	await get_tree().process_frame
	super._on_dialogue_ended()
	_play_default_idle()
