class_name Enemy
extends CharacterBody2D
## Базовый враг (стиль нуар, многокадровая анимация).

signal died(enemy: Enemy)

enum EnemyType { SKELETON, KNIGHT }
enum AttackPhase { WINDUP, ACTIVE, RECOVER }

const FLANK_DISTANCE: float = 70.0
const DEATH_FADE: float = 0.45
const IDLE_FRAME_TIME: float = 0.45
const WALK_FRAME_TIME: float = 0.13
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
		"scale": 1.9,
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
		"scale": 2.0,
		"mana_drops": 2,
		"meat_chance": 0.45,
	},
}

# --- Скелет: нуар-головорез (18x20) ---
const SKELETON_PALETTE: Dictionary = {
	"B": Color("#d8d5c9"),  # кость
	"M": Color("#8a877e"),  # тень кости
	"D": Color("#09090d"),  # глазницы и глубокая тень
	"R": Color("#cfd6e6"),  # серебристый блик
	"C": Color("#1b1d26"),  # рваное пальто
	"E": Color("#b81d2a"),  # багровая искра в глазницах
	"W": Color("#eef2fa"),  # сталь клинка
}

const SKEL_IDLE_A: PackedStringArray = [
	"......BBBBBB......",
	".....RBBBBBBB.....",
	".....BBDDBBDB.....",
	".....BBDEDBDEB....",
	"......BBBBBB......",
	".......MMMM.......",
	"....CCCCCCCCCC....",
	"...RCCBBBBBBCCR...",
	"...CCBMDBBMBDCC...",
	"...CCBBBBBBBBCC...",
	"....CCBMDBMBCC....",
	"....CCCCCCCCCC....",
	".....CC....CC.....",
	".....BB....BB.....",
	".....MM....MM.....",
	".....BB....BB.....",
	"....BBB....BBB....",
	"...BBBB....BBBB...",
	"..................",
	"..................",
]

const SKEL_IDLE_B: PackedStringArray = [
	"..................",
	"......BBBBBB......",
	".....RBBBBBBB.....",
	".....BBDDBBDB.....",
	".....BBDEDBDEB....",
	"......BBBBBB......",
	".......MMMM.......",
	"....CCCCCCCCCC....",
	"...RCCBBBBBBCCR...",
	"...CCBMDBBMBDCC...",
	"...CCBBBBBBBBCC...",
	"....CCBMDBMBCC....",
	"....CCCCCCCCCC....",
	".....CC....CC.....",
	".....BB....BB.....",
	".....MM....MM.....",
	".....BB....BB.....",
	"....BBB....BBB....",
	"...BBBB....BBBB...",
	"..................",
]

const SKEL_WALK_0: PackedStringArray = [
	"......BBBBBB......",
	".....RBBBBBBB.....",
	".....BBDDBBDB.....",
	".....BBDEDBDEB....",
	"......BBBBBB......",
	".......MMMM.......",
	"....CCCCCCCCCC....",
	"...RCCBBBBBBCCR...",
	"..CCCBMDBBMBDCCC..",
	"...CCBBBBBBBBCC...",
	"....CCBMDBMBCC....",
	"....CCCCCCCCCC....",
	".....CC....CC.....",
	"....BB......BB....",
	"...MM........MM...",
	"...BB........BB...",
	"..BBB........BBB..",
	"..BBBB.......BBBB.",
	"..................",
	"..................",
]

const SKEL_WALK_1: PackedStringArray = [
	"..................",
	"......BBBBBB......",
	".....RBBBBBBB.....",
	".....BBDDBBDB.....",
	".....BBDEDBDEB....",
	"......BBBBBB......",
	".......MMMM.......",
	"....CCCCCCCCCC....",
	"...RCCBBBBBBCCR...",
	"...CCBMDBBMBDCC...",
	"...CCBBBBBBBBCC...",
	"....CCBMDBMBCC....",
	"....CCCCCCCCCC....",
	".....CC...CC......",
	".....BB...BB......",
	".....MM...MM......",
	".....BB...BB......",
	"....BBB...BBB.....",
	"...BBBB...BBBB....",
	"..................",
]

