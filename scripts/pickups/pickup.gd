class_name Pickup
extends Node2D
## Лут: синяя склянка маны или мясо (лечение).
##
## Подбирается просто сближением (проверка расстояния и глубины), без физики:
## на телефоне это надёжнее, чем точное попадание пальцем.
## Тянется к игроку при подборе и исчезает.

enum Kind { MANA, MEAT }

const COLLECT_RADIUS_X: float = 15.0
const COLLECT_RADIUS_Z: float = 15.0
const MEAT_HEAL: int = 25

const MANA_ART: PackedStringArray = [
	"..BBBB..",
	".BBBBBB.",
	".BBBBBB.",
	"..BBBB..",
	"..BBBB..",
	"..BBBB..",
	"..BBBB..",
	"..BBBB..",
	"..BLLB..",
	"..BLLB..",
	"...BB...",
	"........",
]

const MEAT_ART: PackedStringArray = [
	"..MMMM....",
	".MMMMMM...",
	".MMWMMM...",
	"..MMMM....",
	"...MM.....",
	"...MM.....",
	"....M.....",
	"..........",
]

const MANA_PALETTE: Dictionary = {
	"B": Color("#2f5fd0"),
	"L": Color("#9dc0ff"),
}

const MEAT_PALETTE: Dictionary = {
	"M": Color("#b2603c"),
	"W": Color("#f0e6d2"),
}

@export var kind: Kind = Kind.MANA

var _time: float = 0.0
var _collected: bool = false

@onready var sprite: Sprite2D = $Sprite
@onready var shadow: Sprite2D = $Shadow

func configure(p_kind: int) -> void:
	kind = Kind.MANA if p_kind == 0 else Kind.MEAT

func _ready() -> void:
	add_to_group("pickup")

	match kind:
		Kind.MEAT:
			sprite.texture = PixelFactory.from_ascii(MEAT_ART, MEAT_PALETTE)
		_:
			sprite.texture = PixelFactory.from_ascii(MANA_ART, MANA_PALETTE)

	sprite.scale = Vector2(1.5, 1.5)
	sprite.position.y = -9.0
	shadow.texture = PixelFactory.soft_ellipse(16, 6, Color(0.0, 0.0, 0.0, 0.6))
	shadow.position.y = -1.0

func _process(delta: float) -> void:
	_time += delta
	# Лёгкое покачивание, чтобы лут было видно на земле.
	sprite.position.y = -9.0 + sin(_time * 4.0) * 1.5

	if _collected:
		return

	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	if absf(player.global_position.x - global_position.x) > COLLECT_RADIUS_X:
		return
	if absf(player.global_position.y - global_position.y) > COLLECT_RADIUS_Z:
		return
	_collect(player)

func _collect(player: Node2D) -> void:
	_collected = true
	if kind == Kind.MANA:
		if player.has_method("add_mana"):
			player.call("add_mana", 1)
	else:
		if player.has_method("heal"):
			player.call("heal", MEAT_HEAL)

	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector2(0.2, 0.2), 0.18)
	tween.tween_property(self, "modulate:a", 0.0, 0.18)
	tween.chain().tween_callback(queue_free)
