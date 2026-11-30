class_name InteractItemPickup
extends Area2D

## 交互拾取物。进入范围后显示提示，按 interactive 拾取。

@export_group("道具")
## 道具定义。
@export var item_data: ItemData
## 本次获得数量。
@export_range(1, 9999, 1) var amount: int = 1
## 拾取音效。
@export var pickup_sfx: AudioStream
## context.source 标记；普通交互为 interact，宝箱生成时设为 chest。
@export var context_source: String = "interact"

@export_group("表现")
## 拾取动画持续时长（秒）。
@export_range(0.0, 2.0, 0.01) var collect_duration: float = 0.18
## 拾取后生成的竖直抛物线落点相对偏移（像素）。
@export var spawn_pop_offset: Vector2 = Vector2(0, -42)
## 弹出动画时长（秒）。
@export_range(0.05, 2.0, 0.01) var spawn_pop_duration: float = 0.34
## 待机上下浮动幅度（像素）。
@export_range(0.0, 16.0, 0.5) var float_amplitude: float = 2.0
## 待机浮动速度（弧度/秒）。
@export_range(0.0, 20.0, 0.1) var float_speed: float = 3.0
## 是否使用占位泛光脉冲。
@export var glow_enabled: bool = true
## 泛光脉冲幅度。
@export_range(0.0, 1.0, 0.01) var glow_amount: float = 0.18
## 泛光脉冲速度（弧度/秒）。
@export_range(0.0, 20.0, 0.1) var glow_speed: float = 4.0

@export_group("任务门禁")
## 非空时只有该任务处于 ACTIVE / READY_TO_TURN_IN 才可获取。
@export var required_quest_id: StringName = &""
## 任务未激活时是否完全隐藏。
@export var hide_until_quest_active: bool = false

@onready var visual: Sprite2D = $Visual
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var interaction_prompt: Node2D = get_node_or_null("InteractionPrompt") as Node2D

var _player_in_range: bool = false
var _collected: bool = false
var _float_time: float = 0.0
var _base_visual_y: float = 0.0
var _map_marker_id: StringName = &""

## 初始化范围信号、查重、视觉与地图标记。
func _ready() -> void:
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)
	_base_visual_y = visual.position.y
	_apply_item_visual()
	_connect_quest_signal()
	_refresh_quest_availability()
	_update_prompt()
	if _should_remove_if_obtained():
		queue_free()
		return
	_add_map_marker_if_needed()

## 范围内轮询统一交互键，并处理待机浮动。
func _process(delta: float) -> void:
	if _collected:
		return
	_float_time += delta
	if visual != null:
		visual.position.y = _base_visual_y + sin(_float_time * float_speed) * float_amplitude
		if glow_enabled and not _collected:
			var glow: float = 1.0 + (sin(_float_time * glow_speed) * 0.5 + 0.5) * glow_amount
			visual.modulate = Color(glow, glow, glow, 1.0)
	if _player_in_range and Input.is_action_just_pressed("interactive"):
		collect()

## 配置道具。宝箱生成道具时调用。
func setup_item(data: ItemData, grant_amount: int = 1) -> void:
	item_data = data
	amount = maxi(grant_amount, 1)
	if is_node_ready():
		_apply_item_visual()
		_add_map_marker_if_needed()

## 从原点弹出并落回当前锚点，形成宝箱掉落表现。
func play_spawn_pop() -> void:
	if visual == null or spawn_pop_duration <= 0.0:
		return
	visual.position = Vector2.ZERO
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_QUAD)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(visual, "position", spawn_pop_offset, spawn_pop_duration * 0.55)
	tween.set_ease(Tween.EASE_IN)
	tween.tween_property(visual, "position", Vector2.ZERO, spawn_pop_duration * 0.45)

## 执行拾取。返回是否成功，可重入保护。
func collect() -> bool:
	if _collected or item_data == null or not _quest_allows_acquisition():
		return false
	_collected = true
	collision_shape.set_deferred("disabled", true)
	_update_prompt()
	_remove_map_marker()
	if not ItemGrantService.grant_item(item_data, amount, _build_context()):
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

## 进入范围后显示交互提示。
func _on_body_entered(body: Node) -> void:
	if body != null and body.is_in_group("player"):
		_player_in_range = true
		_update_prompt()

## 离开范围后隐藏交互提示。
func _on_body_exited(body: Node) -> void:
	if body != null and body.is_in_group("player"):
		_player_in_range = false
		_update_prompt()

## 构造 context。
func _build_context() -> Dictionary:
	return {
		"source": context_source,
		"position": global_position,
		"scene": get_tree().current_scene.scene_file_path if get_tree().current_scene != null else "",
	}

## 唯一系统道具已获得时不再生成。
func _should_remove_if_obtained() -> bool:
	if item_data == null or not item_data.is_unique:
		return false
	return Global.is_item_collected(item_data.id)

## 应用道具图标。
func _apply_item_visual() -> void:
	if visual == null:
		return
	visual.texture = item_data.icon if item_data != null else null
	visual.visible = visual.texture != null

## 更新交互提示。
func _update_prompt() -> void:
	if interaction_prompt != null:
		interaction_prompt.visible = _player_in_range and not _collected and _quest_allows_acquisition()

## 添加地图待拾取标记。
func _add_map_marker_if_needed() -> void:
	if not _quest_allows_acquisition() or item_data == null or not item_data.show_on_map or item_data.icon == null or MapManager == null:
		return
	_map_marker_id = StringName("item:%s:%d:%d" % [item_data.id, int(global_position.x), int(global_position.y)])
	MapManager.add_marker(_map_marker_id, global_position, item_data.icon, "item")

## 移除地图待拾取标记。
func _remove_map_marker() -> void:
	if _map_marker_id != &"" and MapManager != null:
		MapManager.remove_marker(_map_marker_id)
	_map_marker_id = &""

## 订阅任务激活状态。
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

## 根据任务状态恢复/关闭碰撞、提示与可见性。
func _refresh_quest_availability() -> void:
	if not hide_until_quest_active:
		return
	var allowed: bool = _quest_allows_acquisition()
	visible = allowed
	monitoring = allowed
	if collision_shape != null:
		collision_shape.set_deferred("disabled", not allowed)
	if not allowed:
		_player_in_range = false
		_update_prompt()
		_remove_map_marker()
	else:
		_add_map_marker_if_needed()

func _on_quest_state_changed(quest_id: StringName, _new_state: int) -> void:
	if quest_id == required_quest_id:
		_refresh_quest_availability()
