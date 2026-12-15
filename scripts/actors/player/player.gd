class_name Player
extends CharacterBody2D
## Игрок — нуар-герой в плаще и федоре (2.5D beat 'em up).

signal health_changed(current: int, maximum: int)
signal mana_changed(level: int, maximum: int)
signal died

const WALK_SPEED: float = 78.0
const RUN_SPEED: float = 152.0
const DEPTH_FACTOR: float = 0.62
const JUMP_VELOCITY: float = 330.0
const GRAVITY: float = 1050.0
const AIR_CONTROL: float = 0.7
const SPRITE_SCALE: float = 1.9
const MARGIN_X: float = 18.0
const DOUBLE_TAP_WINDOW: float = 0.3
const IDLE_FRAME_TIME: float = 0.42
const WALK_FRAME_TIME: float = 0.10
const RUN_FRAME_TIME: float = 0.065
const SHADOW_GROUND_ALPHA: float = 0.85

const MAX_HEALTH: int = 100
const MAX_MANA_LEVELS: int = 3
const BLOCKED_DAMAGE_RATIO: float = 0.25
const GRAB_RANGE_X: float = 26.0
const MAGIC_RANGE_X: float = 280.0
const MAGIC_DAMAGE_PER_LEVEL: int = 22
const HURT_STUN: float = 0.3
const KNOCKDOWN_TIME: float = 0.9

enum Pose { IDLE, WALK, RUN, JUMP, ATTACK, BLOCK, GRAB, HURT, KNOCKDOWN, RIDE }
enum AttackPhase { WINDUP, ACTIVE, RECOVER }

@onready var body: Sprite2D = $Body
@onready var shadow: Sprite2D = $Shadow
@onready var slash: Sprite2D = $Slash
@onready var shield: Sprite2D = $Shield
@onready var hitboxes: Node2D = $Hitboxes
@onready var attack_hitbox: Hitbox = $Hitboxes/Sword
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var machine: StateMachine = $StateMachine

var facing: int = 1
var jump_height: float = 0.0
var jump_velocity: float = 0.0
var wants_run: bool = false
var is_running: bool = false
var is_blocking: bool = false

var riding_mount: Mount = null

var arena_locked: bool = false
var arena_min_x: float = 0.0
var arena_max_x: float = 0.0

var health: int = MAX_HEALTH
var mana_levels: int = 1
var invulnerable: bool = false

var _pose: Pose = Pose.IDLE
var _attack_phase: AttackPhase = AttackPhase.WINDUP
var _anim_time: float = 0.0
var _last_tap_dir: int = 0
var _last_tap_time: float = -1.0
var _textures: Dictionary = {}
var _invuln_timer: float = 0.0
var _flash_timer: float = 0.0
var _land_squash: float = 0.0
var _was_on_ground: bool = true
var _slash_visible: bool = false
var _shield_visible: bool = false

# --- Нуар-палитра (монохром + контровый свет + алый акцент) ---
const BODY_PALETTE: Dictionary = {
	"H": Color("#0a0b0f"),  # шляпа и глубокие тени
	"R": Color("#dce2ee"),  # серебристый контровый свет
	"B": Color("#222530"),  # брюки
	"S": Color("#a2a8b5"),  # бледная кожа в тени
	"E": Color("#f4f6fa"),  # блик глаз под полями
	"T": Color("#b81d2a"),  # алый галстук / шарф
	"C": Color("#181a24"),  # угольный плащ
	"L": Color("#323748"),  # складки плаща
	"G": Color("#c89b3c"),  # латунная пряжка
	"K": Color("#07080b"),  # сапоги
	"W": Color("#eef2fa"),  # сталь клинка
}

const BODY_IDLE_A: PackedStringArray = [
	".......HHHHH........",
	"......HHHHHHH.......",
	".....RRRRRRRRR......",
	"....HHHHHHHHHHH.....",
	"......SSSEESS.......",
	"......SSSSSSS.......",
	"......CCCTTCC.......",
	"....RRCCCCCCCRR.....",
	"...LLCCCCCCCCLLL....",
	"...LCCCCCCCCCCCL....",
	"...LCCCGGGGGCCC.....",
	"...CCCCCCCCCCCC.....",
	"...CCCCCCCCCCCC.....",
	"....CCCC..CCCC......",
	"....CCCC..CCCC......",
	"....CCC....CCC......",
	"....BBB....BBB......",
	"....KKK....KKK......",
	"...KKKK....KKKK.....",
	"....................",
]

