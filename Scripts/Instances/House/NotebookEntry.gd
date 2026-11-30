class_name NotebookEntry
extends Area2D

## 玩家屋书桌/笔记本入口。复用现有 GameSettingScene 作为沃玛的笔记。

@onready var prompt: Node2D = get_node_or_null("InteractionPrompt") as Node2D

var _player_in_range: bool = false

func _ready() -> void:
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)
	_update_prompt()

func _process(_delta: float) -> void:
	if _player_in_range and Input.is_action_just_pressed("interactive"):
		open_notebook()

## 通过 PlayerUI 统一打开，确保暂停、计时、HUD 隐藏与暗化路径一致。
func open_notebook() -> void:
	var player_ui: Node = get_tree().get_first_node_in_group("player_ui")
	if player_ui != null and player_ui.has_method("open_notebook"):
		player_ui.call("open_notebook")
		return
	var scene: PackedScene = ScenePaths.load_game_setting()
	if scene == null:
		return
	var page: Node = scene.instantiate()
	get_tree().root.add_child(page)

func _update_prompt() -> void:
	if prompt != null:
		prompt.visible = _player_in_range

func _on_body_entered(body: Node) -> void:
	if body != null and body.is_in_group("player"):
		_player_in_range = true
		_update_prompt()

func _on_body_exited(body: Node) -> void:
	if body != null and body.is_in_group("player"):
		_player_in_range = false
		_update_prompt()