const SKEL_WALK_2: PackedStringArray = [
	"......BBBBBB......",
	".....RBBBBBBB.....",
	".....BBDDBBDB.....",
	".....BBDEDBDEB....",
	"......BBBBBB......",
	".......MMMM.......",
	"....CCCCCCCCCC....",
	"...RCCBBBBBBCCR...",
	"...CCBMDBBMBDCC...",
	"...CCBBBBBBBBCC...",
	"....CCBMDBMBCC....",
	"....CCCCCCCCCC....",
	".....CC...CC......",
	"....BB.....BB.....",
	"....MM.....MM.....",
	"....BB.....BB.....",
	"...BBB.....BBB....",
	"...BBBB....BBBB...",
	"..................",
	"..................",
]

const SKEL_WALK_3: PackedStringArray = SKEL_WALK_1

const SKEL_ATK_WINDUP: PackedStringArray = [
	"....BBBBBB........",
	"...RBBBBBBB.......",
	"...BBDDBBDB.......",
	"...BBDEDBDEB......",
	"....BBBBBB........",
	".....MMMM.........",
	".WWCCCCCCCCCC.....",
	"WWWCCBBBBBBCC.....",
	"W..CCBMDBBMBDC....",
	"...CCBBBBBBBBCC...",
	"....CCBMDBMBCC....",
	"....CCCCCCCCCC....",
	".....CC....CC.....",
	"....BB......BB....",
	"....MM......MM....",
	"...BBB......BBB...",
	"..BBBB......BBBB..",
	"..................",
	"..................",
	"..................",
]

const SKEL_ATK_ACTIVE: PackedStringArray = [
	".......BBBBBB.....",
	"......RBBBBBBB....",
	"......BBDDBBDB....",
	"......BBDEDBDEB...",
	".......BBBBBB.....",
	"........MMMM......",
	".....CCCCCCCCCC...",
	"...RCCBBBBBBWWWWWW",
	"...CCBMDBBMBWWWWWR",
	"...CCBBBBBBBBCC...",
	"....CCBMDBMBCC....",
	"....CCCCCCCCCC....",
	".....CC....CC.....",
	"....BB......BB....",
	"...MM........MM...",
	"...BB........BB...",
	"..BBB........BBB..",
	"..................",
	"..................",
	"..................",
]

const SKEL_ATK_RECOVER: PackedStringArray = [
	".......BBBBBB.....",
	"......RBBBBBBB....",
	"......BBDDBBDB....",
	"......BBDEDBDEB...",
	".......BBBBBB.....",
	"........MMMM......",
	".....CCCCCCCCCC...",
	"....CCBBBBBBCCR...",
	"...CCBMDBBMBDCWW..",
	"...CCBBBBBBBBCCWW.",
	"....CCBMDBMBCC..W.",
	"....CCCCCCCCCC....",
	".....CC....CC.....",
	".....BB....BB.....",
	".....MM....MM.....",
	"....BBB....BBB....",
	"...BBBB....BBBB...",
	"..................",
	"..................",
	"..................",
]

const SKEL_HURT: PackedStringArray = [
	"....BBBBBB........",
	"...RBBBBBBB.......",
	"...BBDDBBDB.......",
	"...BBDEDBDEB......",
	"....BBBBBB........",
	".....MMMM.........",
	"..CCCCCCCCCC......",
	".RCCBBBBBBCCR.....",
	"..CCBMDBBMBDCC....",
	"...CCBBBBBBBBCC...",
	"....CCBMDBMBCC....",
	".....CC....CC.....",
	".....BB....BB.....",
	"....MM......MM....",
	"...BBB......BBB...",
	"..BBBB......BBBB..",
	"..................",
	"..................",
	"..................",
	"..................",
]

const SKEL_KNOCKDOWN: PackedStringArray = [
	"..................",
	"..................",
	"..................",
	"..................",
	"..................",
	"..................",
	"..................",
	"..................",
	"..................",
	"..................",
	"..................",
	"..................",
	"...BBBBBB.........",
	"..RBBBBBBB........",
	"..BBDEDBDEBCCCCCCC",
	"...BBBBBBMMCCCCCCC",
	"....CCCCCCCCBBBBBB",
	".....CCCCCCCMMMBBB",
	"..................",
	"..................",
]

# --- Рыцарь: синдикатный громила (20x22) ---
const KNIGHT_PALETTE: Dictionary = {
	"D": Color("#0d0e14"),  # чёрная броня
	"C": Color("#1d202b"),  # тёмный металл
	"M": Color("#3a4052"),  # грани брони
	"R": Color("#d5dce8"),  # серебристый кант
	"G": Color("#e09f3e"),  # янтарный визор
	"T": Color("#8c1c28"),  # багровый плащ
	"K": Color("#060709"),  # сапоги
	"W": Color("#e8edf5"),  # сталь дубины/тесака
}