const BODY_IDLE_B: PackedStringArray = [
	"....................",
	".......HHHHH........",
	"......HHHHHHH.......",
	".....RRRRRRRRR......",
	"....HHHHHHHHHHH.....",
	"......SSSEESS.......",
	"......SSSSSSS.......",
	"......CCCTTCC.......",
	"....RRCCCCCCCRR.....",
	"...LLCCCCCCCCLLL....",
	"...LCCCCCCCCCCCL....",
	"...LCCCGGGGGCCC.....",
	"...CCCCCCCCCCCC.....",
	"...CCCCCCCCCCCC.....",
	"....CCCC..CCCC......",
	"....CCCC..CCCC......",
	"....CCC....CCC......",
	"....BBB....BBB......",
	"....KKK....KKK......",
	"...KKKK....KKKK.....",
]

const BODY_WALK_0: PackedStringArray = [
	".......HHHHH........",
	"......HHHHHHH.......",
	".....RRRRRRRRR......",
	"....HHHHHHHHHHH.....",
	"......SSSEESS.......",
	"......SSSSSSS.......",
	"......CCCTTCC.......",
	"....RRCCCCCCCRR.....",
	"...LLCCCCCCCCLLL....",
	"..LLCCCCCCCCCCLL....",
	"...LCCCGGGGGCCC.....",
	"...CCCCCCCCCCCC.....",
	"...CCCCCCCCCCCC.....",
	"....CCCC...CCCC.....",
	"...CCCC.....CCCC....",
	"...BBB.......BBB....",
	"..KKK.........KKK...",
	"..KKKK........KKKK..",
	"....................",
	"....................",
]

const BODY_WALK_1: PackedStringArray = [
	"....................",
	".......HHHHH........",
	"......HHHHHHH.......",
	".....RRRRRRRRR......",
	"....HHHHHHHHHHH.....",
	"......SSSEESS.......",
	"......SSSSSSS.......",
	"......CCCTTCC.......",
	"....RRCCCCCCCRR.....",
	"...LLCCCCCCCCLLL....",
	"...LCCCCCCCCCCCL....",
	"...LCCCGGGGGCCC.....",
	"...CCCCCCCCCCCC.....",
	"....CCCCCCCCCC......",
	".....CCCC.CCCC......",
	".....BBB...BBB......",
	".....KKK...KKK......",
	"....KKKK...KKKK.....",
	"....................",
	"....................",
]

const BODY_WALK_2: PackedStringArray = [
	".......HHHHH........",
	"......HHHHHHH.......",
	".....RRRRRRRRR......",
	"....HHHHHHHHHHH.....",
	"......SSSEESS.......",
	"......SSSSSSS.......",
	"......CCCTTCC.......",
	"....RRCCCCCCCRR.....",
	"...LLCCCCCCCCLLL....",
	"....CCCCCCCCCCLL....",
	"...LCCCGGGGGCCC.....",
	"...CCCCCCCCCCCC.....",
	"...CCCCCCCCCCCC.....",
	".....CCCC.CCCC......",
	"....CCCC...CCCC.....",
	"....BBB.....BBB.....",
	"....KKK.....KKK.....",
	"...KKKK.....KKKK....",
	"....................",
	"....................",
]

const BODY_WALK_3: PackedStringArray = BODY_WALK_1

const BODY_RUN_0: PackedStringArray = [
	"........HHHHH.......",
	".......HHHHHHH......",
	"......RRRRRRRRR.....",
	".....HHHHHHHHHHH....",
	".......SSSEESS......",
	".......SSSSSSS......",
	"..RRR..CCCTTCC......",
	".LLLCCCCCCCCCRR.....",
	"LLCCCCCCCCCCCCLL....",
	"..CCCCCCCCCCCCCL....",
	"...CCCCGGGGGCCC.....",
	"...CCCCCCCCCCC......",
	"....CCCC...CCCC.....",
	"...CCCC.....CCCC....",
	"..BBBB.......BBBB...",
	"..KKK.........KKK...",
	".KKKK.........KKKK..",
	"....................",
	"....................",
	"....................",
]

