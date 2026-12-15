extends State
## RunAttack — удар с разбега (бег + Атака).
## Герой проезжает вперёд с включённой зоной удара и сбивает врагов с ног.

const DASH_TIME: float = 0.24
const DASH_SPEED_MULTIPLIER: float = 1.15

var _player: Player
var _machine: StateMachine
var _timer: float = 0.0

func enter(_previous: State) -> void:
	_player = actor as Player
	_machine = machine as StateMachine
	if _player == null:
		return
	_timer = 0.0
	_player.set_pose(Player.Pose.ATTACK)
	_player.set_attack_phase(Player.AttackPhase.ACTIVE)
	_player.show_slash(true)
	_player.enable_attack_hitbox(14, 130.0, 0.5, true)

func exit() -> void:
	if _player != null:
		_player.disable_attack_hitbox()
		_player.show_slash(false)

func physics_update(delta: float) -> void:
	if _player == null:
		return
	_timer += delta

	_player.push_forward(delta, Player.RUN_SPEED * DASH_SPEED_MULTIPLIER)

	# Перед концом рывка гасим зону удара, чтобы не била после остановки.
	if _timer >= DASH_TIME - 0.06:
		_player.set_attack_phase(Player.AttackPhase.RECOVER)
		_player.disable_attack_hitbox()
		_player.show_slash(false)

	if _timer >= DASH_TIME:
		_machine.change_state(&"Idle")
