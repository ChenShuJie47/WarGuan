class_name CoinBurstEffect
extends Node2D

## 单枚钱币从宝箱飞向玩家：使用 Coin 场景对应的面值纹理，并绘制简单拖尾。

@export_group("动画")
## 飞行时长（秒）。
@export_range(0.1, 3.0, 0.01) var duration: float = 1.46
## 起始随机扩散半径（像素）。
@export_range(0.0, 128.0, 1.0) var burst_radius: float = 42.0
## 飞行抛物线高度（像素）。
@export_range(0.0, 180.0, 1.0) var arc_height: float = 64.0
## 钱币显示缩放。
@export_range(0.1, 4.0, 0.1) var coin_scale: float = 1.0
## 拖尾颜色。
@export var trail_color: Color = Color(1.0, 0.82, 0.2, 0.65)
## 拖尾宽度（像素）。
@export_range(0.5, 8.0, 0.5) var trail_width: float = 2.0

var _elapsed: float = 0.0
var _active: bool = false
var _target_global: Vector2 = Vector2.ZERO
var _start_local: Vector2 = Vector2.ZERO
var _coin_sprite: Sprite2D
var _trail: Line2D

## 配置单枚钱币纹理、面值与目标。
func setup(_value: int, texture: Texture2D, target: Node2D = null) -> void:
	if texture == null:
		queue_free()
		return
	_target_global = target.global_position if target != null else global_position + Vector2(0, -96)
	_create_visuals(texture)
	_active = true

func _create_visuals(texture: Texture2D) -> void:
	_trail = Line2D.new()
	_trail.width = trail_width
	_trail.default_color = trail_color
	_trail.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_trail.end_cap_mode = Line2D.LINE_CAP_ROUND
	add_child(_trail)

	_coin_sprite = Sprite2D.new()
	_coin_sprite.texture = texture
	_coin_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_coin_sprite.scale = Vector2.ONE * coin_scale
	add_child(_coin_sprite)

	var angle: float = randf_range(-PI, 0.0)
	_start_local = Vector2(cos(angle), sin(angle)) * randf_range(8.0, burst_radius)
	_coin_sprite.position = _start_local
	_trail.add_point(_start_local)

func _process(delta: float) -> void:
	if not _active:
		return
	_elapsed += delta
	var progress: float = clampf(_elapsed / maxf(duration, 0.01), 0.0, 1.0)
	var eased: float = 1.0 - pow(1.0 - progress, 3.0)
	var target_local: Vector2 = _target_global - global_position
	var current: Vector2 = _start_local.lerp(target_local, eased)
	current.y -= sin(progress * PI) * arc_height
	_coin_sprite.position = current
	_coin_sprite.rotation = progress * TAU
	_trail.add_point(current)
	if _trail.get_point_count() > 8:
		_trail.remove_point(0)
	if progress >= 1.0:
		_active = false
		queue_free()