const KNIGHT_IDLE_A: PackedStringArray = [
	"....RRRRRRRRRR......",
	"...RDDDDDDDDDDR.....",
	"...DDGGGGGGGGDD.....",
	"...DDGGGGGGGGDD.....",
	"...DDDDDDDDDDDD.....",
	"..RRDDDTTTTDDDRR....",
	".CCDDDDTTTTDDDDCC...",
	"CCCDDDDDTTTDDDDCCC..",
	"CMMDDDDDTTTDDDDMMC..",
	"CCCDDDDDTTTDDDDCCC..",
	".CCDDDDTTTTDDDDCC...",
	"..DDDDDTTTTDDDDD....",
	"...DDDDTTTTDDDD.....",
	"...DDDDDDDDDDDD.....",
	"...DDDD....DDDD.....",
	"...CCCC....CCCC.....",
	"...DDDD....DDDD.....",
	"..KKKKK....KKKKK....",
	"..KKKKK....KKKKK....",
	"....................",
	"....................",
	"....................",
]

const KNIGHT_IDLE_B: PackedStringArray = [
	"....................",
	"....RRRRRRRRRR......",
	"...RDDDDDDDDDDR.....",
	"...DDGGGGGGGGDD.....",
	"...DDGGGGGGGGDD.....",
	"...DDDDDDDDDDDD.....",
	"..RRDDDTTTTDDDRR....",
	".CCDDDDTTTTDDDDCC...",
	"CCCDDDDDTTTDDDDCCC..",
	"CMMDDDDDTTTDDDDMMC..",
	"CCCDDDDDTTTDDDDCCC..",
	".CCDDDDTTTTDDDDCC...",
	"..DDDDDTTTTDDDDD....",
	"...DDDDTTTTDDDD.....",
	"...DDDDDDDDDDDD.....",
	"...DDDD....DDDD.....",
	"...CCCC....CCCC.....",
	"...DDDD....DDDD.....",
	"..KKKKK....KKKKK....",
	"..KKKKK....KKKKK....",
	"....................",
	"....................",
]

const KNIGHT_WALK_0: PackedStringArray = [
	"....RRRRRRRRRR......",
	"...RDDDDDDDDDDR.....",
	"...DDGGGGGGGGDD.....",
	"...DDGGGGGGGGDD.....",
	"...DDDDDDDDDDDD.....",
	"..RRDDDTTTTDDDRR....",
	".CCDDDDTTTTDDDDCC...",
	"CCCDDDDDTTTDDDDCCC..",
	"CMMDDDDDTTTDDDDMMC..",
	"CCCDDDDDTTTDDDDCCC..",
	".CCDDDDTTTTDDDDCC...",
	"..DDDDDTTTTDDDDD....",
	"...DDDDTTTTDDDD.....",
	"...DDDD....DDDD.....",
	"..CCCC......CCCC....",
	"..DDDD......DDDD....",
	".KKKKK......KKKKK...",
	".KKKKK......KKKKK...",
	"....................",
	"....................",
	"....................",
	"....................",
]

const KNIGHT_WALK_1: PackedStringArray = [
	"....................",
	"....RRRRRRRRRR......",
	"...RDDDDDDDDDDR.....",
	"...DDGGGGGGGGDD.....",
	"...DDGGGGGGGGDD.....",
	"...DDDDDDDDDDDD.....",
	"..RRDDDTTTTDDDRR....",
	".CCDDDDTTTTDDDDCC...",
	"CCCDDDDDTTTDDDDCCC..",
	"CMMDDDDDTTTDDDDMMC..",
	"CCCDDDDDTTTDDDDCCC..",
	".CCDDDDTTTTDDDDCC...",
	"..DDDDDTTTTDDDDD....",
	"...DDDDTTTTDDDD.....",
	"....DDDD..DDDD......",
	"....CCCC..CCCC......",
	"....DDDD..DDDD......",
	"...KKKKK..KKKKK.....",
	"...KKKKK..KKKKK.....",
	"....................",
	"....................",
	"....................",
]

