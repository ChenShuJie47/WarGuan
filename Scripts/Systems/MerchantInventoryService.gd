class_name MerchantInventoryService
extends RefCounted

## 商人商品表查询与购买结算。商品内容由场景 Inspector 中的 Dictionary 数组驱动。
##
## 每条商品字段：
##   item_id: 道具/能力商品 ID
##   item_name: 显示名称
##   price: 本条目单价
##   stock: 本条目库存，默认 1
##   ability_id: 可选；购买后解锁的能力 ID

## 返回当前这次购买应使用的商品条目；售罄返回空字典。
static func get_next_entry(shop_items: Array[Dictionary], merchant_id: String, item_id: String) -> Dictionary:
	var sold_count: int = Global.get_shop_purchase_count(merchant_id, item_id)
	var cumulative_stock: int = 0
	for entry in shop_items:
		if entry == null or str(entry.get("item_id", "")) != item_id:
			continue
		cumulative_stock += maxi(int(entry.get("stock", 1)), 1)
		if sold_count < cumulative_stock:
			return entry
	return {}

## 当前下一次购买价格；售罄返回 0。
static func get_item_price(shop_items: Array[Dictionary], merchant_id: String, item_id: String) -> int:
	var entry: Dictionary = get_next_entry(shop_items, merchant_id, item_id)
	return int(entry.get("price", 0)) if not entry.is_empty() else 0

## 当前商品显示名；优先使用商品表条目。
static func get_item_name(shop_items: Array[Dictionary], item_id: String) -> String:
	for entry in shop_items:
		if entry != null and str(entry.get("item_id", "")) == item_id:
			return str(entry.get("item_name", item_id))
	var item: ItemData = CollectionRegistry.new().get_item(item_id)
	return item.display_name if item != null else item_id

## 商品是否还能购买：有库存、金钱条件另查、唯一奖励未重复获得。
static func is_item_available(shop_items: Array[Dictionary], merchant_id: String, item_id: String) -> bool:
	var entry: Dictionary = get_next_entry(shop_items, merchant_id, item_id)
	if entry.is_empty():
		return false
	var registry := CollectionRegistry.new()
	var ability_id: String = str(entry.get("ability_id", ""))
	var ability: AbilityData = registry.get_ability(ability_id) if ability_id != "" else registry.get_ability(item_id)
	if ability != null and Global.is_ability_unlocked(ability.ability_id):
		return false
	var item: ItemData = registry.get_item(item_id)
	if item == null and ability == null:
		return false
	if item != null and item.is_unique and registry.has(item.id):
		return false
	return true

## 执行一次购买并写入限量次数。
## 返回 { "ok": bool, "price": int, "entry": Dictionary }，不处理音效/动画。
static func purchase(shop_items: Array[Dictionary], merchant_id: String, item_id: String) -> Dictionary:
	var entry: Dictionary = get_next_entry(shop_items, merchant_id, item_id)
	if entry.is_empty() or not is_item_available(shop_items, merchant_id, item_id):
		return {"ok": false, "price": 0, "entry": entry}
	var price: int = int(entry.get("price", 0))
	if price < 0 or Global.player_coins < price:
		return {"ok": false, "price": price, "entry": entry}
	if price > 0:
		Global.spend_coins(price)

	var registry := CollectionRegistry.new()
	var item: ItemData = registry.get_item(item_id)
	var ability_id: String = str(entry.get("ability_id", ""))
	var ability: AbilityData = registry.get_ability(ability_id) if ability_id != "" else registry.get_ability(item_id)
	var context: Dictionary = {
		"source": "shop",
		"position": null,
		"npc_id": merchant_id,
	}
	var granted: bool = false
	if ability != null:
		granted = ItemGrantService.grant_ability(ability, item, context)
	elif item != null:
		granted = ItemGrantService.grant_item(item, 1, context)

	if not granted:
		if price > 0:
			Global.add_coins(price)
		return {"ok": false, "price": price, "entry": entry}
	Global.record_shop_purchase(merchant_id, item_id)
	return {"ok": true, "price": price, "entry": entry}
