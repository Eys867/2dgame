extends State
## Chase — подход к игроку.
##
## Если враг в зоне удара и получил право на атаку — бьёт.
## Если право занято (бьют двое других) — держит дистанцию.

var _enemy: Enemy
var _machine: StateMachine

func enter(_previous: State) -> void:
	_enemy = actor as Enemy
	_machine = machine as StateMachine

func physics_update(delta: float) -> void:
	if _enemy == null or not _enemy.is_alive():
		return

	if _enemy.is_in_attack_position():
		if _enemy.can_attack() and AttackCoordinator.request(_enemy):
			_machine.change_state(&"Attack")
			return
		_enemy.hold_distance(delta)
	else:
		_enemy.chase(delta)
