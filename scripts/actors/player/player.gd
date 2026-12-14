class_name Player
extends CharacterBody2D
## Игрок — варвар (Этапы 2-3).
##
## 2.5D: position.x — вдоль улицы, position.y — глубина (Z).
## Прыжок живёт в отдельной переменной jump_height и НЕ меняет position.y,
## поэтому тень и сортировка отрисовки остаются честными.
##
## Бой: Hitbox (Sword) и Hurtbox — отдельные Area2D. Глубина проверяется
## в Hitbox с допуском GameConfig.Z_TOLERANCE (12 px).
## Магия копится уровнями 0..3 и тратит всю шкалу за одно нажатие.

signal health_changed(current: int, maximum: int)
signal mana_changed(level: int, maximum: int)
signal died

const WALK_SPEED: float = 78.0
const RUN_SPEED: float = 152.0
const DEPTH_FACTOR: float = 0.62      # по глубине двигаемся медленнее, чем по X
const JUMP_VELOCITY: float = 330.0
const GRAVITY: float = 1050.0
const AIR_CONTROL: float = 0.7
const SPRITE_SCALE: float = 2.0
const MARGIN_X: float = 18.0
const DOUBLE_TAP_WINDOW: float = 0.3
const WALK_FRAME_TIME: float = 0.12
const RUN_FRAME_TIME: float = 0.075
const SHADOW_GROUND_ALPHA: float = 0.8

const MAX_HEALTH: int = 100
const MAX_MANA_LEVELS: int = 3
const BLOCKED_DAMAGE_RATIO: float = 0.25  # блок гасит 75% урона
const GRAB_RANGE_X: float = 26.0
const MAGIC_RANGE_X: float = 280.0
const MAGIC_DAMAGE_PER_LEVEL: int = 22
const HURT_STUN: float = 0.3
const KNOCKDOWN_TIME: float = 0.9

## Позы анимации (кадры генерируются кодом в PixelFactory).
enum Pose { IDLE, WALK, RUN, JUMP, ATTACK, BLOCK, GRAB, HURT, KNOCKDOWN, RIDE }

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

## Маунт, на котором сейчас едет игрок (null — пешком).
var riding_mount: Mount = null

## Границы арены волны: пока они заданы, игрок не может уйти с арены.
var arena_locked: bool = false
var arena_min_x: float = 0.0
var arena_max_x: float = 0.0

var health: int = MAX_HEALTH
var mana_levels: int = 1
var invulnerable: bool = false

var _pose: Pose = Pose.IDLE
var _anim_time: float = 0.0
var _last_tap_dir: int = 0
var _last_tap_time: float = -1.0
var _textures: Dictionary = {}
var _invuln_timer: float = 0.0
var _flash_timer: float = 0.0
var _slash_visible: bool = false
var _shield_visible: bool = false

# --- Арт (пиксельная карта: символ -> цвет). Спрайт смотрит вправо. ---
const BODY_PALETTE: Dictionary = {
	"R": Color("#c0392b"),  # плюмаж
	"H": Color("#6f7a8a"),  # шлем
	"S": Color("#e8b48a"),  # кожа
	"E": Color("#201820"),  # глаза
	"B": Color("#7a4a22"),  # борода
	"A": Color("#8e2f2f"),  # туника
	"L": Color("#4a3320"),  # ремень
	"G": Color("#d9a441"),  # пряжка
	"K": Color("#2b2230"),  # сапоги
}

const BODY_IDLE: PackedStringArray = [
	"......RR........",
	".....HHHH.......",
	"....HSSSSH......",
	"....SSEESS......",
	"....BBBBBB......",
	".....SSSS.......",
	"...AAAAAAAA.....",
	"..SAASSSSAAS....",
	"..SAASSSSAAS....",
	"...AAAAAAAA.....",
	"...LLGGLLL......",
	"....AAAAAA......",
	"....AAAAAA......",
	"....AA.AA.......",
	"....AA.AA.......",
	"....AA.AA.......",
	"....KK.KK.......",
	"...KKK.KKK......",
]

const BODY_WALK_A: PackedStringArray = [
	"......RR........",
	".....HHHH.......",
	"....HSSSSH......",
	"....SSEESS......",
	"....BBBBBB......",
	".....SSSS.......",
	"...AAAAAAAA.....",
	"..SAASSSSAAS....",
	"..SAASSSSAAS....",
	"...AAAAAAAA.....",
	"...LLGGLLL......",
	"....AAAAAA......",
	"....AAAAAA......",
	"....AA..AA......",
	"...AA....AA.....",
	"..AA......AA....",
	"..KK......KK....",
	".KKK......KKK...",
]

