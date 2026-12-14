class_name Enemy
extends CharacterBody2D
## Базовый враг (Этап 4).
##
## Один скрипт и одна сцена на два типа: скелет-мечник (быстрый, лёгкий)
## и рыцарь с дубиной (медленный, тяжёлый, сбивает с ног).
##
## ИИ: подходит по дуге со своей стороны (фланг), выдерживает дистанцию,
## если атаковать сейчас нельзя, и бьёт только по разрешению
## AttackCoordinator — враги атакуют по очереди.

signal died(enemy: Enemy)

enum EnemyType { SKELETON, KNIGHT }

const FLANK_DISTANCE: float = 70.0
const DEATH_FADE: float = 0.45
const LOOT_SCENE: String = "res://scenes/pickups/pickup.tscn"

const PROFILES: Dictionary = {
	EnemyType.SKELETON: {
		"health": 30,
		"speed": 66.0,
		"depth_factor": 0.6,
		"attack_range": 26.0,
		"damage": 8,
		"knockback": 50.0,
		"windup": 0.3,
		"active": 0.1,
		"recover": 0.45,
		"cooldown": 1.0,
		"knockdown": false,
		"scale": 2.0,
		"mana_drops": 1,
		"meat_chance": 0.25,
	},
	EnemyType.KNIGHT: {
		"health": 70,
		"speed": 40.0,
		"depth_factor": 0.5,
		"attack_range": 32.0,
		"damage": 14,
		"knockback": 95.0,
		"windup": 0.5,
		"active": 0.12,
		"recover": 0.6,
		"cooldown": 1.6,
		"knockdown": true,
		"scale": 2.2,
		"mana_drops": 2,
		"meat_chance": 0.45,
	},
}

const SKELETON_PALETTE: Dictionary = {
	"B": Color("#e6e0cd"),  # кости
	"D": Color("#2a2733"),  # глазницы
}

const SKELETON_ART: PackedStringArray = [
	"....BBBB....",
	"...BBBBBB...",
	"...BDDDBB...",
	"...BDDBBB...",
	"...BBBBBB...",
	"....BBBB....",
	"...BBBBBB...",
	"..BBBBBBBB..",
	"..BDBDBDBB..",
	"..BBBBBBBB..",
	"..BDBDBDBB..",
	"...BBBBBB...",
	"...BBBBBB...",
	"....B..B....",
	"....B..B....",
	"....B..B....",
	"....B..B....",
	"...BB..BB...",
	"...BB..BB...",
	"..BBB..BBB..",
]

const KNIGHT_PALETTE: Dictionary = {
	"D": Color("#2f2b3d"),  # броня
	"G": Color("#c9a227"),  # забрало
	"C": Color("#7d2230"),  # плащ
	"B": Color("#8a8698"),  # блик металла
}

const KNIGHT_ART: PackedStringArray = [
	"..DDDDDDDDDD..",
	".DDDDDDDDDDDD.",
	".DDGGGGGGGGDD.",
	".DDGGGGGGGGDD.",
	".DDDDDDDDDDDD.",
	"..DDDCCCCDDD..",
	".DDDDCCCCDDDD.",
	"DDDDDCCCCDDDDD",
	"DDBDDCCCCDDBDD",
	"DDDDDCCCCDDDDD",
	"..DDDCCCCDDD..",
	"..DDDCCCCDDD..",
	"...DDCCCCDD...",
	"...DDCCCCDD...",
	"...DDCCCCDD...",
	"...DD.CC.DD...",
	"...DD.CC.DD...",
	"..DDD.CC.DDD..",
	"..DDD....DDD..",
	".DDDD....DDDD.",
]

## Тип задаётся до добавления в дерево (из спавнера волн).
@export var enemy_type: EnemyType = EnemyType.SKELETON

@onready var body: Sprite2D = $Body
@onready var shadow: Sprite2D = $Shadow
@onready var slash: Sprite2D = $Slash
@onready var hitboxes: Node2D = $Hitboxes
@onready var attack_hitbox: Hitbox = $Hitboxes/Attack
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var machine: StateMachine = $StateMachine

var health: int = 30
var max_health: int = 30
var facing: int = -1
var target: Node2D
var preferred_side: int = 1
var depth_offset: float = 0.0
var next_attack_time: float = 0.0

var _alive: bool = true
var _profile: Dictionary = {}
var _health_multiplier: float = 1.0
var _flash_timer: float = 0.0
var _slash_visible: bool = false
var _sprite_scale: float = 2.0
var _body_texture: Texture2D
var _stun_timer: float = 0.0

