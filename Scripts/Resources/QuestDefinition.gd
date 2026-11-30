class_name QuestDefinition
extends Resource

## 任务定义。运行时进度保存在 TaskManager.quest_progress。

enum CompletionMode {
	AUTO_COMPLETE,
	TURN_IN_REQUIRED,
}

enum SpawnMode {
	PRE_EXISTING,
	SPAWN_ON_ACTIVATE,
}

@export_group("身份")
## 唯一任务 ID。不要使用 unlock_ 前缀，以避开旧能力任务隐式约定。
@export var quest_id: StringName = &""
## 笔记中显示的任务标题。
@export var title: String = ""
## 任务说明。
@export_multiline var description: String = ""

@export_group("目标")
## 任务目标列表。
@export var objectives: Array[QuestObjective] = []

@export_group("完成与出现")
## 自动完成，还是满足目标后等待交付。
@export var completion_mode: CompletionMode = CompletionMode.TURN_IN_REQUIRED
## PRE_EXISTING 会记录激活前获得进度；SPAWN_ON_ACTIVATE 只统计激活后进度。
@export var spawn_mode: SpawnMode = SpawnMode.PRE_EXISTING
## 激活时是否在地图上显示目标。
@export var show_targets_on_map_on_activate: bool = false
