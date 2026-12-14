class_name FireBreath
extends Node2D
## Огненный выдох маунта: летящая зона удара.
##
## Hitbox включён всё время полёта и ранит каждую цель один раз.

const SPEED: float = 190.0
const LIFETIME: float = 0.55
const DAMAGE: int = 10

var direction: int = 1

var _life: float = 0.0
var _time: float = 0.0

@onready var hitbox: Hitbox = $Hitbox

func _ready() -> void:
	hitbox.damage = DAMAGE
	hitbox.knockback = 35.0
	hitbox.hit_stun = 0.2
	hitbox.knockdown = false
	hitbox.depth_tolerance = GameConfig.Z_TOLERANCE
	hitbox.attacker = self
	hitbox.activate()

func _process(delta: float) -> void:
	_time += delta
	_life += delta
	position.x += float(direction) * SPEED * delta
	queue_redraw()
	if _life >= LIFETIME:
		queue_free()

func _draw() -> void:
	var flip: float = float(direction)
	var wobble: float = sin(_time * 28.0) * 2.0

	# Три языка пламени разного размера.
	draw_circle(Vector2(-6.0 * flip, -16.0 + wobble), 5.0, Color("#e05a1e"))
	draw_circle(Vector2(0.0, -18.0), 6.0, Color("#f2a03c"))
	draw_circle(Vector2(7.0 * flip, -16.0 - wobble), 4.0, Color("#ffe28a"))
	# Искры.
	draw_rect(Rect2(-10.0 * flip, -22.0 - wobble, 2.0, 2.0), Color("#ffe28a"))
	draw_rect(Rect2(4.0 * flip, -26.0 + wobble, 2.0, 2.0), Color("#f2a03c"))
