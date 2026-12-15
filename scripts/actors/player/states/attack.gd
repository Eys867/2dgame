extends State
## Attack — комбо из трёх ударов.
##
## Третий удар тяжелее и сбивает с ног (завершающий отбрасывающий удар).
## Нажатие во время удара запоминается (буфер) и сразу запускает следующий.

enum Phase { WINDUP, ACTIVE, RECOVER }

const COMBO_HITS: int = 3
const WINDUP: float = 0.09
const ACTIVE: float = 0.09
const RECOVER: float = 0.16
const MAX_QUEUE_PER_HIT: int = 1

var _player: Player
var _machine: StateMachine
var _hit_index: int = 0
var _phase: Phase = Phase.WINDUP
var _timer: float = 0.0
var _queued: bool = false
## Пауза, чтобы нажатие, которое открыло комбо, не считалось буфером.
var _input_guard: float = 0.0

func enter(_previous: State) -> void:
	_player = actor as Player
	_machine = machine as StateMachine
	if _player == null:
		return
	_hit_index = 0
	_input_guard = 0.08
	_start_hit()

func exit() -> void:
	if _player != null:
		_player.disable_attack_hitbox()
		_player.show_slash(false)

func physics_update(delta: float) -> void:
	if _player == null:
		return
	_timer += delta
	_input_guard = maxf(_input_guard - delta, 0.0)

	match _phase:
		Phase.WINDUP:
			_buffer_input()
			if _timer >= WINDUP:
				_begin_active()
		Phase.ACTIVE:
			# Буфер работает и в активной фазе: спам Атаки продолжает комбо.
			_buffer_input()
			if _timer >= ACTIVE:
				_end_active()
		Phase.RECOVER:
			_buffer_input()
			if _timer >= RECOVER:
				if _queued and _hit_index < COMBO_HITS - 1:
					_hit_index += 1
					_start_hit()
				else:
					_machine.change_state(&"Idle")

func _start_hit() -> void:
	_phase = Phase.WINDUP
	_timer = 0.0
	_queued = false
	_player.set_pose(Player.Pose.ATTACK)
	_player.set_attack_phase(Player.AttackPhase.WINDUP)
	_player.show_slash(false)
	_player.step_forward(3.0)

func _begin_active() -> void:
	_phase = Phase.ACTIVE
	_timer = 0.0
	_player.set_attack_phase(Player.AttackPhase.ACTIVE)
	_player.show_slash(true)
	# Удары 1-2 лёгкие, удар 3 — тяжёлый, с knockdown.
	if _hit_index < COMBO_HITS - 1:
		_player.enable_attack_hitbox(8, 30.0, 0.2, false)
	else:
		_player.enable_attack_hitbox(16, 110.0, 0.45, true)

func _end_active() -> void:
	_phase = Phase.RECOVER
	_timer = 0.0
	_player.set_attack_phase(Player.AttackPhase.RECOVER)
	_player.disable_attack_hitbox()
	_player.show_slash(false)

func _buffer_input() -> void:
	# Буфер: не больше одного запроса за удар (иначе комбо проскочит).
	if _input_guard > 0.0 or _queued or _hit_index >= COMBO_HITS - 1:
		return
	if Input.is_action_just_pressed("attack"):
		_queued = true
