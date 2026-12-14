extends State
## Mount — езда на ящере.
##
## Скорость выше обычной, A — огненный выдох, B — спрыгнуть.
## Сильный удар сбивает наездника (это делает Player.receive_hit).

const RIDE_SPEED: float = 150.0
const FIRE_COOLDOWN: float = 0.45
## Пауза, чтобы нажатие, которое посадило на маунта, не считалось спрыгиванием.
const INPUT_GUARD: float = 0.25

var _player: Player
var _machine: StateMachine
var _cooldown: float = 0.0
var _guard: float = INPUT_GUARD

func enter(_previous: State) -> void:
	_player = actor as Player
	_machine = machine as StateMachine
	_cooldown = 0.0
	_guard = INPUT_GUARD
	if _player == null:
		return
	_player.set_pose(Player.Pose.RIDE)
	if _player.riding_mount != null:
		_player.riding_mount.mount(_player)

func exit() -> void:
	if _player != null and _player.riding_mount != null:
		_player.riding_mount.dismount()
		_player.riding_mount = null

func physics_update(delta: float) -> void:
	if _player == null:
		return

	_player.move_on_plane(delta, RIDE_SPEED)
	_cooldown = maxf(_cooldown - delta, 0.0)
	_guard = maxf(_guard - delta, 0.0)

	if Input.is_action_just_pressed("magic"):
		_player.cast_magic()

	if Input.is_action_just_pressed("attack") and _cooldown <= 0.0:
		_player.spit_fire()
		_cooldown = FIRE_COOLDOWN

	if Input.is_action_just_pressed("jump") and _guard <= 0.0:
		# Спрыгнуть: ящер на время оглушается.
		if _player.riding_mount != null:
			_player.riding_mount.dismount()
		_player.riding_mount = null
		_machine.change_state(&"Idle")
