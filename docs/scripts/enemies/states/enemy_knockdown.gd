extends State
## Knockdown — падение и подъём.

const DOWN_TIME: float = 0.85

var _enemy: Enemy
var _machine: StateMachine
var _timer: float = 0.0

func enter(_previous: State) -> void:
	_enemy = actor as Enemy
	_machine = machine as StateMachine
	_timer = 0.0

func physics_update(delta: float) -> void:
	if _enemy == null or not _enemy.is_alive():
		return
	_timer += delta
	if _timer >= DOWN_TIME:
		_machine.change_state(&"Chase")