const BODY_RUN_1: PackedStringArray = [
	"....................",
	"........HHHHH.......",
	".......HHHHHHH......",
	"......RRRRRRRRR.....",
	".....HHHHHHHHHHH....",
	".......SSSEESS......",
	".......SSSSSSS......",
	"...RR..CCCTTCC......",
	"..LLCCCCCCCCCRR.....",
	".LLCCCCCCCCCCCLL....",
	"...CCCCCCCCCCCC.....",
	"...CCCCGGGGGCCC.....",
	"....CCCCCCCCCC......",
	".....CCCC.CCCC......",
	"....BBBB...BBBB.....",
	"....KKK.....KKK.....",
	"...KKKK.....KKKK....",
	"....................",
	"....................",
	"....................",
]

const BODY_RUN_2: PackedStringArray = [
	"........HHHHH.......",
	".......HHHHHHH......",
	"......RRRRRRRRR.....",
	".....HHHHHHHHHHH....",
	".......SSSEESS......",
	".......SSSSSSS......",
	"..RRR..CCCTTCC......",
	".LLLCCCCCCCCCRR.....",
	"LLCCCCCCCCCCCCLL....",
	"..CCCCCCCCCCCCCL....",
	"...CCCCGGGGGCCC.....",
	"...CCCCCCCCCCC......",
	".....CCCC.CCCC......",
	"....CCCC...CCCC.....",
	"....BBB.....BBB.....",
	"...KKK.......KKK....",
	"...KKKK......KKKK...",
	"....................",
	"....................",
	"....................",
]

const BODY_RUN_3: PackedStringArray = BODY_RUN_1

const BODY_JUMP_UP: PackedStringArray = [
	".......HHHHH........",
	"......HHHHHHH.......",
	".....RRRRRRRRR......",
	"....HHHHHHHHHHH.....",
	"......SSSEESS.......",
	"......SSSSSSS.......",
	"...RR.CCCTTCC.RR....",
	"..LLCCCCCCCCCCLL....",
	"..LLCCCCCCCCCCLL....",
	"...LCCCGGGGGCCC.....",
	"...CCCCCCCCCCCC.....",
	"....CCCC..CCCC......",
	"....BBB....BBB......",
	"...KKK......KKK.....",
	"..KKKK......KKKK....",
	"....................",
	"....................",
	"....................",
	"....................",
	"....................",
]

const BODY_JUMP_DOWN: PackedStringArray = [
	".......HHHHH........",
	"......HHHHHHH.......",
	".....RRRRRRRRR......",
	"....HHHHHHHHHHH.....",
	"......SSSEESS.......",
	"......SSSSSSS.......",
	"..RRR.CCCTTCC.RRR...",
	".LLLCCCCCCCCCCLLL...",
	"LLCCCCCCCCCCCCCCLL..",
	"..LLCCCGGGGGCCCLL...",
	"...CCCCCCCCCCCC.....",
	"...CCCC....CCCC.....",
	"....BBB....BBB......",
	"....KKK....KKK......",
	"...KKKK....KKKK.....",
	"....................",
	"....................",
	"....................",
	"....................",
	"....................",
]

const BODY_ATK_WINDUP: PackedStringArray = [
	".....HHHHH..........",
	"....HHHHHHH.........",
	"...RRRRRRRRR........",
	"..HHHHHHHHHHH.......",
	"....SSSEESS.........",
	"....SSSSSSS.........",
	".WW.CCCTTCC.........",
	"WWWRRCCCCCCCR.......",
	"W..LLCCCCCCCCL......",
	"...LCCCCGGGGGCC.....",
	"...CCCCCCCCCCCC.....",
	"...CCCCCCCCCCCC.....",
	"....CCCC..CCCC......",
	"...CCCC....CCCC.....",
	"...BBB......BBB.....",
	"..KKK........KKK....",
	"..KKKK.......KKKK...",
	"....................",
	"....................",
	"....................",
]

