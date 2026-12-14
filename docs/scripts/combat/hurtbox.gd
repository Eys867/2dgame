class_name Hurtbox
extends Area2D
## Зона получения урона (Hurtbox).
##
## Стоит на физическом слое Hurtbox и только принимает попадания:
## сама ничего не ищет (monitoring = false), но её видно чужим Hitbox.
## Все решения об уроне принимает владелец (игрок/враг), который слушает
## сигнал damaged.

signal damaged(hit: HitData)

## Корневой узел владельца. Именно его global_position.y — это глубина Z.
@export var actor: Node2D

func _ready() -> void:
	monitoring = false
	monitorable = true
	if actor == null:
		actor = get_parent() as Node2D

## Глубина владельца (не центра Hurtbox: у него есть смещение по высоте).
func get_depth_y() -> float:
	return actor.global_position.y if actor != null else global_position.y

func receive_hit(hit: HitData) -> void:
	damaged.emit(hit)
