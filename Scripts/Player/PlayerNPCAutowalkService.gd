class_name PlayerNPCAutowalkService
extends RefCounted

## NPC 交互前的短距离自动走位：只横向走到碰撞区中点，保持正常 MOVE 动画。

const ARRIVE_TOLERANCE: float = 4.0
const SNAP_TOLERANCE: float = 1.5

## 开始自动走位。返回 true 表示需要移动，false 表示已经对齐。
static func begin(player: Node, target_x: float, facing_right: bool, timeout: float = 1.6) -> bool:
	if absf(player.global_position.x - target_x) <= SNAP_TOLERANCE:
		_apply_facing(player, facing_right)
		return false
	player.npc_autowalk_active = true
	player.npc_autowalk_target_x = target_x
	player.npc_autowalk_timeout = maxf(timeout, 0.15)
	player.velocity.x = 0.0
	player.is_control_locked = true
	player.control_lock_timer = player.npc_autowalk_timeout + 0.2
	player.set_process_input(false)
	_apply_facing(player, facing_right)
	player.change_state(player.PlayerState.MOVE)
	return true

## 每帧推进自动走位。返回 true 表示已完成。
static func update(player: Node, fixed_delta: float) -> bool:
	if not player.npc_autowalk_active:
		return true
	player.npc_autowalk_timeout -= fixed_delta
	var delta_x: float = player.npc_autowalk_target_x - player.global_position.x
	if player.npc_autowalk_timeout <= 0.0 or (player.is_on_floor() and absf(delta_x) <= ARRIVE_TOLERANCE):
		if absf(delta_x) <= SNAP_TOLERANCE:
			player.global_position.x = player.npc_autowalk_target_x
		finish(player)
		return true

	var direction: float = signf(delta_x)
	var target_speed: float = player.base_move_speed * player.effective_horizontal_multiplier
	var acceleration: float = player.ground_acceleration * player.base_move_speed * player.effective_horizontal_multiplier
	player.velocity.x = move_toward(player.velocity.x, direction * target_speed, acceleration * player.get_accel_step_scale())
	if not player.is_on_floor():
		player.apply_gravity(fixed_delta)
	player.move_and_slide()

	if player.is_on_floor():
		player.change_state(player.PlayerState.MOVE if absf(player.velocity.x) > 8.0 else player.PlayerState.IDLE)
	else:
		player.change_state(player.PlayerState.JUMP if player.velocity.y < 0.0 else player.PlayerState.DOWN)
	return false

## 结束自动走位并恢复输入。
static func finish(player: Node) -> void:
	player.npc_autowalk_active = false
	player.npc_autowalk_timeout = 0.0
	player.velocity.x = 0.0
	player.is_control_locked = false
	player.control_lock_timer = 0.0
	player.set_process_input(true)
	if player.is_on_floor():
		player.change_state(player.PlayerState.IDLE)
	else:
		player.change_state(player.PlayerState.DOWN)

static func _apply_facing(player: Node, facing_right: bool) -> void:
	player.is_facing_right = facing_right
	if player.animated_sprite:
		player.animated_sprite.flip_h = not facing_right