const BODY_ATK_ACTIVE: PackedStringArray = [
	"........HHHHH.......",
	".......HHHHHHH......",
	"......RRRRRRRRR.....",
	".....HHHHHHHHHHH....",
	".......SSSEESS......",
	".......SSSSSSS......",
	"......CCCTTCC.......",
	"...RRCCCCCCCCWWWWWWW",
	"..LLCCCCCCCCCRWWWWWR",
	"..LCCCCCCCCCCCL.....",
	"...CCCCGGGGGCCC.....",
	"...CCCCCCCCCCCC.....",
	"....CCCC...CCCC.....",
	"...CCCC.....CCCC....",
	"...BBB.......BBB....",
	"..KKK.........KKK...",
	"..KKKK........KKKK..",
	"....................",
	"....................",
	"....................",
]

const BODY_ATK_RECOVER: PackedStringArray = [
	"........HHHHH.......",
	".......HHHHHHH......",
	"......RRRRRRRRR.....",
	".....HHHHHHHHHHH....",
	".......SSSEESS......",
	".......SSSSSSS......",
	"......CCCTTCC.......",
	"....RRCCCCCCCRR.....",
	"...LLCCCCCCCCLLWW...",
	"...LCCCCCCCCCCCLWW..",
	"...LCCCGGGGGCCC..W..",
	"...CCCCCCCCCCCC.....",
	"....CCCC..CCCC......",
	"....CCCC..CCCC......",
	"....BBB....BBB......",
	"....KKK....KKK......",
	"...KKKK....KKKK.....",
	"....................",
	"....................",
	"....................",
]

const BODY_BLOCK: PackedStringArray = [
	".......HHHHH........",
	"......HHHHHHH.......",
	".....RRRRRRRRR......",
	"....HHHHHHHHHHH.....",
	"......SSSEESS.......",
	"......SSSSSSS.......",
	"......CCCTTCC.RR....",
	"....RRCCCCCCCRLL....",
	"...LLCCCCCCCCRLL....",
	"...LCCCCCCCCCRLL....",
	"...LCCCGGGGGCLLL....",
	"...CCCCCCCCCCCC.....",
	"...CCCCCCCCCCCC.....",
	"....CCCC..CCCC......",
	"....BBB....BBB......",
	"....KKK....KKK......",
	"...KKKK....KKKK.....",
	"....................",
	"....................",
	"....................",
]

const BODY_GRAB: PackedStringArray = [
	".......HHHHH........",
	"......HHHHHHH.......",
	".....RRRRRRRRR......",
	"....HHHHHHHHHHH.....",
	"......SSSEESS.......",
	"......SSSSSSS.......",
	"......CCCTTCC.......",
	"....RRCCCCCCCCRRR...",
	"...LLCCCCCCCCCCSSSS.",
	"...LCCCCCCCCCCCSSSS.",
	"...LCCCGGGGGCCC.....",
	"...CCCCCCCCCCCC.....",
	"....CCCC..CCCC......",
	"....CCCC..CCCC......",
	"....BBB....BBB......",
	"....KKK....KKK......",
	"...KKKK....KKKK.....",
	"....................",
	"....................",
	"....................",
]

const BODY_HURT: PackedStringArray = [
	".....HHHHH..........",
	"....HHHHHHH.........",
	"...RRRRRRRRR........",
	"..HHHHHHHHHHH.......",
	"....SSSEESS.........",
	"....SSSSSSS.........",
	"....CCCTTCC.........",
	"..RRCCCCCCCCRR......",
	".LLCCCCCCCCCCLL.....",
	"..LCCCGGGGGCCC......",
	"...CCCCCCCCCCCC.....",
	"....CCCC..CCCC......",
	"....CCCC..CCCC......",
	"....BBB....BBB......",
	"...KKK......KKK.....",
	"..KKKK......KKKK....",
	"....................",
	"....................",
	"....................",
	"....................",
]

const BODY_KNOCKDOWN: PackedStringArray = [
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
	"....HHHHH...........",
	"...HHHHHHH..........",
	"..RRRRRRRRR.........",
	"..SSSEESSSCCCCCCCCCC",
	"..SSSSSSSTCCCCCCCCCC",
	"...CCCCCCCCBBBBKKKK.",
	"....CCCCCCCBBBBKKKK.",
	"....................",
]

