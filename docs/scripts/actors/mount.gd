class_name Mount
extends Node2D
## Ездовой ящер-дракончик (Этап 4).
##
## Стоит на уровне, ждёт игрока. Пока на нём едут, следует за игроком
## и рисуется под ним. От сильного удара наездник слетает, а ящер
## на время оглушается и снова доступен.

const MOUNT_RANGE: float = 28.0
const STUN_TIME: float = 1.0

var ridden: bool = false
var facing: int = 1

var _player: Node2D
var _time: float = 0.0
var _stun_timer: float = 0.0

func _ready() -> void:
	add_to_group("mount")
	_player = get_tree().get_first_node_in_group("player") as Node2D

func _process(delta: float) -> void:
	_time += delta
	_stun_timer = maxf(_stun_timer - delta, 0.0)

	if ridden and _player != null and is_instance_valid(_player):
		global_position = _player.global_position
		facing = int(_player.get(&"facing"))

	queue_redraw()

## Можно ли сесть на ящера.
func can_mount(player: Node2D) -> bool:
	if ridden or _stun_timer > 0.0 or player == null:
		return false
	return absf(player.global_position.x - global_position.x) <= MOUNT_RANGE \
		and absf(player.global_position.y - global_position.y) <= GameConfig.Z_TOLERANCE

func mount(player: Node2D) -> void:
	ridden = true
	_player = player
	global_position = player.global_position

func dismount() -> void:
	ridden = false
	_stun_timer = STUN_TIME

func _draw() -> void:
	# Тень на земле.
	draw_set_transform(Vector2(0.0, -1.0), 0.0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, 14.0, Color(0.0, 0.0, 0.0, 0.5))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var bob: float = sin(_time * 5.0) * 1.5
	var breath: float = 1.0 + sin(_time * 5.0) * 0.03

	# Тело.
	draw_set_transform(Vector2(0.0, -11.0 + bob), 0.0, Vector2(1.0, 0.55))
	draw_circle(Vector2.ZERO, 14.0 * breath, Color("#4a7a3a"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Хвост.
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-10.0, -14.0 + bob),
			Vector2(-22.0, -7.0 + bob),
			Vector2(-9.0, -6.0 + bob),
		]),
		Color("#3c6630")
	)

	# Лапы.
	draw_rect(Rect2(-8.0, -5.0, 4.0, 5.0), Color("#2f4f28"))
	draw_rect(Rect2(4.0, -5.0, 4.0, 5.0), Color("#2f4f28"))

	# Шея, голова и глаз — разворачиваются по направлению взгляда.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(float(facing), 1.0))
	draw_rect(Rect2(7.0, -26.0 + bob, 5.0, 14.0), Color("#4a7a3a"))
	draw_circle(Vector2(12.0, -27.0 + bob), 5.5, Color("#5d8c46"))
	draw_circle(Vector2(14.0, -28.0 + bob), 1.3, Color("#f0d34a"))
	# Гребень на спине.
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-4.0, -19.0 + bob),
			Vector2(0.0, -26.0 + bob),
			Vector2(4.0, -19.0 + bob),
		]),
		Color("#8ad06a")
	)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Оглушение: ящер «трясётся».
	if _stun_timer > 0.0:
		draw_circle(Vector2(0.0, -46.0), 2.0, Color("#f0d34a"))
		draw_circle(Vector2(-6.0, -50.0), 1.5, Color("#f0d34a"))
		draw_circle(Vector2(6.0, -50.0), 1.5, Color("#f0d34a"))
