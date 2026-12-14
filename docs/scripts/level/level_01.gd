extends Node2D
## Уровень «Руины замка» (Этапы 1-4).
##
## Содержит фон, пол, камеру, игрока, маунта, реквизит и волны врагов.
## Каждая волна — WaveZone: доходит игрок до trigger_x, камера запирается,
## спавнятся враги; когда все мертвы — камера отпускает и появляется
## мигающая стрелка «GO →».

const PROP_POSITIONS: Array[Vector2] = [
	Vector2(210.0, 164.0),
	Vector2(340.0, 226.0),
	Vector2(600.0, 182.0),
	Vector2(860.0, 156.0),
	Vector2(1080.0, 220.0),
	Vector2(1420.0, 176.0),
	Vector2(1760.0, 228.0),
	Vector2(2060.0, 168.0),
]

## Волны: trigger_x — где игрок попадает в зону, center_x/half_width — арена,
## enemies — точки спавна. "health" у записи делает врага мини-боссом.
const WAVE_DATA: Array[Dictionary] = [
	{
		"trigger_x": 480.0,
		"center_x": 660.0,
		"half_width": 300.0,
		"enemies": [
			{"type": 0, "x": 760.0, "y": 172.0},
			{"type": 0, "x": 820.0, "y": 214.0},
		],
	},
	{
		"trigger_x": 1060.0,
		"center_x": 1240.0,
		"half_width": 300.0,
		"enemies": [
			{"type": 0, "x": 1310.0, "y": 166.0},
			{"type": 1, "x": 1370.0, "y": 202.0},
			{"type": 0, "x": 1310.0, "y": 228.0},
		],
	},
	{
		"trigger_x": 1760.0,
		"center_x": 1900.0,
		"half_width": 320.0,
		"enemies": [
			{"type": 1, "x": 2020.0, "y": 186.0, "health": 3.0},
			{"type": 0, "x": 2110.0, "y": 226.0},
			{"type": 0, "x": 1990.0, "y": 152.0},
		],
	},
]

const BARREL_ART: PackedStringArray = [
	"..HHHHHHHH..",
	".HDDDDDDDDH.",
	".HDLLLLLLDH.",
	".HDLLLLLLDH.",
	".HDLLLLLLDH.",
	".HHHHHHHHHH.",
	".HDLLLLLLDH.",
	".HDLLLLLLDH.",
	".HDLLLLLLDH.",
	".HHHHHHHHHH.",
	".HDLLLLLLDH.",
	".HDLLLLLLDH.",
	"..HHHHHHHH..",
	"...DDDDDD...",
]

const COLUMN_ART: PackedStringArray = [
	"...LLLLLLLL...",
	"...LDDDDDDL...",
	"...LDDDDDDL...",
	"...LDDDDDDL...",
	"..LLLLLLLLLL..",
	"..LDDDDDDDDL..",
	"..LDDLLLLDDL..",
	"..LDDLLLLDDL..",
	"..LDDLLLLDDL..",
	"..LDDLLLLDDL..",
	"..LDDLLLLDDL..",
	"..LDDLLLLDDL..",
	"..LDDLLLLDDL..",
	"..LDDLLLLDDL..",
	"..LDDLLLLDDL..",
	"..LDDLLLLDDL..",
	"..LDDLLLLDDL..",
	"..LLLLLLLLLL..",
	"...LLLLLLLL...",
	"..LLLLLLLLLL..",
	".LLLLLLLLLLLL.",
	".LDDDDDDDDDDL.",
	".LLLLLLLLLLLL.",
	"..LLLLLLLLLL..",
]

const PROP_PALETTE: Dictionary = {
	"D": Color("#6b4a2a"),  # тёмное дерево
	"L": Color("#8a6238"),  # светлое дерево
	"H": Color("#241c12"),  # обручи
}

const STONE_PALETTE: Dictionary = {
	"D": Color("#3a3346"),
	"L": Color("#5e5570"),
}

@onready var _entities: Node2D = $Entities
@onready var _player: Player = $Entities/Player
@onready var _depth_label: Label = $UI/DepthLabel
@onready var _go_label: Label = $UI/GoLabel

var _go_active: bool = false
var _go_until_x: float = 0.0
var _go_time: float = 0.0

func _ready() -> void:
	_spawn_props()
	_spawn_waves()
	_go_label.visible = false

func _process(delta: float) -> void:
	var ratio: int = int(round(GameConfig.depth_ratio(_player.global_position.y) * 100.0))
	_depth_label.text = "X: %d   Z: %d   (глубина %d%%)   высота: %d   состояние: %s" % [
		int(_player.global_position.x),
		int(_player.global_position.y),
		ratio,
		int(_player.jump_height),
		_player.machine.get_state_name(),
	]

	if not _go_active:
		return

	# Мигающая стрелка «GO →» после зачистки волны.
	_go_time += delta
	_go_label.modulate.a = 0.35 + 0.65 * absf(sin(_go_time * 4.0))
	if _player.global_position.x > _go_until_x:
		_go_active = false
		_go_label.visible = false

func _spawn_waves() -> void:
	for data: Dictionary in WAVE_DATA:
		var zone: WaveZone = WaveZone.new()
		zone.configure(data)
		add_child(zone)
		zone.cleared.connect(_on_wave_cleared)

func _on_wave_cleared(zone: WaveZone) -> void:
	_go_active = true
	_go_time = 0.0
	_go_until_x = zone.center_x + zone.half_width - WaveZone.ARENA_PADDING
	_go_label.visible = true

## Ставит бочки и колонны на разной глубине.
func _spawn_props() -> void:
	for i: int in PROP_POSITIONS.size():
		var is_column: bool = i % 2 == 1
		var art: PackedStringArray = COLUMN_ART if is_column else BARREL_ART
		var palette: Dictionary = STONE_PALETTE if is_column else PROP_PALETTE
		_add_prop(art, palette, PROP_POSITIONS[i])

## Низ спрайта стоит точно в точке глубины — сортировка остаётся честной.
func _add_prop(art: PackedStringArray, palette: Dictionary, position: Vector2) -> void:
	var texture: ImageTexture = PixelFactory.from_ascii(art, palette)
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = texture
	sprite.position.y = -texture.get_height() * 0.5

	var prop: Node2D = Node2D.new()
	prop.position = position
	prop.add_child(sprite)
	_entities.add_child(prop)
