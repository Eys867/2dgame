extends Camera2D
## Камера belt-scroller'а.
##
## Следит только по X, а Y держит фиксированным: в 2.5D глубина не должна
## «катать» экран. На Этапе 4 сюда добавится блокировка (Lock) на аренах.

@export var target_path: NodePath
@export var fixed_y: float = 150.0
@export var smoothing: float = 8.0

var _target: Node2D
var _locked: bool = false

func _ready() -> void:
	_target = get_node_or_null(target_path) as Node2D
	global_position.y = fixed_y

func _process(delta: float) -> void:
	if _target == null:
		return

	# Экспоненциальное сглаживание, не зависит от FPS.
	var weight: float = 1.0 - exp(-smoothing * delta)
	global_position.x = lerpf(global_position.x, _target.global_position.x, weight)
	global_position.y = fixed_y

## Блокировка камеры на арене волны: камера едет за игроком,
## но не выходит за пределы арены.
func lock_arena(center: float, half_width: float) -> void:
	_locked = true
	limit_left = int(maxf(center - half_width, 0.0))
	limit_right = int(minf(center + half_width, GameConfig.LEVEL_LENGTH))

## Отпускает камеру на весь уровень.
func unlock() -> void:
	_locked = false
	limit_left = 0
	limit_right = int(GameConfig.LEVEL_LENGTH)

func is_locked() -> bool:
	return _locked
