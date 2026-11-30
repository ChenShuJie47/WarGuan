class_name Chest
extends Area2D

## 通用宝箱。普通/空箱/上锁/宝箱怪通过导出参数切换，等级内容由掉落表资源决定。

signal open_finished

@export_group("身份")
## 场景实例唯一 ID，建议使用 room_id + 后缀。
@export var chest_id: String = ""
## 所在房间 ID，用于重复 ID 检查与调试。
@export var room_id: String = ""

@export_group("内容")
## 掉落表；为空表示无掉落。
@export var loot_table: ChestLootTable
## 空箱：不结算 loot_table。
@export var is_empty: bool = false
## 宝箱怪：开启后生成该场景。
@export var mimic_scene: PackedScene

@export_group("上锁")
## 开启是否需要消耗钥匙。
@export var requires_key: bool = false
## 开启一次消耗的钥匙数。
@export_range(0, 999, 1) var key_cost: int = 1

@export_group("外观")
## 外观资源；为空时使用 ScenePaths 默认资源。
@export var appearance: ChestAppearance
## 不可开启提示显示时长（秒）。
@export_range(0.1, 5.0, 0.1) var message_duration: float = 1.2

@export_group("开启动画")
## 点击交互后多久真正打开（秒）。
@export_range(0.0, 2.0, 0.01) var open_start_delay: float = 0.24
## 钱币错峰弹出目标总时长（秒）；系统会按钱币数量动态计算间隔。
@export_range(0.0, 2.0, 0.01) var coin_stagger_total: float = 2.4
## 单枚钱币间隔上下限（秒）。
@export_range(0.005, 0.08, 0.001) var min_coin_stagger: float = 0.02
@export_range(0.005, 0.2, 0.001) var max_coin_stagger: float = 0.08
## 钱币全部出现后，等待多久再弹道具。
@export_range(0.0, 2.0, 0.01) var item_start_delay: float = 0.6
## 多件道具之间的错峰间隔。
@export_range(0.005, 0.2, 0.001) var item_stagger_interval: float = 0.6

@onready var visual_root: Node2D = $VisualRoot
@onready var closed_sprite: Sprite2D = $VisualRoot/ClosedSprite
@onready var opened_sprite: Sprite2D = $VisualRoot/OpenedSprite
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var interaction_prompt: Node2D = $InteractionPrompt
@onready var message_label: Label = $MessageLabel

var _player_in_range: bool = false
var _opened: bool = false
var _opening: bool = false
var _message_timer: float = 0.0

## 初始化查重、连接、外观与已开启状态。
func _ready() -> void:
	add_to_group("chest_instance")
	_check_duplicate_id()
	if appearance == null:
		push_warning("Chest: appearance 未配置")
	_apply_closed_visual()
	_spawn_particle_if_configured(appearance.ambient_particle_scene if appearance != null else null)
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)
	message_label.visible = false
	if Global.was_chest_opened_this_session(chest_id):
		_set_open_visual()
		_opened = true
		collision_shape.set_deferred("disabled", true)
	elif Global.is_chest_opened(chest_id):
		# 上一轮游戏已经清理过该宝箱；重新进入游戏时不再显示。
		_opened = true
		visible = false
		collision_shape.set_deferred("disabled", true)
		_update_prompt()
		queue_free.call_deferred()
		return
	_update_prompt()

## 应用关闭状态外观。纹理由 ChestAppearance 提供，不做占位兜底。
func _apply_closed_visual() -> void:
	if appearance == null:
		return
	closed_sprite.texture = appearance.closed_texture
	closed_sprite.visible = appearance.closed_texture != null
	opened_sprite.texture = appearance.opened_texture
	opened_sprite.visible = false

## 范围内轮询 interactive；处理临时锁提示。
func _process(delta: float) -> void:
	if _message_timer > 0.0:
		_message_timer -= delta
		if _message_timer <= 0.0:
			message_label.visible = false
	if _player_in_range and not _opened and not _opening and Input.is_action_just_pressed("interactive"):
		try_open()