const BODY_RIDE: PackedStringArray = [
	".......HHHHH........",
	"......HHHHHHH.......",
	".....RRRRRRRRR......",
	"....HHHHHHHHHHH.....",
	"......SSSEESS.......",
	"......SSSSSSS.......",
	"......CCCTTCC.......",
	"....RRCCCCCCCRR.....",
	"...LLCCCCCCCCLLL....",
	"...LCCCGGGGGCCC.....",
	"...CCCCCCCCCCCC.....",
	"....CCCCCCCCCC......",
	"....BBBB..BBBB......",
	"....KKKK..KKKK......",
	"....................",
	"....................",
	"....................",
	"....................",
	"....................",
	"....................",
]

func _ready() -> void:
	add_to_group("player")
	_build_textures()
	shadow.texture = PixelFactory.soft_ellipse(32, 10, Color(0.0, 0.0, 0.0, SHADOW_GROUND_ALPHA))
	shadow.position.y = -2.0
	slash.texture = PixelFactory.slash_arc(38, 24, Color("#e8edf7", 0.92))
	shield.texture = PixelFactory.soft_ellipse(16, 22, Color("#9aa3b5", 0.55))

	attack_hitbox.attacker = self
	attack_hitbox.deactivate()
	hurtbox.actor = self
	hurtbox.damaged.connect(_on_hurtbox_damaged)

	health_changed.emit(health, MAX_HEALTH)
	mana_changed.emit(mana_levels, MAX_MANA_LEVELS)
	_update_visuals(0.0)

func _physics_process(delta: float) -> void:
	_tick_timers(delta)
	_update_jump(delta)
	_detect_double_tap()
	machine.physics_update(delta)
	_update_visuals(delta)

# --- Движение ---

func get_input_direction() -> Vector2:
	return Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	)

func move_on_plane(delta: float, speed: float) -> void:
	var direction: Vector2 = get_input_direction()
	if direction.x != 0.0:
		facing = 1 if direction.x > 0.0 else -1

	position.x = _clamp_x(position.x + direction.x * speed * delta)
	position.y = GameConfig.clamp_depth(
		position.y + direction.y * speed * DEPTH_FACTOR * delta
	)

func push_forward(delta: float, speed: float) -> void:
	position.x = _clamp_x(position.x + float(facing) * speed * delta)

func step_forward(distance: float) -> void:
	position.x = _clamp_x(position.x + float(facing) * distance)

func _clamp_x(value: float) -> float:
	var minimum: float = MARGIN_X
	var maximum: float = GameConfig.LEVEL_LENGTH - MARGIN_X
	if arena_locked:
		minimum = maxf(minimum, arena_min_x)
		maximum = minf(maximum, arena_max_x)
	return clampf(value, minimum, maximum)

func set_arena_bounds(min_x: float, max_x: float) -> void:
	arena_locked = true
	arena_min_x = min_x
	arena_max_x = max_x
	position.x = _clamp_x(position.x)

func clear_arena_bounds() -> void:
	arena_locked = false

func heal(amount: int) -> void:
	if amount <= 0 or health <= 0:
		return
	health = mini(health + amount, MAX_HEALTH)
	health_changed.emit(health, MAX_HEALTH)

func spit_fire() -> void:
	var scene: PackedScene = load("res://scenes/fx/fire_breath.tscn")
	if scene == null:
		return
	var fire: FireBreath = scene.instantiate() as FireBreath
	fire.direction = facing
	fire.position = global_position + Vector2(float(facing) * 20.0, 0.0)
	var host: Node = get_parent()
	if host == null:
		host = get_tree().current_scene
	if host != null:
		host.add_child(fire)

func find_mount() -> Mount:
	for node: Node in get_tree().get_nodes_in_group("mount"):
		var mount: Mount = node as Mount
		if mount != null and is_instance_valid(mount) and mount.can_mount(self):
			return mount
	return null

func _throw_off_mount() -> void:
	if riding_mount == null:
		return
	if is_instance_valid(riding_mount):
		riding_mount.dismount()
	riding_mount = null

func is_holding_back() -> bool:
	return get_input_direction().x * float(facing) < -0.5

