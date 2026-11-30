class_name ChestLootTable
extends Resource

## 宝箱掉落表。宝箱只持有该资源，不在脚本中写死等级内容。

enum RollMode {
	ALL_GUARANTEED,
	RANDOM_N,
	WEIGHTED,
}

@export_group("身份")
## 掉落表 ID，用于宝箱开启记录和调试。
@export var id: StringName = &""

@export_group("抽取规则")
## 抽取模式。
@export var roll_mode: RollMode = RollMode.ALL_GUARANTEED
## RANDOM_N / WEIGHTED 额外抽取的条目数。
@export_range(0, 128, 1) var roll_count: int = 0
## 掉落条目。
@export var entries: Array[ChestLootEntry] = []
