class_name HitData
extends RefCounted
## Данные одного попадания. Передаётся от Hitbox к Hurtbox.
##
## Так все числа удара (урон, отброс, подброс) живут в одном объекте,
## и получатель урона не зависит от того, кто именно бьёт.

var damage: int
var knockback: float
var stun: float
var launch: float
var knockdown: bool
var source: Node2D

func _init(
	p_damage: int = 8,
	p_knockback: float = 30.0,
	p_stun: float = 0.2,
	p_launch: float = 0.0,
	p_knockdown: bool = false,
	p_source: Node2D = null
) -> void:
	damage = p_damage
	knockback = p_knockback
	stun = p_stun
	launch = p_launch
	knockdown = p_knockdown
	source = p_source
