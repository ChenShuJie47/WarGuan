extends CharacterBody2D

enum PlayerState { IDLE, MOVE, JUMP, DOWN }

var npc_autowalk_active: bool = false
var npc_autowalk_target_x: float = 0.0
var npc_autowalk_timeout: float = 0.0
var door_autowalk_active: bool = false
var is_control_locked: bool = false
var control_lock_timer: float = 0.0
var is_facing_right: bool = true
var base_move_speed: float = 110.0
var effective_horizontal_multiplier: float = 1.0
var ground_acceleration: float = 12.0
var current_state: int = PlayerState.IDLE
var animated_sprite: Sprite2D

func _ready() -> void:
	animated_sprite = Sprite2D.new()
	add_child(animated_sprite)

func get_accel_step_scale() -> float:
	return 1.0

func apply_gravity(delta: float) -> void:
	velocity.y += 980.0 * delta

func change_state(new_state: int) -> void:
	current_state = new_state
