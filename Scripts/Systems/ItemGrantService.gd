class_name ItemGrantService
extends RefCounted

## 所有获取来源共用的信号入口。这里不发奖、不写全局，真正写入由 Global 统一订阅。

## 通过 ID 发放道具。成功发出 item_acquired，返回 ItemData。
static func grant_item_by_id(item_id: String, amount: int, context: Dictionary = {}) -> ItemData:
	var registry := CollectionRegistry.new()
	var item: ItemData = registry.get_item(item_id)
	if item == null:
		push_warning("ItemGrantService: 未知道具 ID %s" % item_id)
		return null
	grant_item(item, amount, context)
	return item

## 发放已知 ItemData。成功发出 item_acquired，返回是否发送。
static func grant_item(item: ItemData, amount: int, context: Dictionary = {}) -> bool:
	if item == null or item.id == "" or amount <= 0:
		return false
	if EventBus != null and EventBus.instance != null:
		EventBus.instance.item_acquired.emit(item.id, amount, context)
		# 能力型收集品沿用能力 ID；获得道具时同步解锁能力，宝箱可直接产出。
		var ability: AbilityData = CollectionRegistry.new().get_ability(item.id)
		if ability != null:
			EventBus.instance.ability_unlocked.emit(ability.ability_id, context)
	if item.achievement_id != &"" and AchievementManager != null:
		AchievementManager.unlock(item.achievement_id)
	return true

## 发放能力道具：发 ability_unlocked，并用同名系统道具记录收集进度。
static func grant_ability(ability: AbilityData, item: ItemData, context: Dictionary = {}) -> bool:
	if ability == null or ability.ability_id == "":
		return false
	var granted_item: bool = grant_item(item, 1, context) if item != null else false
	var item_already_emitted_ability: bool = item != null and item.id == ability.ability_id
	if not item_already_emitted_ability and EventBus != null and EventBus.instance != null:
		EventBus.instance.ability_unlocked.emit(ability.ability_id, context)
	return granted_item or ability.ability_id != ""
