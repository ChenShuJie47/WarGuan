class_name ChestAppearance
extends Resource

## 通用宝箱外观资源，等级差异只换此资源。

@export_group("纹理")
## 关闭状态纹理。
@export var closed_texture: Texture2D
## 开启状态纹理。
@export var opened_texture: Texture2D

@export_group("表现")
## 关闭状态持续粒子场景（可空）。
@export var ambient_particle_scene: PackedScene
## 开启瞬间粒子场景（可空）。
@export var open_particle_scene: PackedScene
## 开启音效。
@export var open_sfx: AudioStream
## 无钥匙 / 不可开启提示音。
@export var locked_sfx: AudioStream
## 开启动画持续时长（秒）。
@export_range(0.0, 2.0, 0.01) var open_animation_duration: float = 0.22
## 开启时缩放峰值。
@export_range(1.0, 2.0, 0.01) var open_scale_peak: float = 1.12