const BODY_WALK_B: PackedStringArray = [
	"......RR........",
	".....HHHH.......",
	"....HSSSSH......",
	"....SSEESS......",
	"....BBBBBB......",
	".....SSSS.......",
	"...AAAAAAAA.....",
	"..SAASSSSAAS....",
	"..SAASSSSAAS....",
	"...AAAAAAAA.....",
	"...LLGGLLL......",
	"....AAAAAA......",
	"....AAAAAA......",
	"....AA.AA.......",
	"....AA..AA......",
	"...AA....AA.....",
	"...KK....KK.....",
	"..KKK....KKK....",
]

const BODY_JUMP: PackedStringArray = [
	"......RR........",
	".....HHHH.......",
	"....HSSSSH......",
	"....SSEESS......",
	"....BBBBBB......",
	".....SSSS.......",
	"...AAAAAAAA.....",
	"..SAASSSSAAS....",
	"..SAASSSSAAS....",
	"...AAAAAAAA.....",
	"...LLGGLLL......",
	"....AAAAAA......",
	"....AAAAAA......",
	"....AA.AA.......",
	"...AA...AA......",
	"...KK...KK......",
	"..KKK...KKK.....",
	"................",
]

func _ready() -> void:
	add_to_group("player")
	_build_textures()
	shadow.texture = PixelFactory.soft_ellipse(30, 10, Color(0.0, 0.0, 0.0, SHADOW_GROUND_ALPHA))
	shadow.position.y = -2.0
	slash.texture = PixelFactory.slash_arc(36, 22, Color("#dff0ff"))
	shield.texture = PixelFactory.soft_ellipse(16, 20, Color("#8a6238"))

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

## Ввод как вектор: x = вдоль улицы, y = глубина (вниз = к зрителю).
func get_input_direction() -> Vector2:
	return Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	)

## Движение по плоскости улицы с ограничением по X и по полосе глубины.
func move_on_plane(delta: float, speed: float) -> void:
	var direction: Vector2 = get_input_direction()
	if direction.x != 0.0:
		facing = 1 if direction.x > 0.0 else -1

	position.x = _clamp_x(position.x + direction.x * speed * delta)
	position.y = GameConfig.clamp_depth(
		position.y + direction.y * speed * DEPTH_FACTOR * delta
	)

## Движение вперёд по взгляду без ввода (рывок, отброс, удар с разбега).
func push_forward(delta: float, speed: float) -> void:
	position.x = _clamp_x(position.x + float(facing) * speed * delta)

## Мгновенный шаг вперёд (небольшой выпад при ударе).
func step_forward(distance: float) -> void:
	position.x = _clamp_x(position.x + float(facing) * distance)

## Ограничение по X: край уровня или границы арены волны.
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

## Огненный выдох маунта: летящая зона удара вперёд.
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

## Ближайший маунт, на которого можно сесть.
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

## Игрок держит направление «назад» (используется блоком).
func is_holding_back() -> bool:
	return get_input_direction().x * float(facing) < -0.5

## Держит направление в сторону цели (условие захвата).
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

## Двойное нажатие влево/вправо ставит запрос на бег.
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

## Включает зону удара с параметрами конкретного удара комбо.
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

## Обработка попадания по игроку. Блок гасит большую часть урона.
func receive_hit(hit: HitData) -> void:
	if invulnerable or health <= 0:
		return

	# Сильный удар сбивает с седла (фишка серии).
	if riding_mount != null and (hit.knockdown or hit.damage >= 12):
		_throw_off_mount()

	var damage: int = hit.damage
	if is_blocking:
		damage = maxi(1, int(float(hit.damage) * BLOCKED_DAMAGE_RATIO))

	health = maxi(health - damage, 0)
	health_changed.emit(health, MAX_HEALTH)
	_flash_timer = 0.18

	# Отброс от источника удара.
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
		return  # стойка блока не сбивается обычным ударом

	if hit.knockdown or health <= 0:
		machine.change_state(&"Knockdown")
		_start_invulnerability(0.9)
	else:
		machine.change_state(&"Hurt")
		_start_invulnerability(0.35)

