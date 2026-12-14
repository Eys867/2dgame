extends State
## Grab — захват врага вплотную и бросок через себя.
##
## Захват: Атака рядом с целью. Бросок: Атака ещё раз (или через 0.9 с).

const HOLD_TIME: float = 0.9
const HOLD_OFFSET_X: float = 14.0
## Защита от того же нажатия Атаки, которое открыло захват.
const INPUT_GUARD: float = 0.15

var _player: Player
var _machine: StateMachine
var _target: Node2D
var _timer: float = 0.0

func enter(_previous: State) -> void:
	_player = actor as Player
	_machine = machine as StateMachine
	if _player == null:
		return

	_target = _player.find_grab_target()
	if _target == null:
		_machine.change_state(&"Idle")
		return

	_player.set_pose(Player.Pose.GRAB)
	if _target.has_method("on_grabbed"):
		_target.call("on_grabbed", _player)
	_timer = 0.0

func physics_update(delta: float) -> void:
	if _player == null:
		return

	if _target == null or not is_instance_valid(_target):
		_machine.change_state(&"Idle")
		return

	_timer += delta
	# Цель висит перед игроком, на той же глубине.
	_target.global_position = _player.global_position + Vector2(
		float(_player.facing) * HOLD_OFFSET_X,
		0.0
	)

	if _timer >= INPUT_GUARD and Input.is_action_just_pressed("attack"):
		_throw()
		return

	if _timer >= HOLD_TIME:
		_throw()

func _throw() -> void:
	var target: Node2D = _target
	_target = null
	if target != null and is_instance_valid(target) and target.has_method("on_thrown"):
		target.call("on_thrown", _player.facing)
	_machine.change_state(&"Idle")
