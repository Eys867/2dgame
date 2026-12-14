extends State
## Block — защита: держать Атаку (A) и направление «назад».
## Блок гасит 75% урона и не даёт сбить с ног.

var _player: Player
var _machine: StateMachine

func enter(_previous: State) -> void:
	_player = actor as Player
	_machine = machine as StateMachine
	if _player == null:
		return
	_player.is_blocking = true
	_player.is_running = false
	_player.set_pose(Player.Pose.BLOCK)
	_player.show_shield(true)

func exit() -> void:
	if _player != null:
		_player.is_blocking = false
		_player.show_shield(false)

func physics_update(_delta: float) -> void:
	if _player == null:
		return

	# Стойка держится, пока зажаты Атака и «назад».
	if not Input.is_action_pressed("attack") or not _player.is_holding_back():
		_machine.change_state(&"Idle")