func is_pressing_toward(target: Node2D) -> bool:
	var direction: Vector2 = get_input_direction()
	var delta_x: float = target.global_position.x - global_position.x
	return direction.x * delta_x > 0.0

func is_on_ground() -> bool:
	return jump_height <= 0.0

func start_jump() -> void:
	if not is_on_ground():
		return
	jump_height = 0.01
	jump_velocity = JUMP_VELOCITY

func _detect_double_tap() -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	for direction: int in [1, -1]:
		var action: StringName = &"move_right" if direction > 0 else &"move_left"
		if not Input.is_action_just_pressed(action):
			continue
		if _last_tap_dir == direction and _last_tap_time >= 0.0 \
				and now - _last_tap_time <= DOUBLE_TAP_WINDOW:
			wants_run = true
			_last_tap_time = -1.0
		else:
			_last_tap_dir = direction
			_last_tap_time = now

func consume_run_request() -> bool:
	if not wants_run:
		return false
	wants_run = false
	return true

# --- Бой ---

func enable_attack_hitbox(
	damage: int,
	knockback: float,
	stun: float,
	knockdown: bool,
	launch: float = 0.0
) -> void:
	attack_hitbox.damage = damage
	attack_hitbox.knockback = knockback
	attack_hitbox.hit_stun = stun
	attack_hitbox.knockdown = knockdown
	attack_hitbox.launch = launch
	attack_hitbox.activate()

func disable_attack_hitbox() -> void:
	attack_hitbox.deactivate()

func show_slash(value: bool) -> void:
	_slash_visible = value
	slash.visible = value

func show_shield(value: bool) -> void:
	_shield_visible = value
	shield.visible = value

func receive_hit(hit: HitData) -> void:
	if invulnerable or health <= 0:
		return

	if riding_mount != null and (hit.knockdown or hit.damage >= 12):
		_throw_off_mount()

	var damage: int = hit.damage
	if is_blocking:
		damage = maxi(1, int(float(hit.damage) * BLOCKED_DAMAGE_RATIO))

	health = maxi(health - damage, 0)
	health_changed.emit(health, MAX_HEALTH)
	_flash_timer = 0.18

	var direction: int = 1
	if hit.source != null:
		direction = 1 if global_position.x >= hit.source.global_position.x else -1
	var push: float = hit.knockback * (0.2 if is_blocking else 1.0)
	position.x = clampf(
		position.x + float(direction) * push,
		MARGIN_X,
		GameConfig.LEVEL_LENGTH - MARGIN_X
	)

	if is_blocking:
		return

	if hit.knockdown or health <= 0:
		machine.change_state(&"Knockdown")
		_start_invulnerability(0.9)
	else:
		machine.change_state(&"Hurt")
		_start_invulnerability(0.35)

func _on_hurtbox_damaged(hit: HitData) -> void:
	receive_hit(hit)

func cast_magic() -> void:
	if mana_levels <= 0:
		return
	var levels: int = mana_levels
	mana_levels = 0
	mana_changed.emit(mana_levels, MAX_MANA_LEVELS)
	_spawn_magic_flash(levels)
	_damage_nearby_enemies(levels)

func add_mana(levels: int) -> void:
	if levels <= 0:
		return
	mana_levels = mini(mana_levels + levels, MAX_MANA_LEVELS)
	mana_changed.emit(mana_levels, MAX_MANA_LEVELS)

func _damage_nearby_enemies(levels: int) -> void:
	var damage: int = MAGIC_DAMAGE_PER_LEVEL * levels
	for node: Node in get_tree().get_nodes_in_group("enemy"):
		var enemy: Node2D = node as Node2D
		if enemy == null or not is_instance_valid(enemy):
			continue
		if absf(enemy.global_position.x - global_position.x) > MAGIC_RANGE_X:
			continue
		var enemy_hurtbox: Hurtbox = enemy.get_node_or_null("Hurtbox") as Hurtbox
		if enemy_hurtbox == null:
			continue
		enemy_hurtbox.receive_hit(
			HitData.new(damage, 90.0, 0.5, 0.0, true, self)
		)

