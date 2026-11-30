class_name QuestObjective
extends Resource

## 单个任务目标。支持道具定义集与世界事件定义集组合。

@export_group("身份")
## 目标唯一 ID，在同一任务内不可重复。
@export var objective_id: StringName = &""
## 笔记中展示的目标文本。
@export_multiline var description: String = ""

@export_group("道具目标")
## 需要收集的道具 ID。
@export var required_item_ids: Array[String] = []
## 与 required_item_ids 逐位对应的数量。
@export var required_counts: Array[int] = []
## true = 全部道具达标；false = 任意若干种道具达标。
@export var require_all: bool = true
## require_all=false 时需要的不同道具种类数。
@export_range(1, 128, 1) var required_count_any: int = 1

@export_group("世界事件目标")
## 需要激活的世界事件 ID。
@export var target_events: Array[StringName] = []

@export_group("地图目标")
## 任务目标在地图中的世界坐标；未配置时不显示地图标记。
@export var target_world_pos: Vector2 = Vector2.ZERO
## 是否允许地图显示该目标。
@export var show_on_map: bool = false
## 地图标记图标。为空时由 TaskManager 使用默认图标。
@export var map_icon: Texture2D