## 尝试开启宝箱。返回是否真正开启。
func try_open() -> bool:
	if _opened or _opening:
		return false
	if requires_key and not Global.consume_key(key_cost):
		_show_message("需要 %d 把钥匙" % key_cost)
		if appearance != null and appearance.locked_sfx != null:
			AudioManager.play_stream_sfx(appearance.locked_sfx)
		return false
	_opening = true
	_opened = true
	collision_shape.set_deferred("disabled", true)
	_update_prompt()
	_run_open_sequence()
	return true

## 延迟打开 - 记录开启 - 错峰弹出内容。
func _run_open_sequence() -> void:
	if open_start_delay > 0.0:
		await get_tree().create_timer(open_start_delay).timeout
	_play_open_feedback()
	if EventBus != null and EventBus.instance != null:
		var table_id: String = String(loot_table.id) if loot_table != null else ""
		EventBus.instance.notify_chest_opened(chest_id, table_id, _build_context())
	if mimic_scene != null:
		_spawn_mimic()
	elif not is_empty:
		await _spawn_loot()
	_opening = false
	open_finished.emit()

## 播放开启反馈后切换到开启态外观。
func _play_open_feedback() -> void:
	if appearance != null and appearance.open_sfx != null:
		AudioManager.play_stream_sfx(appearance.open_sfx)
	_spawn_particle_if_configured(appearance.open_particle_scene if appearance != null else null)
	_set_open_visual()
	var open_duration: float = appearance.open_animation_duration if appearance != null else 0.0
	var peak: float = appearance.open_scale_peak if appearance != null else 1.0
	if open_duration > 0.0:
		var tween := create_tween()
		tween.tween_property(visual_root, "scale", Vector2.ONE * peak, open_duration * 0.45)
		tween.tween_property(visual_root, "scale", Vector2.ONE, open_duration * 0.55)

## 切换开启后外观。
func _set_open_visual() -> void:
	closed_sprite.visible = false
	opened_sprite.visible = appearance != null and appearance.opened_texture != null

## 按外观资源配置可选粒子场景。
func _spawn_particle_if_configured(scene: PackedScene) -> void:
	if scene == null:
		return
	var particle: Node = scene.instantiate()
	add_child(particle)
	if particle is Node2D:
		(particle as Node2D).position = Vector2.ZERO

## 生成宝箱怪；宝箱自身只负责一次性记录与外观。
func _spawn_mimic() -> void:
	var mimic: Node = mimic_scene.instantiate()
	var host: Node = get_parent()
	host.add_child(mimic)
	if mimic is Node2D:
		(mimic as Node2D).global_position = global_position + Vector2(0, -8)

## 结算掉落表并生成钱币/道具表现。
func _spawn_loot() -> void:
	if loot_table == null:
		return
	var result: Dictionary = _resolve_loot(loot_table)
	var coin_total: int = int(result.get("coins", 0))
	if coin_total > 0:
		Global.add_coins(coin_total)
	var coin_values: Array = result.get("coin_values", [])
	var coin_interval: float = clampf(
		coin_stagger_total / maxf(float(coin_values.size()), 1.0),
		min_coin_stagger,
		max_coin_stagger
	)
	var coin_scene: PackedScene = load(ScenePaths.COIN)
	var coin_template: Node = coin_scene.instantiate() if coin_scene != null else null
	for value: int in coin_values:
		_spawn_single_coin(value, coin_template)
		if coin_interval > 0.0:
			await get_tree().create_timer(coin_interval).timeout
	if coin_template != null:
		coin_template.free()
	if item_start_delay > 0.0:
		await get_tree().create_timer(item_start_delay).timeout
	var items: Dictionary = result.get("items", {})
	var index: int = 0
	for item_id: String in items.keys():
		var amount: int = int(items[item_id])
		var item: ItemData = Global.get_collection_registry().get_item(item_id)
		if item == null or (item.is_unique and Global.is_item_collected(item.id)):
			continue
		_spawn_item_pickup(item, amount, index)
		index += 1
		if item_stagger_interval > 0.0:
			await get_tree().create_timer(item_stagger_interval).timeout

