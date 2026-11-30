class_name BirdNest
extends Area2D

## 鸟巢：把巨型鸟蛋放回巢中，神鸟会落地并停止攻击，随后赠送信徒笔记。

const NEST_EVENT_ID: StringName = &"grassland_nest_egg_placed"
const EGG_ITEM_ID: String = "quest_giant_bird_egg"

@export_group("鸟蛋")
## 放置所需任务道具。
@export var required_item_id: String = EGG_ITEM_ID

@export_group("神鸟")
## 用于演出和安全落地形态的 SacredBird 场景。
@export var sacred_bird_scene: PackedScene
## 神鸟落地位置相对鸟巢的偏移。
@export var bird_land_offset: Vector2 = Vector2(0, -20)
## 神鸟从出现到落地的时间（秒）。
@export_range(0.2, 5.0, 0.05) var bird_land_duration: float = 1.2
## 神鸟出现起点相对鸟巢的偏移。
@export var bird_spawn_offset: Vector2 = Vector2(-180, -240)
## 演出音效。
@export var event_sfx: AudioStream

@onready var prompt: Sprite2D = $InteractionPrompt
@onready var message_label: Label = $MessageLabel

var _player_in_range: bool = false
var _placing: bool = false

func _ready() -> void:
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)
	message_label.visible = false
	if _event_completed():
		_remove_active_sacred_birds()
		_spawn_safe_bird(true)
		_set_prompt_visible(false)

func _process(_delta: float) -> void:
	if _player_in_range and not _placing and not _event_completed() and Input.is_action_just_pressed("interactive"):
		place_egg()

## 尝试放置鸟蛋。返回是否触发。
func place_egg() -> bool:
	if _event_completed() or _placing:
		return false
	if not TaskManager.has_quest_item(required_item_id):
		_show_message("需要巨型鸟蛋")
		return false
	_placing = true
	if not TaskManager.consume_quest_item(required_item_id, 1):
		_placing = false
		return false
	_set_prompt_visible(false)
	Global.activate_world_event(NEST_EVENT_ID, {
		"source": "world",
		"position": global_position,
	})
	_remove_active_sacred_birds()
	_spawn_safe_bird(false)
	# 奖励与持久化事件同一时刻落地，避免玩家在落地演出期间离开房间导致奖励丢失。
	Global.grant_item("relic_believer_note", 1, "world")
	if event_sfx != null:
		AudioManager.play_stream_sfx(event_sfx)
	if CameraShakeManager != null:
		CameraShakeManager.shake("y_weak", null)
	await get_tree().create_timer(bird_land_duration + 0.35).timeout
	_placing = false
	return true

func _spawn_safe_bird(immediate: bool) -> void:
	if sacred_bird_scene == null:
		return
	for child in get_parent().get_children():
		if child.name == "NestSacredBird":
			return
	var bird: Node2D = sacred_bird_scene.instantiate() as Node2D
	bird.name = "NestSacredBird"
	bird.set("ignore_nest_event", true)
	get_parent().add_child(bird)
	_make_bird_harmless(bird)
	var land_position: Vector2 = global_position + bird_land_offset
	bird.global_position = land_position if immediate else global_position + bird_spawn_offset
	if not immediate and bird_land_duration > 0.0:
		var tween := create_tween()
		tween.set_trans(Tween.TRANS_QUAD)
		tween.set_ease(Tween.EASE_IN)
		tween.tween_property(bird, "global_position", land_position, bird_land_duration)

## 禁用神鸟 AI、碰撞和所有伤害区域，只留下视觉演出。
func _make_bird_harmless(root_node: Node) -> void:
	root_node.set_process(false)
	root_node.set_physics_process(false)
	root_node.remove_from_group("sacred_bird")
	_disable_combat_nodes(root_node)

func _disable_combat_nodes(node: Node) -> void:
	if node is CollisionShape2D:
		(node as CollisionShape2D).set_deferred("disabled", true)
	elif node is Area2D:
		(node as Area2D).monitoring = false
		(node as Area2D).monitorable = false
	elif node is CharacterBody2D:
		(node as CharacterBody2D).collision_layer = 0
		(node as CharacterBody2D).collision_mask = 0
	for child in node.get_children():
		_disable_combat_nodes(child)

func _remove_active_sacred_birds() -> void:
	for bird in get_tree().get_nodes_in_group("sacred_bird"):
		if is_instance_valid(bird):
			bird.queue_free()

func _event_completed() -> bool:
	return bool(Global.world_events.get(String(NEST_EVENT_ID), false))

func _show_message(text: String) -> void:
	message_label.text = text
	message_label.visible = true
	await get_tree().create_timer(1.2).timeout
	if message_label != null:
		message_label.visible = false

func _set_prompt_visible(visible_state: bool) -> void:
	if prompt != null:
		prompt.visible = visible_state

func _on_body_entered(body: Node) -> void:
	if body != null and body.is_in_group("player"):
		_player_in_range = true
		_set_prompt_visible(not _event_completed())

func _on_body_exited(body: Node) -> void:
	if body != null and body.is_in_group("player"):
		_player_in_range = false
		_set_prompt_visible(false)