func _spawn_magic_flash(levels: int) -> void:
	var scene: PackedScene = load("res://scenes/fx/magic_flash.tscn")
	if scene == null:
		return
	var flash_root: CanvasLayer = scene.instantiate() as CanvasLayer
	var host: Node = get_tree().current_scene
	if host == null:
		host = get_parent()
	host.add_child(flash_root)
	var rect: MagicFlash = flash_root.get_node_or_null("Flash") as MagicFlash
	if rect != null:
		rect.play(levels)

func find_grab_target() -> Node2D:
	var closest: Node2D = null
	var best_distance: float = GRAB_RANGE_X
	for node: Node in get_tree().get_nodes_in_group("grabbable"):
		var target: Node2D = node as Node2D
		if target == null or not is_instance_valid(target):
			continue
		if target.has_method("can_be_grabbed") and not bool(target.can_be_grabbed()):
			continue
		if absf(target.global_position.y - global_position.y) > GameConfig.Z_TOLERANCE:
			continue
		var distance_x: float = absf(target.global_position.x - global_position.x)
		if distance_x <= best_distance:
			best_distance = distance_x
			closest = target
	return closest

func can_start_grab() -> bool:
	var target: Node2D = find_grab_target()
	return target != null and is_pressing_toward(target)

func revive_if_dead() -> void:
	if health > 0:
		return
	health = MAX_HEALTH
	health_changed.emit(health, MAX_HEALTH)
	mana_levels = 0
	mana_changed.emit(mana_levels, MAX_MANA_LEVELS)
	died.emit()
	_start_invulnerability(1.0)

# --- Позы и анимация ---

func set_pose(pose: Pose) -> void:
	if _pose == pose:
		return
	_pose = pose
	_anim_time = 0.0

func set_attack_phase(phase: AttackPhase) -> void:
	_attack_phase = phase

func _tick_timers(delta: float) -> void:
	if _invuln_timer > 0.0:
		_invuln_timer = maxf(_invuln_timer - delta, 0.0)
		if _invuln_timer <= 0.0:
			invulnerable = false
	_flash_timer = maxf(_flash_timer - delta, 0.0)
	_land_squash = maxf(_land_squash - delta, 0.0)

func _start_invulnerability(duration: float) -> void:
	invulnerable = true
	_invuln_timer = maxf(_invuln_timer, duration)

func _update_jump(delta: float) -> void:
	var on_ground: bool = is_on_ground()
	if not _was_on_ground and on_ground:
		_land_squash = 0.11
	_was_on_ground = on_ground

	if jump_height <= 0.0 and jump_velocity <= 0.0:
		return
	jump_height += jump_velocity * delta
	jump_velocity -= GRAVITY * delta
	if jump_height <= 0.0:
		jump_height = 0.0
		jump_velocity = 0.0
		_land_squash = 0.11

func _build_textures() -> void:
	_textures = {
		"idle": [
			PixelFactory.from_ascii(BODY_IDLE_A, BODY_PALETTE),
			PixelFactory.from_ascii(BODY_IDLE_B, BODY_PALETTE),
		],
		"walk": [
			PixelFactory.from_ascii(BODY_WALK_0, BODY_PALETTE),
			PixelFactory.from_ascii(BODY_WALK_1, BODY_PALETTE),
			PixelFactory.from_ascii(BODY_WALK_2, BODY_PALETTE),
			PixelFactory.from_ascii(BODY_WALK_3, BODY_PALETTE),
		],
		"run": [
			PixelFactory.from_ascii(BODY_RUN_0, BODY_PALETTE),
			PixelFactory.from_ascii(BODY_RUN_1, BODY_PALETTE),
			PixelFactory.from_ascii(BODY_RUN_2, BODY_PALETTE),
			PixelFactory.from_ascii(BODY_RUN_3, BODY_PALETTE),
		],
		"jump_up": PixelFactory.from_ascii(BODY_JUMP_UP, BODY_PALETTE),
		"jump_down": PixelFactory.from_ascii(BODY_JUMP_DOWN, BODY_PALETTE),
		"atk_windup": PixelFactory.from_ascii(BODY_ATK_WINDUP, BODY_PALETTE),
		"atk_active": PixelFactory.from_ascii(BODY_ATK_ACTIVE, BODY_PALETTE),
		"atk_recover": PixelFactory.from_ascii(BODY_ATK_RECOVER, BODY_PALETTE),
		"block": PixelFactory.from_ascii(BODY_BLOCK, BODY_PALETTE),
		"grab": PixelFactory.from_ascii(BODY_GRAB, BODY_PALETTE),
		"hurt": PixelFactory.from_ascii(BODY_HURT, BODY_PALETTE),
		"knockdown": PixelFactory.from_ascii(BODY_KNOCKDOWN, BODY_PALETTE),
		"ride": PixelFactory.from_ascii(BODY_RIDE, BODY_PALETTE),
	}

