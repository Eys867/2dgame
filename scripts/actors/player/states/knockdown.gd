extends State
## Knockdown — падение после тяжёлого удара. Затем подъём или возрождение.

var _player: Player
var _machine: StateMachine
var _timer: float = 0.0

func enter(_previous: State) -> void:
	_player = actor as Player
	_machine = machine as StateMachine
	_timer = 0.0
	if _player != null:
		_player.set_pose(Player.Pose.KNOCKDOWN)

func exit() -> void:
	if _player != null:
		_player.set_pose(Player.Pose.IDLE)

func physics_update(delta: float) -> void:
	if _player == null:
		return
	_timer += delta
	if _timer >= Player.KNOCKDOWN_TIME:
		_player.revive_if_dead()
		_machine.change_state(&"Idle")
