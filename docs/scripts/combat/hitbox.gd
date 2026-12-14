class_name Hitbox
extends Area2D
## Зона удара (Hitbox).
##
## Включается только на активных кадрах анимации удара. Ищет Hurtbox,
## проверяет глубину Z и передаёт HitData. Один удар = одно попадание
## в каждую цель (список _hit_targets чистится при activate()).

signal hit_landed(hit: HitData, target: Hurtbox)

@export var damage: int = 8
@export var knockback: float = 30.0
@export var hit_stun: float = 0.2
@export var launch: float = 0.0
@export var knockdown: bool = false
## Погрешность по глубине: удар проходит только если |Z_атакующий - Z_цель| <= этого.
@export var depth_tolerance: float = 12.0
@export var attacker: Node2D

var _active: bool = false
var _hit_targets: Array[Hurtbox] = []

func _ready() -> void:
	monitoring = false
	area_entered.connect(_on_area_entered)

## monitoring меняется через set_deferred: включать/выключать зону прямо
## внутри физического коллбека запрещено движком.
func activate() -> void:
	_hit_targets.clear()
	_active = true
	set_deferred(&"monitoring", true)
	# Цель могла уже стоять внутри зоны — проверяем пересечения вручную.
	call_deferred(&"_scan_overlaps")

func deactivate() -> void:
	_active = false
	set_deferred(&"monitoring", false)
	_hit_targets.clear()

func _scan_overlaps() -> void:
	if not _active:
		return
	for area: Area2D in get_overlapping_areas():
		_on_area_entered(area)

func _on_area_entered(area: Area2D) -> void:
	if not _active:
		return

	var target: Hurtbox = area as Hurtbox
	if target == null or _hit_targets.has(target):
		return

	# Главная проверка 2.5D: по глубине, а не только по экранному прямоугольнику.
	var attacker_depth: float = attacker.global_position.y if attacker != null else global_position.y
	if absf(target.get_depth_y() - attacker_depth) > depth_tolerance:
		return

	_hit_targets.append(target)
	var hit: HitData = HitData.new(damage, knockback, hit_stun, launch, knockdown, attacker)
	target.receive_hit(hit)
	hit_landed.emit(hit, target)
