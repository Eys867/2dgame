extends State
## Idle — короткая пауза после появления врага, затем погоня.

var _enemy: Enemy
var _machine: StateMachine
var _delay: float

func enter(_previous: State) -> void:
	_enemy = actor as Enemy
	_machine = machine as StateMachine
	_delay = randf_range(0.15, 0.6) + float(_enemy.get_instance_id() % 20) * 0.01

func physics_update(delta: float) -> void:
	_delay -= delta
	if _delay <= 0.0:
		_machine.change_state(&"Chase")