const KNIGHT_WALK_2: PackedStringArray = [
	"....RRRRRRRRRR......",
	"...RDDDDDDDDDDR.....",
	"...DDGGGGGGGGDD.....",
	"...DDGGGGGGGGDD.....",
	"...DDDDDDDDDDDD.....",
	"..RRDDDTTTTDDDRR....",
	".CCDDDDTTTTDDDDCC...",
	"CCCDDDDDTTTDDDDCCC..",
	"CMMDDDDDTTTDDDDMMC..",
	"CCCDDDDDTTTDDDDCCC..",
	".CCDDDDTTTTDDDDCC...",
	"..DDDDDTTTTDDDDD....",
	"...DDDDTTTTDDDD.....",
	"....DDDD..DDDD......",
	"...CCCC....CCCC.....",
	"...DDDD....DDDD.....",
	"..KKKKK....KKKKK....",
	"..KKKKK....KKKKK....",
	"....................",
	"....................",
	"....................",
	"....................",
]

const KNIGHT_WALK_3: PackedStringArray = KNIGHT_WALK_1

const KNIGHT_ATK_WINDUP: PackedStringArray = [
	"..WWWW..............",
	"..WWWWRRRRRRRR......",
	"..WWWRDDDDDDDDDR....",
	"...W.DDGGGGGGGGD....",
	".....DDDDDDDDDDD....",
	"...RRDDDTTTTDDDR....",
	"..CCDDDDTTTTDDDD....",
	".CCCDDDDDTTTDDDD....",
	".CMMDDDDDTTTDDDD....",
	"..CCDDDDTTTTDDDD....",
	"...DDDDDTTTTDDDD....",
	"...DDDDTTTTDDDD.....",
	"...DDDD....DDDD.....",
	"..CCCC......CCCC....",
	"..DDDD......DDDD....",
	".KKKKK......KKKKK...",
	".KKKKK......KKKKK...",
	"....................",
	"....................",
	"....................",
	"....................",
	"....................",
]

const KNIGHT_ATK_ACTIVE: PackedStringArray = [
	".....RRRRRRRRRR.....",
	"....RDDDDDDDDDDR....",
	"....DDGGGGGGGGDD....",
	"....DDGGGGGGGGDD....",
	"....DDDDDDDDDDDD....",
	"...RRDDDTTTTDDDRR...",
	"..CCDDDDTTTTDDDDCC..",
	".CCCDDDDDTTTDDDDWWWW",
	".CMMDDDDDTTTDDDDWWWR",
	"..CCDDDDTTTTDDDDWWWW",
	"...DDDDDTTTTDDDD....",
	"...DDDDTTTTDDDD.....",
	"...DDDD....DDDD.....",
	"..CCCC......CCCC....",
	"..DDDD......DDDD....",
	".KKKKK......KKKKK...",
	".KKKKK......KKKKK...",
	"....................",
	"....................",
	"....................",
	"....................",
	"....................",
]

const KNIGHT_ATK_RECOVER: PackedStringArray = [
	".....RRRRRRRRRR.....",
	"....RDDDDDDDDDDR....",
	"....DDGGGGGGGGDD....",
	"....DDGGGGGGGGDD....",
	"....DDDDDDDDDDDD....",
	"...RRDDDTTTTDDDRR...",
	"..CCDDDDTTTTDDDDCC..",
	".CCCDDDDDTTTDDDDCC..",
	".CMMDDDDDTTTDDDDWW..",
	"..CCDDDDTTTTDDDDWWW.",
	"...DDDDDTTTTDDDD.WW.",
	"...DDDDTTTTDDDD.....",
	"....DDDD..DDDD......",
	"....CCCC..CCCC......",
	"....DDDD..DDDD......",
	"...KKKKK..KKKKK.....",
	"...KKKKK..KKKKK.....",
	"....................",
	"....................",
	"....................",
	"....................",
	"....................",
]

const KNIGHT_HURT: PackedStringArray = [
	"..RRRRRRRRRR........",
	".RDDDDDDDDDDR.......",
	".DDGGGGGGGGDD.......",
	".DDGGGGGGGGDD.......",
	".DDDDDDDDDDDD.......",
	"RRDDDTTTTDDDRR......",
	"CCDDDDTTTTDDDDCC....",
	"CMMDDDDTTTDDDDCC....",
	"CCCDDDDTTTDDDDCC....",
	".DDDDDTTTTDDDD......",
	"..DDDDTTTTDDDD......",
	"..DDDD....DDDD......",
	"..CCCC....CCCC......",
	".KKKKK....KKKKK.....",
	".KKKKK....KKKKK.....",
	"....................",
	"....................",
	"....................",
	"....................",
	"....................",
	"....................",
	"....................",
]

