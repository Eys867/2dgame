extends State
## Jump — прыжок и приземление.
## Высота хранится в Player.jump_height, глубина Z при этом не меняется.
## Нажатие Атаки в воздухе переводит в JumpAttack.

var _player: Player
var _machine: StateMachine
var _was_airborne: bool = false

func enter(_previous: State) -> void:
	_player = actor as Player
	_machine = machine as StateMachine
	if _player != null:
		_player.set_pose(Player.Pose.JUMP)
		_player.is_running = false

func physics_update(delta: float) -> void:
	if _player == null:
		return

	if Input.is_action_just_pressed("attack"):
		_machine.change_state(&"JumpAttack")
		return

	# В воздухе управление слабее обычной ходьбы.
	_player.move_on_plane(delta, Player.WALK_SPEED * Player.AIR_CONTROL)

	if _player.jump_height > 0.0:
		_was_airborne = true
	elif _was_airborne:
		_was_airborne = false
		if _player.get_input_direction().length_squared() > 0.01:
			_machine.change_state(&"Walk")
		else:
			_machine.change_state(&"Idle")