func configure(type: EnemyType, health_multiplier: float = 1.0) -> void:
	enemy_type = type
	_health_multiplier = maxf(health_multiplier, 1.0)

func _ready() -> void:
	add_to_group("enemy")
	add_to_group("grabbable")

	_profile = PROFILES[enemy_type]
	max_health = int(float(_profile["health"]) * _health_multiplier)
	health = max_health
	_sprite_scale = float(_profile["scale"])
	if _health_multiplier >= 3.0:
		_sprite_scale *= 1.25  # мини-босс крупнее обычного рыцаря

	_body_texture = PixelFactory.from_ascii(
		SKELETON_ART if enemy_type == EnemyType.SKELETON else KNIGHT_ART,
		SKELETON_PALETTE if enemy_type == EnemyType.SKELETON else KNIGHT_PALETTE
	)
	body.texture = _body_texture
	body.scale = Vector2(_sprite_scale, _sprite_scale)

	shadow.texture = PixelFactory.soft_ellipse(30, 10, Color(0.0, 0.0, 0.0, 0.8))
	shadow.position.y = -2.0
	slash.texture = PixelFactory.slash_arc(34, 20, Color("#ffe9c2"))

	attack_hitbox.attacker = self
	attack_hitbox.deactivate()
	hurtbox.actor = self
	hurtbox.damaged.connect(_on_hurtbox_damaged)

	# Своя сторона обхода и своя линия по глубине: враги не слипаются в кучу.
	preferred_side = 1 if randf() > 0.5 else -1
	depth_offset = randf_range(-18.0, 18.0)

	target = get_tree().get_first_node_in_group("player") as Node2D
	_update_visuals()

func _physics_process(delta: float) -> void:
	_flash_timer = maxf(_flash_timer - delta, 0.0)
	machine.physics_update(delta)
	_update_visuals()

# --- API для состояний и спавнера ---

func is_alive() -> bool:
	return _alive

func profile_value(key: String) -> Variant:
	return _profile.get(key, 0.0)

func attack_range() -> float:
	return float(_profile["attack_range"])

## Можно ли начинать новую атаку (после своей паузы).
func can_attack() -> bool:
	return Time.get_ticks_msec() / 1000.0 >= next_attack_time

func start_attack_cooldown() -> void:
	next_attack_time = Time.get_ticks_msec() / 1000.0 + float(_profile["cooldown"])

## Стоит ли враг в зоне удара по X и по глубине.
func is_in_attack_position() -> bool:
	if target == null or not is_instance_valid(target):
		return false
	return absf(target.global_position.x - global_position.x) <= attack_range() \
		and absf(target.global_position.y - global_position.y) <= GameConfig.Z_TOLERANCE

func update_facing() -> void:
	if target == null or not is_instance_valid(target):
		return
	facing = 1 if target.global_position.x >= global_position.x else -1

