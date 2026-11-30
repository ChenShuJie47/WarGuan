extends BaseNPC
class_name SimpleDialogueNPC

## 可复用的简单对话 NPC。场景负责纹理与对话资源，本脚本只处理首次/后续标题。

@export var npc_id_value: String = ""
@export var first_dialogue_title: String = "first_meeting"
@export var repeat_dialogue_title: String = "repeat_meeting"
@export var talk_animation: String = "TALK"

func _ready() -> void:
	if not npc_id_value.is_empty():
		npc_id = npc_id_value
	super._ready()
	_play_default_idle()

func _start_interaction() -> void:
	default_dialogue_title = _resolve_dialogue_title()
	owns_dialogue = true
	if animated_sprite != null and animated_sprite.sprite_frames != null and animated_sprite.sprite_frames.has_animation(talk_animation):
		animated_sprite.play(talk_animation)
	super._start_interaction()

func _resolve_dialogue_title() -> String:
	return first_dialogue_title if TaskManager.get_npc_dialogue_count(npc_id) == 0 else repeat_dialogue_title

func _on_dialogue_ended() -> void:
	if not owns_dialogue:
		return
	await get_tree().process_frame
	super._on_dialogue_ended()
	_play_default_idle()
