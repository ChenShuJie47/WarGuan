class_name ItemData
extends Resource

## 道具定义。只描述“它是什么”，不保存任何运行时获取状态。

enum Category {
	SYSTEM,
	QUEST,
	RELIC,
	KEY,
}

@export_group("身份")
## 唯一 ID。发布后不要修改，否则旧存档无法对应。
@export var id: String = ""
## 玩家可读名称。
@export var display_name: String = ""
## 用于笔记、地图与拾取物展示的图标。
@export var icon: Texture2D
## 笔记中展示的描述文本。
@export_multiline var description: String = ""
## 按用途决定存储位置；获取来源 context 不参与分类。
@export var category: Category = Category.SYSTEM

@export_group("堆叠与经济")
## 同类最大数量；1 表示唯一道具。
@export_range(1, 9999, 1) var max_stack: int = 1
## 唯一道具获得后不再生成。
@export var is_unique: bool = true
## 商店售价；0 表示不可出售。# TODO(user): 具体售价待定
@export_range(0, 999999, 1) var sell_price: int = 0

@export_group("展示与联动")
## 获得后是否允许显示在地图上。
@export var show_on_map: bool = false
## 是否作为纪念道具显示在笔记“旅途记录”页。
@export var show_in_journey_log: bool = false
## 可选区域标签，用于 CollectionRegistry 按区域筛选。
@export var region: String = ""
## 获得时额外解锁的成就 ID；留空表示不联动。# TODO(user): 具体成就待定
@export var achievement_id: StringName = &""
