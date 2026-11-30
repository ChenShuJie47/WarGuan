extends Area2D

## 钱币拾取物。面值只允许 5 / 20 / 50，纹理按面值分别配置。

enum CoinValue {
	VALUE_5 = 5,
	VALUE_20 = 20,
	VALUE_50 = 50,
}

@export_group("钱币")
## 固定面值。
@export var coin_value: CoinValue = CoinValue.VALUE_5
## 拾取音效。
@export var coin_collect_sfx: AudioStream
## 拾取动画时长（秒）。
@export_range(0.0, 1.0, 0.01) var collect_duration: float = 0.18

@export_group("纹理")
## 5 面值纹理。
@export var texture_5: Texture2D
## 20 面值纹理。
@export var texture_20: Texture2D
## 50 面值纹理。
@export var texture_50: Texture2D

@onready var visual: Sprite2D = $Visual
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var _collected: bool = false

func _ready() -> void:
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	_apply_value_texture()

## 按固定面值选择纹理。
func _apply_value_texture() -> void:
	match coin_value:
		CoinValue.VALUE_20:
			visual.texture = texture_20
		CoinValue.VALUE_50:
			visual.texture = texture_50
		_:
			visual.texture = texture_5

## 玩家碰触后入账一次。
func _on_body_entered(body: Node) -> void:
	if _collected or body == null or not body.is_in_group("player"):
		return
	_collected = true
	collision_shape.set_deferred("disabled", true)
	Global.add_coins(int(coin_value))
	if coin_collect_sfx != null:
		AudioManager.play_stream_sfx(coin_collect_sfx)
	if collect_duration > 0.0:
		var tween := create_tween().set_parallel(true)
		tween.tween_property(self, "scale", Vector2.ZERO, collect_duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tween.tween_property(self, "modulate:a", 0.0, collect_duration)
		await get_tree().create_timer(collect_duration).timeout
	queue_free()
