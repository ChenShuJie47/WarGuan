extends BaseNPC
class_name NinjaMaster

## 忍者大师：通过付费对话教授后撤步。

@export_group("动画")
## 待机动画名。
@export var idle_animation: String = "IDLE"
## 对话动画名。
@export var talk_animation: String = "TALK"

@export_group("教学")
## 学习后撤步的价格。
@export_range(0, 99999, 1) var backstep_price: int = 2400

func _ready() -> void:
	npc_id = "NinjaMaster"
	super._ready()
	_play_default_idle()

func _start_interaction() -> void:
	owns_dialogue = true
	if animated_sprite and animated_sprite.sprite_frames and animated_sprite.sprite_frames.has_animation(talk_animation):
		play_animation(talk_animation)
	default_dialogue_title = "learned" if Global.is_ability_unlocked("backstep") else "offer"
	super._start_interaction()

## 支付并学习后撤步。失败时不扣钱。
func purchase_backstep() -> bool:
	if Global.is_ability_unlocked("backstep"):
		return true
	if not Global.spend_coins(backstep_price):
		return false
	var player: Node = get_tree().get_first_node_in_group("player")
	if player != null and player.has_method("unlock_ability"):
		player.unlock_ability("backstep")
	Global.unlock_ability("backstep")
	return true

func _on_dialogue_ended() -> void:
	if not owns_dialogue:
		return
	await get_tree().process_frame
	super._on_dialogue_ended()
	_play_default_idle()