func _current_texture() -> Texture2D:
	match _pose:
		Pose.IDLE:
			var frames: Array = _textures["idle"] as Array
			var index: int = int(_anim_time / IDLE_FRAME_TIME) % frames.size()
			return frames[index] as Texture2D
		Pose.WALK:
			var frames: Array = _textures["walk"] as Array
			var index: int = int(_anim_time / WALK_FRAME_TIME) % frames.size()
			return frames[index] as Texture2D
		Pose.RUN:
			var frames: Array = _textures["run"] as Array
			var index: int = int(_anim_time / RUN_FRAME_TIME) % frames.size()
			return frames[index] as Texture2D
		Pose.JUMP:
			return (_textures["jump_up"] if jump_velocity >= 0.0 else _textures["jump_down"]) as Texture2D
		Pose.ATTACK:
			match _attack_phase:
				AttackPhase.WINDUP:
					return _textures["atk_windup"] as Texture2D
				AttackPhase.ACTIVE:
					return _textures["atk_active"] as Texture2D
				_:
					return _textures["atk_recover"] as Texture2D
		Pose.BLOCK:
			return _textures["block"] as Texture2D
		Pose.GRAB:
			return _textures["grab"] as Texture2D
		Pose.HURT:
			return _textures["hurt"] as Texture2D
		Pose.KNOCKDOWN:
			return _textures["knockdown"] as Texture2D
		Pose.RIDE:
			return _textures["ride"] as Texture2D
	return (_textures["idle"] as Array)[0] as Texture2D

func _update_visuals(delta: float) -> void:
	_anim_time += delta

	var texture: Texture2D = _current_texture()
	if texture == null:
		return

	var tilt: float = 0.0
	var lift: float = 0.0
	var scale_mod: Vector2 = Vector2.ONE

	match _pose:
		Pose.RUN:
			tilt = 0.06
		Pose.ATTACK:
			tilt = -0.05 if _attack_phase == AttackPhase.WINDUP else 0.07
		Pose.BLOCK:
			tilt = -0.06
		Pose.HURT:
			tilt = -0.1
		Pose.KNOCKDOWN:
			lift = 4.0
		Pose.RIDE:
			lift = 10.0

	if _land_squash > 0.0 and _pose != Pose.KNOCKDOWN:
		var t: float = _land_squash / 0.11
		scale_mod = Vector2(1.0 + 0.12 * t, 1.0 - 0.12 * t)

	body.texture = texture
	body.scale = Vector2(SPRITE_SCALE * scale_mod.x, SPRITE_SCALE * scale_mod.y)
	body.rotation = tilt * float(facing)
	body.position = Vector2(
		0.0,
		-texture.get_height() * body.scale.y * 0.5 - jump_height + lift
	)
	body.flip_h = facing < 0

	hitboxes.scale = Vector2(float(facing), 1.0)
	slash.visible = _slash_visible
	slash.flip_h = facing < 0
	slash.position = Vector2(float(facing) * 18.0, -17.0 - jump_height)
	shield.visible = _shield_visible
	shield.position = Vector2(float(facing) * 11.0, -16.0)

	var shrink: float = clampf(1.0 - jump_height / 120.0, 0.5, 1.0)
	shadow.scale = Vector2(shrink, shrink)
	shadow.modulate.a = clampf(1.0 - jump_height / 140.0, 0.3, 1.0)

	var tint: Color = Color(1.0, 0.25, 0.3) if _flash_timer > 0.0 else Color.WHITE
	tint.a = 0.55 if invulnerable else 1.0
	body.modulate = tint
