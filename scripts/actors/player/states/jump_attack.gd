extends State
## JumpAttack — удар в прыжке (Прыжок + Атака).
## Зона удара включена, пока герой в воздухе; при приземлении — выход в Idle.

var _player: Player
var _machine: StateMachine

func enter(_previous: State) -> void:
	_player = actor as Player
	_machine = machine as StateMachine
	if _player == null:
		return
	_player.set_pose(Player.Pose.ATTACK)
	_player.set_attack_phase(Player.AttackPhase.ACTIVE)
	_player.show_slash(true)
	_player.enable_attack_hitbox(12, 80.0, 0.35, true)

func exit() -> void:
	if _player != null:
		_player.disable_attack_hitbox()
		_player.show_slash(false)

func physics_update(delta: float) -> void:
	if _player == null:
		return

	_player.move_on_plane(delta, Player.WALK_SPEED * Player.AIR_CONTROL)

	if _player.is_on_ground():
		_player.disable_attack_hitbox()
		_player.show_slash(false)
		_machine.change_state(&"Idle")
