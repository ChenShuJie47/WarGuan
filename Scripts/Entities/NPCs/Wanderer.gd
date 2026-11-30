extends BaseNPC
class_name Wanderer

## 旅者：同一场景可在多个房间实例化，每个实例用 location_dialogue_title 选择本地点对话。

@export var npc_id_value: String = "Wanderer"
## 当前实例所在地点的对话标题，例如 grassland_2 / grassland_7。
@export var location_dialogue_title: String = "grassland_2"
@export var talk_animation: String = "TALK"

func _ready() -> void:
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
	return location_dialogue_title

func _on_dialogue_ended() -> void:
	if not owns_dialogue:
		return
	await get_tree().process_frame
	super._on_dialogue_ended()
	_play_default_idle()