const KNIGHT_KNOCKDOWN: PackedStringArray = [
	"....................",
	"....................",
	"....................",
	"....................",
	"....................",
	"....................",
	"....................",
	"....................",
	"....................",
	"....................",
	"....................",
	"....................",
	"....................",
	"..RRRRRRR...........",
	".RDDDDDDDDR.........",
	".DDGGGGGGGDDDDDDDDDD",
	".DDDDDDDDDTTTTTTTTDD",
	"..DDDDDDDDCCCCCKKKKK",
	"..DDDDDDDDCCCCCKKKKK",
	"....................",
	"....................",
	"....................",
]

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
var _textures: Dictionary = {}
var _attack_phase: AttackPhase = AttackPhase.WINDUP
var _anim_time: float = 0.0
var _prev_position: Vector2 = Vector2.ZERO
var _is_moving: bool = false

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
		_sprite_scale *= 1.25

	_build_textures()
	body.scale = Vector2(_sprite_scale, _sprite_scale)

	shadow.texture = PixelFactory.soft_ellipse(32, 10, Color(0.0, 0.0, 0.0, 0.85))
	shadow.position.y = -2.0
	slash.texture = PixelFactory.slash_arc(34, 20, Color("#e8edf7", 0.9))

	attack_hitbox.attacker = self
	attack_hitbox.deactivate()
	hurtbox.actor = self
	hurtbox.damaged.connect(_on_hurtbox_damaged)

	preferred_side = 1 if randf() > 0.5 else -1
	depth_offset = randf_range(-18.0, 18.0)
	_anim_time = randf() * 2.0
	_prev_position = position

	target = get_tree().get_first_node_in_group("player") as Node2D
	_update_visuals(0.0)

func _physics_process(delta: float) -> void:
	_flash_timer = maxf(_flash_timer - delta, 0.0)
	_prev_position = position
	machine.physics_update(delta)
	_is_moving = position.distance_squared_to(_prev_position) > 0.01
	_update_visuals(delta)

# --- API ---

func is_alive() -> bool:
	return _alive

func profile_value(key: String) -> Variant:
	return _profile.get(key, 0.0)

func attack_range() -> float:
	return float(_profile["attack_range"])

func can_attack() -> bool:
	return Time.get_ticks_msec() / 1000.0 >= next_attack_time

func start_attack_cooldown() -> void:
	next_attack_time = Time.get_ticks_msec() / 1000.0 + float(_profile["cooldown"])

func set_attack_phase(phase: AttackPhase) -> void:
	_attack_phase = phase

func is_in_attack_position() -> bool:
	if target == null or not is_instance_valid(target):
		return false
	return absf(target.global_position.x - global_position.x) <= attack_range() \
		and absf(target.global_position.y - global_position.y) <= GameConfig.Z_TOLERANCE

func update_facing() -> void:
	if target == null or not is_instance_valid(target):
		return
	facing = 1 if target.global_position.x >= global_position.x else -1

func chase(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	update_facing()

	var dx: float = target.global_position.x - global_position.x
	var desired_x: float
	if absf(dx) > FLANK_DISTANCE:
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
	var sway: float = sin(Time.get_ticks_msec() / 1000.0 * 2.0 + float(get_instance_id() % 50)) * 10.0
	var desired_y: float = target.global_position.y + sway
	position.y = GameConfig.clamp_depth(
		position.y + signf(desired_y - position.y) * speed * 0.2 * delta
	)

# --- Бой ---

func begin_attack() -> void:
	attack_hitbox.damage = int(_profile["damage"])
	attack_hitbox.knockback = float(_profile["knockback"])
	attack_hitbox.hit_stun = 0.3
	attack_hitbox.knockdown = bool(_profile["knockdown"])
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

	body.texture = _textures["knockdown"] as Texture2D
	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "modulate:a", 0.0, DEATH_FADE)
	tween.tween_property(body, "position:y", body.position.y + 6.0, DEATH_FADE)
	tween.chain().tween_callback(queue_free)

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

# --- Сборка кадров и отрисовка ---