func _on_hurtbox_damaged(hit: HitData) -> void:
	receive_hit(hit)

## Магия: тратит всю шкалу, бьёт всех врагов рядом с игроком.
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

## Ближайшая цель для захвата (вплотную и на той же глубине).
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

## Захват начинается только если игрок сам идёт на цель.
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

# --- Позы и отрисовка ---

func set_pose(pose: Pose) -> void:
	if _pose == pose:
		return
	_pose = pose
	_anim_time = 0.0

func _tick_timers(delta: float) -> void:
	if _invuln_timer > 0.0:
		_invuln_timer = maxf(_invuln_timer - delta, 0.0)
		if _invuln_timer <= 0.0:
			invulnerable = false
	_flash_timer = maxf(_flash_timer - delta, 0.0)

func _start_invulnerability(duration: float) -> void:
	invulnerable = true
	_invuln_timer = maxf(_invuln_timer, duration)

func _update_jump(delta: float) -> void:
	if jump_height <= 0.0 and jump_velocity <= 0.0:
		return
	jump_height += jump_velocity * delta
	jump_velocity -= GRAVITY * delta
	if jump_height <= 0.0:
		jump_height = 0.0
		jump_velocity = 0.0

func _build_textures() -> void:
	_textures = {
		"idle": PixelFactory.from_ascii(BODY_IDLE, BODY_PALETTE),
		"walk": [
			PixelFactory.from_ascii(BODY_WALK_A, BODY_PALETTE),
			PixelFactory.from_ascii(BODY_WALK_B, BODY_PALETTE),
		],
		"jump": PixelFactory.from_ascii(BODY_JUMP, BODY_PALETTE),
	}

## Кадр для текущей позы (ходьба/бег листают две позы с разной скоростью).
func _current_texture() -> Texture2D:
	if _pose == Pose.JUMP:
		return _textures["jump"] as Texture2D
	if _pose == Pose.WALK or _pose == Pose.RUN:
		var frames: Array = _textures["walk"] as Array
		if frames.is_empty():
			return null
		var frame_time: float = RUN_FRAME_TIME if _pose == Pose.RUN else WALK_FRAME_TIME
		var index: int = int(_anim_time / frame_time) % frames.size()
		return frames[index] as Texture2D
	return _textures["idle"] as Texture2D

## Тело приподнимается на высоту прыжка, тень уменьшается и бледнеет.
## Наклон тела и поворот при падении зависят от позы и направления взгляда.
func _update_visuals(delta: float) -> void:
	_anim_time += delta

	var texture: Texture2D = _current_texture()
	if texture == null:
		return

	var tilt: float = 0.0
	var lift: float = 0.0
	match _pose:
		Pose.ATTACK:
			tilt = 0.08
		Pose.BLOCK:
			tilt = -0.12
		Pose.GRAB:
			tilt = -0.06
		Pose.HURT:
			tilt = 0.2
		Pose.KNOCKDOWN:
			tilt = -1.4
			lift = 7.0
		Pose.RIDE:
			lift = 12.0

	body.texture = texture
	body.scale = Vector2(SPRITE_SCALE, SPRITE_SCALE)
	body.rotation = tilt * float(facing)
	body.position = Vector2(
		0.0,
		-texture.get_height() * SPRITE_SCALE * 0.5 - jump_height + lift
	)
	body.flip_h = facing < 0

	# Меч и щит висят перед телом со стороны взгляда.
	hitboxes.scale = Vector2(float(facing), 1.0)
	slash.visible = _slash_visible
	slash.flip_h = facing < 0
	slash.position = Vector2(float(facing) * 17.0, -16.0 - jump_height)
	shield.visible = _shield_visible
	shield.position = Vector2(float(facing) * 11.0, -15.0)

	# Тень на земле: по ней читается и глубина, и высота прыжка.
	var shrink: float = clampf(1.0 - jump_height / 120.0, 0.5, 1.0)
	shadow.scale = Vector2(shrink, shrink)
	shadow.modulate.a = clampf(1.0 - jump_height / 140.0, 0.3, 1.0)

	# Вспышка от урона и мигание в неуязвимости.
	var tint: Color = Color(1.0, 0.45, 0.45) if _flash_timer > 0.0 else Color.WHITE
	tint.a = 0.55 if invulnerable else 1.0
	body.modulate = tint
