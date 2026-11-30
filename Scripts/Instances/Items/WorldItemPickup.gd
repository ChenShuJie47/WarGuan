class_name WorldItemPickup
extends Area2D

## 触碰拾取物。成功时只发 item_acquired，不直接写 Global 分类存储。

@export_group("道具")
## 道具定义。
@export var item_data: ItemData
## 本次获得数量。
@export_range(1, 9999, 1) var amount: int = 1
## 拾取音效。
@export var pickup_sfx: AudioStream

@export_group("表现")
## 拾取动画持续时长（秒）。
@export_range(0.0, 2.0, 0.01) var collect_duration: float = 0.18
## 是否启用待机上下浮动。
@export var float_enabled: bool = true
## 待机浮动幅度（像素）。
@export_range(0.0, 16.0, 0.5) var float_amplitude: float = 2.0
## 待机浮动速度（弧度/秒）。
@export_range(0.0, 20.0, 0.1) var float_speed: float = 3.0

@export_group("任务门禁")
## 非空时只有该任务处于 ACTIVE / READY_TO_TURN_IN 才可获取。
@export var required_quest_id: StringName = &""
## 任务未激活时是否完全隐藏。
@export var hide_until_quest_active: bool = false

@onready var visual: Sprite2D = $Visual
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var _collected: bool = false
var _float_time: float = 0.0
var _base_visual_y: float = 0.0
var _map_marker_id: StringName = &""

## 初始化连接、查重、地图标记和视觉数据。
func _ready() -> void:
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	_base_visual_y = visual.position.y
	_apply_item_visual()
	_connect_quest_signal()
	_refresh_quest_availability()
	if _should_remove_if_obtained():
		queue_free()
		return
	_add_map_marker_if_needed()

## 待机浮动；未启用时不产生视觉位移。
func _process(delta: float) -> void:
	if not float_enabled or _collected or visual == null:
		return
	_float_time += delta
	visual.position.y = _base_visual_y + sin(_float_time * float_speed) * float_amplitude

## 由宝箱等生成器设置数据。可在进树前或进树后调用。
func setup_world_item(data: ItemData, grant_amount: int = 1) -> void:
	item_data = data
	amount = maxi(grant_amount, 1)
	if is_node_ready():
		_apply_item_visual()
		_add_map_marker_if_needed()

## 触碰玩家后执行一次拾取。
func _on_body_entered(body: Node) -> void:
	if _collected or body == null or not body.is_in_group("player"):
		return
	collect()

## 执行拾取。返回是否成功，可重入保护。
func collect() -> bool:
	if _collected or item_data == null or not _quest_allows_acquisition():
		return false
	_collected = true
	collision_shape.set_deferred("disabled", true)
	_remove_map_marker()
	if not _grant_pickup():
		_collected = false
		return false
	if pickup_sfx != null:
		AudioManager.play_stream_sfx(pickup_sfx)
	if collect_duration > 0.0:
		var tween := create_tween().set_parallel(true)
		tween.tween_property(self, "scale", Vector2.ZERO, collect_duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tween.tween_property(self, "modulate:a", 0.0, collect_duration)
		await get_tree().create_timer(collect_duration).timeout
	queue_free()
	return true

## 子类可覆盖以接入能力包装。
func _grant_pickup() -> bool:
	return ItemGrantService.grant_item(item_data, amount, _build_context())

## 构造统一 context；只用于记录与展示。
func _build_context() -> Dictionary:
	return {
		"source": "touch",
		"position": global_position,
		"scene": get_tree().current_scene.scene_file_path if get_tree().current_scene != null else "",
	}

## 唯一系统道具已获得时不再生成。
func _should_remove_if_obtained() -> bool:
	if item_data == null or not item_data.is_unique:
		return false
	return Global.is_item_collected(item_data.id)

## 按 ItemData 配置纹理与可见性。
func _apply_item_visual() -> void:
	if visual == null:
		return
	visual.texture = item_data.icon if item_data != null else null
	visual.visible = visual.texture != null

## 需要地图提示时注册动态标记。
func _add_map_marker_if_needed() -> void:
	if not _quest_allows_acquisition() or item_data == null or not item_data.show_on_map or item_data.icon == null or MapManager == null:
		return
	_map_marker_id = StringName("item:%s:%d:%d" % [item_data.id, int(global_position.x), int(global_position.y)])
	MapManager.add_marker(_map_marker_id, global_position, item_data.icon, "item")

## 获取成功后移除地图提示。
func _remove_map_marker() -> void:
	if _map_marker_id != &"" and MapManager != null:
		MapManager.remove_marker(_map_marker_id)
	_map_marker_id = &""

## 订阅任务激活状态；只有配置了 required_quest_id 的拾取物需要。
func _connect_quest_signal() -> void:
	if required_quest_id == &"" or EventBus == null or EventBus.instance == null:
		return
	if not EventBus.instance.quest_state_changed.is_connected(_on_quest_state_changed):
		EventBus.instance.quest_state_changed.connect(_on_quest_state_changed)

## 目标是否允许被获取。空任务 ID 表示无门禁。
func _quest_allows_acquisition() -> bool:
	if required_quest_id == &"":
		return true
	var state: int = TaskManager.get_quest_state(required_quest_id)
	return state == TaskManager.QuestState.ACTIVE or state == TaskManager.QuestState.READY_TO_TURN_IN

## 根据任务状态恢复/关闭碰撞和可见性。
func _refresh_quest_availability() -> void:
	if hide_until_quest_active:
		var allowed: bool = _quest_allows_acquisition()
		visible = allowed
		monitoring = allowed
		if collision_shape != null:
			collision_shape.set_deferred("disabled", not allowed)
		if allowed:
			_add_map_marker_if_needed()
		else:
			_remove_map_marker()

func _on_quest_state_changed(quest_id: StringName, _new_state: int) -> void:
	if quest_id == required_quest_id:
		_refresh_quest_availability()
