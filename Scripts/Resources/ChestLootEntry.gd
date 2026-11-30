class_name ChestLootEntry
extends Resource

## 宝箱掉落表中的一条规则。item_id 与 coin_amount 二选一。

@export_group("内容")
## 道具 ID；为空表示本条掉钱。
@export var item_id: String = ""
## 钱币数量；item_id 非空时忽略。
@export_range(0, 999999, 1) var coin_amount: int = 0

@export_group("数量")
## 最少数量。
@export_range(1, 9999, 1) var amount_min: int = 1
## 最多数量。
@export_range(1, 9999, 1) var amount_max: int = 1

@export_group("抽取")
## 随机权重，必须大于 0 才会进入随机池。
@export_range(0.0, 10000.0, 0.01) var weight: float = 1.0
## 是否无视抽取数必掉。
@export var guaranteed: bool = false

## 返回一个合法数量。参数/返回值为数量，不修改资源。
func roll_amount() -> int:
	return randi_range(maxi(amount_min, 1), maxi(amount_max, maxi(amount_min, 1)))

## 是否为钱币条目。
func is_coin_entry() -> bool:
	return item_id.strip_edges() == "" and coin_amount > 0
