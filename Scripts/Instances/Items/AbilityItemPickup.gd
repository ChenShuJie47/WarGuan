class_name AbilityItemPickup
extends WorldItemPickup

## 能力道具包装：同时发 item_acquired 与 ability_unlocked。

## 能力元数据；ability_id 必须已在 Global.unlocked_abilities 中注册。
@export var ability_data: AbilityData

## 由生成器配置能力与对应系统收集品。
func setup_ability(data: AbilityData, collection_item: ItemData) -> void:
	ability_data = data
	setup_world_item(collection_item, 1)

## 发能力与收集品两个信号；能力实际解锁由 Global 统一处理。
func _grant_pickup() -> bool:
	if ability_data == null:
		return false
	return ItemGrantService.grant_ability(ability_data, item_data, _build_context())
