extends State
## Run — бег после двойного нажатия влево/вправо.
## Атака на бегу переходит в удар с разбега.

var _player: Player
var _machine: StateMachine

func enter(_previous: State) -> void:
	_player = actor as Player
	_machine = machine as StateMachine
	if _player != null:
		_player.set_pose(Player.Pose.RUN)
		_player.is_running = true

func exit() -> void:
	if _player != null:
		_player.is_running = false

func physics_update(delta: float) -> void:
	if _player == null:
		return

	_player.move_on_plane(delta, Player.RUN_SPEED)

	if Input.is_action_just_pressed("magic"):
		_player.cast_magic()

	if Input.is_action_just_pressed("attack"):
		_machine.change_state(&"RunAttack")
		return

	if Input.is_action_just_pressed("jump"):
		_player.start_jump()
		_machine.change_state(&"Jump")
		return

	# Отпустил направление — бег заканчивается.
	if _player.get_input_direction().length_squared() < 0.01:
		_machine.change_state(&"Idle")
