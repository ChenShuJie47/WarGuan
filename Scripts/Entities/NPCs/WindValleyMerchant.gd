extends GrassLandMerchant
class_name WindValleyMerchant

## 风之谷商人。商品、价格和库存全部在继承场景的 Inspector 中配置。

func _ready() -> void:
	super._ready()
	npc_id = "WindValleyMerchant"
