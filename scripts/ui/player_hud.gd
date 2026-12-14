class_name PlayerHUD
extends Control
## Полоска здоровья и три ячейки маны.
##
## Рисуется кодом, без картинок: прямоугольники в цветах GameConfig.
## HUD только слушает сигналы Player, поэтому не знает про бой.

@export var player_path: NodePath

var _health: int = 100
var _max_health: int = 100
var _mana: int = 0
var _max_mana: int = 3

func _ready() -> void:
	var player: Player = get_node_or_null(player_path) as Player
	if player == null:
		return

	# Начальные значения берём напрямую: сигналы уже могли пройти раньше.
	_health = player.health
	_max_health = Player.MAX_HEALTH
	_mana = player.mana_levels
	_max_mana = Player.MAX_MANA_LEVELS

	player.health_changed.connect(_on_health_changed)
	player.mana_changed.connect(_on_mana_changed)
	queue_redraw()

func _on_health_changed(current: int, maximum: int) -> void:
	_health = current
	_max_health = maximum
	queue_redraw()

func _on_mana_changed(level: int, maximum: int) -> void:
	_mana = level
	_max_mana = maximum
	queue_redraw()

func _draw() -> void:
	# Полоска здоровья.
	draw_rect(Rect2(0.0, 0.0, 70.0, 7.0), Color(0.03, 0.02, 0.06, 0.75))
	draw_rect(Rect2(1.0, 1.0, 68.0, 5.0), Color(0.35, 0.1, 0.1, 0.85))
	var ratio: float = clampf(
		float(_health) / float(maxi(_max_health, 1)),
		0.0,
		1.0
	)
	draw_rect(Rect2(1.0, 1.0, 68.0 * ratio, 5.0), GameConfig.COLOR_HEALTH)

	# Ячейки маны: заполнены ровно на текущий заряд.
	for index: int in _max_mana:
		var filled: bool = index < _mana
		var color: Color = GameConfig.COLOR_MANA if filled \
			else Color(0.12, 0.13, 0.22, 0.8)
		var rect: Rect2 = Rect2(float(index) * 12.0, 12.0, 9.0, 9.0)
		draw_rect(rect, color)
		draw_rect(rect, Color(1.0, 1.0, 1.0, 0.35), false, 1.0)
