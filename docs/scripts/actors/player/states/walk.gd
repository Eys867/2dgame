extends State
## Walk — обычная ходьба по улице (X) и по глубине (Z).

var _player: Player
var _machine: StateMachine

func enter(_previous: State) -> void:
	_player = actor as Player
	_machine = machine as StateMachine
	if _player != null:
		_player.set_pose(Player.Pose.WALK)
		_player.is_running = false

func physics_update(delta: float) -> void:
	if _player == null:
		return

	_player.move_on_plane(delta, Player.WALK_SPEED)

	if Input.is_action_just_pressed("magic"):
		_player.cast_magic()

	if _player.consume_run_request():
		_machine.change_state(&"Run")
		return

	if Input.is_action_just_pressed("jump"):
		var mount: Mount = _player.find_mount()
		if mount != null:
			_player.riding_mount = mount
			_machine.change_state(&"Mount")
			return
		_player.start_jump()
		_machine.change_state(&"Jump")
		return

	if Input.is_action_just_pressed("attack"):
		if _player.is_holding_back():
			_machine.change_state(&"Block")
		elif _player.can_start_grab():
			_machine.change_state(&"Grab")
		else:
			_machine.change_state(&"Attack")
		return

	if _player.get_input_direction().length_squared() < 0.01:
		_machine.change_state(&"Idle")
