class_name InteractionPromptSprite
extends Sprite2D

## 可交互物统一的提示表现。纹理在场景/Inspector 中指定，本脚本只负责裁切状态与悬浮。

@export_category("悬浮")
## 相对初始位置的上下浮动幅度（像素）。
@export_range(0.0, 16.0, 0.5) var float_height: float = 3.0
## 单程浮动时长（秒）。
@export_range(0.1, 3.0, 0.05) var float_duration: float = 0.8

var _base_y: float = 0.0
var _phase: float = 0.0

func _ready() -> void:
	# 统一提示是整图纹理，禁止沿用旧图集的 region 裁切。
	region_enabled = false
	_base_y = position.y
	# 标记后，Room 的延迟统一扫描不会再次换纹理或叠加缩放。
	set_meta("keep_prompt_texture", true)
	set_meta("prompt_float_started", true)
	if not visibility_changed.is_connected(_on_visibility_changed):
		visibility_changed.connect(_on_visibility_changed)
	_sync_processing()

func _process(delta: float) -> void:
	_phase += delta * PI / maxf(float_duration, 0.1)
	position.y = _base_y - absf(sin(_phase)) * float_height

func _on_visibility_changed() -> void:
	_sync_processing()

func _sync_processing() -> void:
	set_process(is_visible_in_tree())
	if not is_visible_in_tree():
		_phase = 0.0
		position.y = _base_y
