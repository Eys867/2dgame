extends State
## Attack — ветка удара: замах, активные кадры с Hitbox, восстановление.
## Право на атаку берётся у AttackCoordinator и всегда освобождается в exit.

enum Phase { WINDUP, ACTIVE, RECOVER }

var _enemy: Enemy
var _machine: StateMachine
var _phase: Phase = Phase.WINDUP
var _timer: float = 0.0

func enter(_previous: State) -> void:
	_enemy = actor as Enemy
	_machine = machine as StateMachine
	_phase = Phase.WINDUP
	_timer = 0.0
	if _enemy != null:
		_enemy.update_facing()
		_enemy.set_attack_phase(Enemy.AttackPhase.WINDUP)
		_enemy.show_slash(false)

func exit() -> void:
	if _enemy != null:
		_enemy.end_attack()
	AttackCoordinator.release(_enemy)
	if _enemy != null:
		_enemy.start_attack_cooldown()

func physics_update(delta: float) -> void:
	if _enemy == null or not _enemy.is_alive():
		return

	_timer += delta

	match _phase:
		Phase.WINDUP:
			if _timer >= float(_enemy.profile_value("windup")):
				_phase = Phase.ACTIVE
				_timer = 0.0
				_enemy.set_attack_phase(Enemy.AttackPhase.ACTIVE)
				_enemy.begin_attack()
				_enemy.show_slash(true)
		Phase.ACTIVE:
			if _timer >= float(_enemy.profile_value("active")):
				_phase = Phase.RECOVER
				_timer = 0.0
				_enemy.set_attack_phase(Enemy.AttackPhase.RECOVER)
				_enemy.end_attack()
		Phase.RECOVER:
			if _timer >= float(_enemy.profile_value("recover")):
				_machine.change_state(&"Chase")
