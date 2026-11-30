class_name RoomAccessGate
extends Area2D

## 玩家屋子/特殊房间门禁检查组件。只检查并可选消耗资源，不直接改 Door 逻辑。

enum AccessMode {
	KEY,
	TOKEN,
}

signal access_granted()

@export_group("门禁")
## 使用可叠加钥匙或唯一令牌。
@export var access_mode: AccessMode = AccessMode.KEY
## 钥匙消耗数量。
@export_range(0, 99, 1) var key_cost: int = 1
## 特殊令牌 ID。
@export var token_id: StringName = &""
## 检查通过时是否立即扣除钥匙。
@export var consume_on_grant: bool = true

@export_group("提示")
## 无权限提示显示时长（秒）。
@export_range(0.1, 5.0, 0.1) var message_duration: float = 1.2

@onready var prompt: Node2D = get_node_or_null("InteractionPrompt") as Node2D
@onready var message_label: Label = get_node_or_null("MessageLabel") as Label

var _player_in_range: bool = false
var _message_timer: float = 0.0

func _ready() -> void:
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)
	_update_prompt()

func _process(delta: float) -> void:
	if _message_timer > 0.0:
		_message_timer -= delta
		if _message_timer <= 0.0 and message_label != null:
			message_label.visible = false
	if _player_in_range and Input.is_action_just_pressed("interactive"):
		try_grant_access()

## 只读检查；不扣除资源。
func check_access() -> bool:
	match access_mode:
		AccessMode.TOKEN:
			return Global.has_token(token_id)
		_:
			return Global.key_count >= key_cost

## 尝试授权。成功时可扣除钥匙并发 access_granted。
func try_grant_access() -> bool:
	if not check_access():
		_show_message(_build_denied_message())
		return false
	if consume_on_grant and access_mode == AccessMode.KEY:
		if not Global.consume_key(key_cost):
			_show_message(_build_denied_message())
			return false
	access_granted.emit()
	return true

func _build_denied_message() -> String:
	if access_mode == AccessMode.TOKEN:
		return "缺少特殊令牌"
	return "需要 %d 把钥匙" % key_cost

func _show_message(text: String) -> void:
	if message_label != null:
		message_label.text = text
		message_label.visible = true
	_message_timer = message_duration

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