## 解析掉落表。返回 { "coins": int, "items": {item_id: amount} }。
func _resolve_loot(table: ChestLootTable) -> Dictionary:
	var result: Dictionary = {"coins": 0, "coin_values": [], "items": {}}
	var random_pool: Array[ChestLootEntry] = []
	for entry in table.entries:
		if entry == null:
			continue
		if entry.guaranteed or table.roll_mode == ChestLootTable.RollMode.ALL_GUARANTEED:
			_apply_loot_entry(result, entry)
		elif entry.weight > 0.0:
			random_pool.append(entry)
	if table.roll_mode == ChestLootTable.RollMode.ALL_GUARANTEED:
		return result
	for _i in range(maxi(table.roll_count, 0)):
		var picked: ChestLootEntry = _pick_weighted(random_pool)
		if picked == null:
			break
		_apply_loot_entry(result, picked)
		random_pool.erase(picked)
	return result

## 按权重随机挑选一条并移除，避免同一条重复命中。
func _pick_weighted(pool: Array[ChestLootEntry]) -> ChestLootEntry:
	var total_weight: float = 0.0
	for entry in pool:
		total_weight += maxf(entry.weight, 0.0)
	if total_weight <= 0.0:
		return null
	var roll: float = randf_range(0.0, total_weight)
	for entry in pool:
		roll -= maxf(entry.weight, 0.0)
		if roll <= 0.0:
			return entry
	return pool.back()

## 把单条掉落累加进结果。
func _apply_loot_entry(result: Dictionary, entry: ChestLootEntry) -> void:
	if entry == null:
		return
	var amount: int = entry.roll_amount()
	if entry.is_coin_entry():
		result["coins"] = int(result.get("coins", 0)) + entry.coin_amount * amount
		var coin_values: Array = result["coin_values"]
		for _i in range(amount):
			coin_values.append(entry.coin_amount)
		return
	var items: Dictionary = result["items"]
	items[entry.item_id] = int(items.get(entry.item_id, 0)) + amount

## 生成单枚钱币飞向玩家的表现，使用 Coin 场景对应面值纹理。
func _spawn_single_coin(value: int, coin_template: Node) -> void:
	var effect_scene: PackedScene = load(ScenePaths.COIN_BURST_EFFECT)
	var effect := effect_scene.instantiate() as CoinBurstEffect
	get_parent().add_child(effect)
	effect.global_position = global_position + Vector2(0, -8)
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	var texture: Texture2D = null
	if coin_template != null:
		if value >= 50:
			texture = coin_template.get("texture_50") as Texture2D
		elif value >= 20:
			texture = coin_template.get("texture_20") as Texture2D
		else:
			texture = coin_template.get("texture_5") as Texture2D
	effect.setup(value, texture, player)

## 生成需交互拾取的道具；不同道具错开位置。
func _spawn_item_pickup(item: ItemData, amount: int, index: int) -> void:
	var pickup_scene: PackedScene = load(ScenePaths.INTERACT_ITEM_PICKUP)
	var pickup := pickup_scene.instantiate() as InteractItemPickup
	get_parent().add_child(pickup)
	pickup.global_position = global_position + Vector2(18.0 + (index % 3) * 20.0, -8.0)
	pickup.context_source = "chest"
	pickup.setup_item(item, amount)
	pickup.call_deferred("play_spawn_pop")

## 构造宝箱 context。
func _build_context() -> Dictionary:
	return {
		"source": "chest",
		"position": global_position,
		"room_id": room_id,
	}

## 显示上锁提示。
func _show_message(text: String) -> void:
	message_label.text = text
	message_label.visible = true
	_message_timer = message_duration

## 更新交互提示可见性。
func _update_prompt() -> void:
	interaction_prompt.visible = _player_in_range and not _opened

## 进入交互范围。
func _on_body_entered(body: Node) -> void:
	if body != null and body.is_in_group("player"):
		_player_in_range = true
		_update_prompt()

## 离开交互范围。
func _on_body_exited(body: Node) -> void:
	if body != null and body.is_in_group("player"):
		_player_in_range = false
		_update_prompt()

## 检查同房间是否存在重复 chest_id。
func _check_duplicate_id() -> void:
	if chest_id == "":
		push_warning("Chest: chest_id 为空，无法持久化开启状态")
		return
	for node in get_tree().get_nodes_in_group("chest_instance"):
		if node == self or not node is Chest:
			continue
		var other := node as Chest
		if other.chest_id == chest_id:
			push_warning("Chest: 重复 chest_id %s（%s 与 %s）" % [chest_id, other.get_path(), get_path()])
