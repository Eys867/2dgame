extends Node
## AttackCoordinator (autoload) — очередь атак врагов.
##
## Чтобы толпа не душила игрока одновременно, атаковать разрешено
## не более MAX_ATTACKERS врагам сразу. Остальные держат дистанцию
## и ждут своей очереди.

const MAX_ATTACKERS: int = 2

var _tokens: Array[Node] = []

## Просит разрешение на атаку. Повторный запрос того же врага — true.
func request(enemy: Node) -> bool:
	_clean()
	if _tokens.has(enemy):
		return true
	if _tokens.size() >= MAX_ATTACKERS:
		return false
	_tokens.append(enemy)
	return true

func release(enemy: Node) -> void:
	_tokens.erase(enemy)

func is_full() -> bool:
	_clean()
	return _tokens.size() >= MAX_ATTACKERS

func _clean() -> void:
	for enemy: Node in _tokens.duplicate():
		if enemy == null or not is_instance_valid(enemy):
			_tokens.erase(enemy)
