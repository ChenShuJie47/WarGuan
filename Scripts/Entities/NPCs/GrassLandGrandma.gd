extends BaseNPC
class_name GrassLandGrandma

## 草原老奶奶：根据对话次数和是否见过雪山老者切换五段日常对话。

func _ready() -> void:
	npc_id = "GrassLandGrandma"
	super._ready()
	_play_default_idle()

func _start_interaction() -> void:
	default_dialogue_title = _resolve_dialogue_title()
	super._start_interaction()

func _resolve_dialogue_title() -> String:
	var count: int = TaskManager.get_npc_dialogue_count(npc_id)
	var met_snow_old_master: bool = TaskManager.get_npc_dialogue_count("SnowOldMaster") > 0
	if count == 0:
		return "first_meeting"
	elif not met_snow_old_master:
		return "waiting_for_master_first" if count == 1 else "waiting_for_master_repeat"
	return "met_master_first" if count == 1 else "met_master_repeat"

func _on_dialogue_ended() -> void:
	if not owns_dialogue:
		return
	await get_tree().process_frame
	super._on_dialogue_ended()
	_play_default_idle()