func _build_textures() -> void:
	if enemy_type == EnemyType.SKELETON:
		_textures = {
			"idle": [
				PixelFactory.from_ascii(SKEL_IDLE_A, SKELETON_PALETTE),
				PixelFactory.from_ascii(SKEL_IDLE_B, SKELETON_PALETTE),
			],
			"walk": [
				PixelFactory.from_ascii(SKEL_WALK_0, SKELETON_PALETTE),
				PixelFactory.from_ascii(SKEL_WALK_1, SKELETON_PALETTE),
				PixelFactory.from_ascii(SKEL_WALK_2, SKELETON_PALETTE),
				PixelFactory.from_ascii(SKEL_WALK_3, SKELETON_PALETTE),
			],
			"atk_windup": PixelFactory.from_ascii(SKEL_ATK_WINDUP, SKELETON_PALETTE),
			"atk_active": PixelFactory.from_ascii(SKEL_ATK_ACTIVE, SKELETON_PALETTE),
			"atk_recover": PixelFactory.from_ascii(SKEL_ATK_RECOVER, SKELETON_PALETTE),
			"hurt": PixelFactory.from_ascii(SKEL_HURT, SKELETON_PALETTE),
			"knockdown": PixelFactory.from_ascii(SKEL_KNOCKDOWN, SKELETON_PALETTE),
		}
	else:
		_textures = {
			"idle": [
				PixelFactory.from_ascii(KNIGHT_IDLE_A, KNIGHT_PALETTE),
				PixelFactory.from_ascii(KNIGHT_IDLE_B, KNIGHT_PALETTE),
			],
			"walk": [
				PixelFactory.from_ascii(KNIGHT_WALK_0, KNIGHT_PALETTE),
				PixelFactory.from_ascii(KNIGHT_WALK_1, KNIGHT_PALETTE),
				PixelFactory.from_ascii(KNIGHT_WALK_2, KNIGHT_PALETTE),
				PixelFactory.from_ascii(KNIGHT_WALK_3, KNIGHT_PALETTE),
			],
			"atk_windup": PixelFactory.from_ascii(KNIGHT_ATK_WINDUP, KNIGHT_PALETTE),
			"atk_active": PixelFactory.from_ascii(KNIGHT_ATK_ACTIVE, KNIGHT_PALETTE),
			"atk_recover": PixelFactory.from_ascii(KNIGHT_ATK_RECOVER, KNIGHT_PALETTE),
			"hurt": PixelFactory.from_ascii(KNIGHT_HURT, KNIGHT_PALETTE),
			"knockdown": PixelFactory.from_ascii(KNIGHT_KNOCKDOWN, KNIGHT_PALETTE),
		}

func _current_texture() -> Texture2D:
	if not _alive:
		return _textures["knockdown"] as Texture2D

	var state_name: String = machine.get_state_name()
	match state_name:
		"Attack":
			match _attack_phase:
				AttackPhase.WINDUP:
					return _textures["atk_windup"] as Texture2D
				AttackPhase.ACTIVE:
					return _textures["atk_active"] as Texture2D
				_:
					return _textures["atk_recover"] as Texture2D
		"Hurt":
			return _textures["hurt"] as Texture2D
		"Knockdown":
			return _textures["knockdown"] as Texture2D
		"Chase":
			if _is_moving:
				var walk_frames: Array = _textures["walk"] as Array
				var walk_speed: float = WALK_FRAME_TIME * (1.25 if enemy_type == EnemyType.KNIGHT else 1.0)
				var index: int = int(_anim_time / walk_speed) % walk_frames.size()
				return walk_frames[index] as Texture2D

	var idle_frames: Array = _textures["idle"] as Array
	var idle_index: int = int(_anim_time / IDLE_FRAME_TIME) % idle_frames.size()
	return idle_frames[idle_index] as Texture2D

func _update_visuals(delta: float) -> void:
	_anim_time += delta
	var texture: Texture2D = _current_texture()
	if texture == null:
		return

	var state_name: String = machine.get_state_name()
	var tilt: float = 0.0
	var lift: float = 0.0
	if state_name == "Attack":
		tilt = -0.06 if _attack_phase == AttackPhase.WINDUP else 0.07
	elif state_name == "Hurt":
		tilt = -0.09
	elif state_name == "Knockdown":
		lift = 4.0

	body.texture = texture
	body.rotation = tilt * float(facing)
	body.position = Vector2(
		0.0,
		-texture.get_height() * _sprite_scale * 0.5 + lift
	)
	body.flip_h = facing < 0
	body.modulate = Color(1.0, 0.25, 0.3) if _flash_timer > 0.0 else Color.WHITE

	hitboxes.scale = Vector2(float(facing), 1.0)
	slash.visible = _slash_visible
	slash.flip_h = facing < 0
	slash.position = Vector2(float(facing) * 16.0, -16.0)
