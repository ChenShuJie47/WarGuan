class_name AbilityData
extends Resource

## 能力的展示与获取元数据。能力本体仍保存在 Global.unlocked_abilities。

@export_group("身份")
## 与 Global.unlocked_abilities 对应的能力 ID。
@export var ability_id: String = ""
## 笔记与提示中显示的名称。
@export var display_name: String = ""
## 图腾或图鉴图标。
@export var icon: Texture2D
## 能力说明。
@export_multiline var description: String = ""

@export_group("获取提示")
## 所属区域名称。
@export var region: String = ""
## 未获得时显示的获取提示。
@export_multiline var acquisition_hint: String = ""