## Подход по дуге со своей стороны: сначала обход, потом сближение.
func chase(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	update_facing()

	var dx: float = target.global_position.x - global_position.x
	var desired_x: float
	if absf(dx) > FLANK_DISTANCE:
		# Издалека идём не в лоб, а по своей стороне — эффект фланга.
		desired_x = target.global_position.x + float(preferred_side) * FLANK_DISTANCE
	else:
		desired_x = target.global_position.x + float(preferred_side) * attack_range() * 0.7

	var desired_y: float = target.global_position.y + depth_offset
	var speed: float = float(_profile["speed"])
	var depth_factor: float = float(_profile["depth_factor"])

	position.x = clampf(
		position.x + signf(desired_x - global_position.x) * speed * delta,
		16.0,
		GameConfig.LEVEL_LENGTH - 16.0
	)
	position.y = GameConfig.clamp_depth(
		position.y + signf(desired_y - global_position.y) * speed * depth_factor * delta
	)

## Держать дистанцию, пока право на атаку занято другим врагом.
func hold_distance(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	update_facing()
	var dx: float = global_position.x - target.global_position.x
	var speed: float = float(_profile["speed"])
	if absf(dx) < attack_range() * 1.9:
		position.x = clampf(
			position.x + signf(dx) * speed * 0.45 * delta,
			16.0,
			GameConfig.LEVEL_LENGTH - 16.0
		)
	# Небольшое покачивание по глубине, чтобы не стоять стеной.
	var sway: float = sin(Time.get_ticks_msec() / 1000.0 * 2.0 + float(get_instance_id() % 50)) * 10.0
	var desired_y: float = target.global_position.y + sway
	position.y = GameConfig.clamp_depth(
		position.y + signf(desired_y - position.y) * speed * 0.2 * delta
	)

# --- Бой ---

func begin_attack() -> void:
	var damage: int = int(_profile["damage"])
	var knockback: float = float(_profile["knockback"])
	var knockdown: bool = bool(_profile["knockdown"])
	attack_hitbox.damage = damage
	attack_hitbox.knockback = knockback
	attack_hitbox.hit_stun = 0.3
	attack_hitbox.knockdown = knockdown
	attack_hitbox.activate()

func end_attack() -> void:
	attack_hitbox.deactivate()
	show_slash(false)

func show_slash(value: bool) -> void:
	_slash_visible = value
	slash.visible = value

func _on_hurtbox_damaged(hit: HitData) -> void:
	receive_hit(hit)

func receive_hit(hit: HitData) -> void:
	if not _alive:
		return

	health = maxi(health - hit.damage, 0)
	_flash_timer = 0.18
	# Отлетаем от того, кто ударил.
	var direction: int = 1
	if hit.source != null and is_instance_valid(hit.source):
		direction = 1 if global_position.x >= hit.source.global_position.x else -1
	position.x = clampf(
		position.x + float(direction) * hit.knockback * 0.35,
		16.0,
		GameConfig.LEVEL_LENGTH - 16.0
	)

	if health <= 0:
		_die()
	elif hit.knockdown or enemy_type == EnemyType.KNIGHT and hit.damage >= 16:
		machine.change_state(&"Knockdown")
	else:
		machine.change_state(&"Hurt")

func _die() -> void:
	if not _alive:
		return
	_alive = false
	remove_from_group("enemy")
	remove_from_group("grabbable")
	AttackCoordinator.release(self)
	end_attack()
	_drop_loot()
	died.emit(self)

	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "modulate:a", 0.0, DEATH_FADE)
	tween.tween_property(body, "rotation", -1.6 * float(facing), DEATH_FADE)
	tween.chain().tween_callback(queue_free)

## Лут: синие склянки маны и мясо.
func _drop_loot() -> void:
	var scene: PackedScene = load(LOOT_SCENE)
	if scene == null:
		return

	var mana_drops: int = int(_profile["mana_drops"])
	for index: int in mana_drops:
		_spawn_pickup(scene, 0, Vector2(index * 9.0 - 4.0, 0.0))

	if randf() <= float(_profile["meat_chance"]):
		_spawn_pickup(scene, 1, Vector2(-7.0, 0.0))

func _spawn_pickup(scene: PackedScene, kind: int, offset: Vector2) -> void:
	var parent: Node = get_parent()
	if parent == null:
		return
	var pickup: Pickup = scene.instantiate() as Pickup
	pickup.configure(kind)
	pickup.position = global_position + offset
	parent.call_deferred("add_child", pickup)

## Контракт захвата — одинаковый у всех целей.
func can_be_grabbed() -> bool:
	return _alive and not _is_attacking() and machine.get_state_name() != "Knockdown"

func on_grabbed(by: Node2D) -> void:
	if not _alive:
		return
	update_facing()
	var facing_of_holder: int = int(by.get(&"facing")) if by != null else 1
	global_position = by.global_position + Vector2(float(facing_of_holder) * 14.0, 0.0)

func on_thrown(direction: int) -> void:
	if not _alive:
		return
	health = maxi(health - 18, 0)
	_flash_timer = 0.2
	position.x = clampf(
		position.x + float(direction) * 40.0,
		16.0,
		GameConfig.LEVEL_LENGTH - 16.0
	)
	if health <= 0:
		_die()
	else:
		machine.change_state(&"Knockdown")

func _is_attacking() -> bool:
	return machine.get_state_name() == "Attack"

# --- Отрисовка ---

func _update_visuals() -> void:
	if _body_texture == null:
		return

	var is_knocked: bool = machine.get_state_name() == "Knockdown"
	var texture_height: float = _body_texture.get_height() * _sprite_scale
	body.rotation = -1.35 if is_knocked else 0.0
	body.position = Vector2(
		0.0,
		-texture_height * 0.5 + (8.0 if is_knocked else 0.0)
	)
	body.flip_h = facing < 0
	body.modulate = Color(1.0, 0.45, 0.45) if _flash_timer > 0.0 else Color.WHITE

	hitboxes.scale = Vector2(float(facing), 1.0)
	slash.visible = _slash_visible
	slash.flip_h = facing < 0
	slash.position = Vector2(float(facing) * 16.0, -16.0)
