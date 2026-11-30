class_name HealthUpgradeItem
extends Area2D

## 一次性生命上限道具。收集状态与系统道具进度共用 ItemData/ItemGrantService。

@export_group("道具")
## 道具定义；为空时自动使用 Catalog 中的 health_upgrade。
@export var item_data: ItemData
## 每次增加的生命上限。
@export_range(1, 99, 1) var health_increase: int = 1
## 拾取音效。
@export var pickup_sfx: AudioStream

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var _collected: bool = false

func _ready() -> void:
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if item_data == null:
		item_data = CollectionRegistry.new().get_item("health_upgrade")
	if item_data == null:
		push_warning("HealthUpgradeItem: item_data 未配置")
		return
	if Global.is_item_collected(item_data.id):
		queue_free()
		return
	animated_sprite.play("IDLE")

## 玩家碰触后提升一次生命上限，再通过统一信号记录系统收集品。
func _on_body_entered(body: Node) -> void:
	if _collected or body == null or not body.is_in_group("player") or item_data == null:
		return
	_collected = true
	collision_shape.set_deferred("disabled", true)
	if pickup_sfx != null:
		AudioManager.play_stream_sfx(pickup_sfx)

	var player_ui: Node = get_tree().get_first_node_in_group("player_ui")
	if player_ui != null and player_ui.has_method("increase_max_health"):
		player_ui.call_deferred("increase_max_health", health_increase)
		await get_tree().process_frame

	# 上限更新后再记录收集品，避免延迟存档写入旧生命上限。
	ItemGrantService.grant_item(item_data, 1, {
		"source": "touch",
		"position": global_position,
		"scene": get_tree().current_scene.scene_file_path if get_tree().current_scene != null else "",
	})
	if animated_sprite.sprite_frames != null and animated_sprite.sprite_frames.has_animation("COLLECT"):
		animated_sprite.play("COLLECT")
		await animated_sprite.animation_finished
	queue_free()
