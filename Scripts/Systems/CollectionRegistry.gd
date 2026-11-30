class_name CollectionRegistry
extends RefCounted

## 道具与能力定义的只读查询层。不做 autoload，也不负责绘制。

var _items_by_id: Dictionary = {}
var _abilities_by_id: Dictionary = {}
var _catalog: ItemCatalog
var _ability_catalog: AbilityCatalog

## 创建注册表。
## catalog_path / ability_catalog_path 为空时使用 ScenePaths 的集中路径。
func _init(catalog_path: String = "", ability_catalog_path: String = "") -> void:
	var resolved_item_path: String = catalog_path if catalog_path != "" else ScenePaths.ITEM_CATALOG
	var resolved_ability_path: String = ability_catalog_path if ability_catalog_path != "" else ScenePaths.ABILITY_CATALOG
	_catalog = load(resolved_item_path) as ItemCatalog
	_ability_catalog = load(resolved_ability_path) as AbilityCatalog
	if _catalog != null:
		for item in _catalog.items:
			if item != null and item.id != "":
				_items_by_id[item.id] = item
	if _ability_catalog != null:
		for ability in _ability_catalog.abilities:
			if ability != null and ability.ability_id != "":
				_abilities_by_id[ability.ability_id] = ability

## 获取 ItemData；不存在返回 null。
func get_item(item_id: String) -> ItemData:
	return _items_by_id.get(item_id, null) as ItemData

## 获取 AbilityData；不存在返回 null。
func get_ability(ability_id: String) -> AbilityData:
	return _abilities_by_id.get(ability_id, null) as AbilityData

## 获取全部定义。
func get_items() -> Array[ItemData]:
	var result: Array[ItemData] = []
	if _catalog == null:
		return result
	for item in _catalog.items:
		if item != null:
			result.append(item)
	return result

## 获取全部能力元数据。
func get_abilities() -> Array[AbilityData]:
	var result: Array[AbilityData] = []
	if _ability_catalog == null:
		return result
	for ability in _ability_catalog.abilities:
		if ability != null:
			result.append(ability)
	return result

## 按类别、区域与获得状态查询 ID。
## category 为 null 时不筛选类别；region 为空时不筛选区域。
func get_ids_by_category(category: Variant = null, region: String = "", obtained_only: bool = false) -> Array[String]:
	var result: Array[String] = []
	for item in get_items():
		if category != null and item.category != int(category):
			continue
		if region != "" and item.region != region:
			continue
		if obtained_only and not has(item.id):
			continue
		result.append(item.id)
	return result

## 某类别已获得数量。
func get_obtained_count(category: int) -> int:
	var count: int = 0
	for item in get_items():
		if item.category == category and has(item.id):
			count += 1
	return count

## 某类别定义总数。
func get_total_count(category: int) -> int:
	var count: int = 0
	for item in get_items():
		if item.category == category:
			count += 1
	return count

## 查询道具是否已获得。不同类别读取各自的正规存储。
func has(item_id: String) -> bool:
	var item: ItemData = get_item(item_id)
	if item == null:
		return false
	match item.category:
		ItemData.Category.QUEST:
			return TaskManager.get_quest_item_count(item_id) > 0
		ItemData.Category.RELIC:
			return int(Global.relic_counts.get(item_id, 0)) > 0
		ItemData.Category.KEY:
			return Global.key_count > 0
		_:
			return Global.is_item_collected(item_id)
