class_name DisplaySlot
extends Node2D

## 玩家屋陈列位。按绑定 ID 查询既有进度，获得后显示并恢复碰撞/处理。

enum BindingType {
	ITEM,
	ABILITY,
	ACHIEVEMENT,
	QUEST,
}

@export_group("绑定")
## 绑定的进度类型。
@export var binding_type: BindingType = BindingType.ITEM
## 道具 ID、能力 ID、成就 ID 或任务 ID。
@export var binding_id: StringName = &""

@export_group("节点")
## 可选视觉根；为空时控制本节点可见性。
@export var visual_root_path: NodePath

var _initial_states: Dictionary = {}
var _visual_root: CanvasItem = null

## 初始化缓存并订阅进度信号。
func _ready() -> void:
	_cache_node_states(self)
	_visual_root = get_node_or_null(visual_root_path) as CanvasItem if visual_root_path != NodePath("") else self
	_connect_progress_signals()
	refresh()

## 刷新显示状态。发信号来源不会改变绑定规则。
func refresh() -> void:
	var unlocked: bool = _is_unlocked()
	if _visual_root != null:
		_visual_root.visible = unlocked
	_restore_or_disable_collisions(self, unlocked)

## 查询绑定目标是否已获得。
func _is_unlocked() -> bool:
	var id: String = String(binding_id)
	match binding_type:
		BindingType.ABILITY:
			return Global.is_ability_unlocked(id)
		BindingType.ACHIEVEMENT:
			return AchievementManager.is_unlocked(binding_id)
		BindingType.QUEST:
			return TaskManager.get_quest_state(binding_id) == TaskManager.QuestState.COMPLETED
		_:
			return Global.get_collection_registry().has(id)

## 连接道具、能力、成就和任务变化。
func _connect_progress_signals() -> void:
	if EventBus != null and EventBus.instance != null:
		if not EventBus.instance.item_acquired.is_connected(_on_item_acquired):
			EventBus.instance.item_acquired.connect(_on_item_acquired)
		if not EventBus.instance.ability_unlocked.is_connected(_on_ability_unlocked):
			EventBus.instance.ability_unlocked.connect(_on_ability_unlocked)
		if not EventBus.instance.quest_state_changed.is_connected(_on_quest_state_changed):
			EventBus.instance.quest_state_changed.connect(_on_quest_state_changed)
	if AchievementManager != null and not AchievementManager.achievement_unlocked.is_connected(_on_achievement_unlocked):
		AchievementManager.achievement_unlocked.connect(_on_achievement_unlocked)

## 保存节点初始碰撞状态。
func _cache_node_states(node: Node) -> void:
	if node is CollisionObject2D:
		_initial_states[node] = (node as CollisionObject2D).collision_layer
	for child in node.get_children():
		_cache_node_states(child)

## 未解锁时关闭碰撞、监测与子节点处理；解锁后恢复初始层。
func _restore_or_disable_collisions(node: Node, enabled: bool) -> void:
	if node is CollisionShape2D:
		(node as CollisionShape2D).set_deferred("disabled", not enabled)
	elif node is CollisionObject2D:
		var collision_object := node as CollisionObject2D
		if enabled:
			collision_object.collision_layer = int(_initial_states.get(node, collision_object.collision_layer))
		else:
			collision_object.collision_layer = 0
		if node is Area2D:
			(node as Area2D).monitoring = enabled
		node.process_mode = Node.PROCESS_MODE_INHERIT if enabled else Node.PROCESS_MODE_DISABLED
	for child in node.get_children():
		_restore_or_disable_collisions(child, enabled)

func _on_item_acquired(item_id: String, _amount: int, _context: Dictionary) -> void:
	if binding_type == BindingType.ITEM and item_id == String(binding_id):
		refresh()

func _on_ability_unlocked(ability_id: String, _context: Dictionary) -> void:
	if binding_type == BindingType.ABILITY and ability_id == String(binding_id):
		refresh()

func _on_achievement_unlocked(achievement_id: StringName) -> void:
	if binding_type == BindingType.ACHIEVEMENT and achievement_id == binding_id:
		refresh()

func _on_quest_state_changed(quest_id: StringName, _new_state: int) -> void:
	if binding_type == BindingType.QUEST and quest_id == binding_id:
		refresh()
