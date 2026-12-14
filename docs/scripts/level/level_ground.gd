extends Node2D
## Пол уровня (Этап 1).
##
## Дорога нарисована между GameConfig.FLOOR_TOP_Y и FLOOR_BOTTOM_Y —
## это и есть игровая глубина (Z). Плиты растут к нижнему краю: так глаз
## читает перспективу, а игрок понимает, где он по глубине.

const ROAD_BASE_COLOR: Color = Color("#1e1826")   # швы между плитами
const SLAB_COLOR_A: Color = Color("#3b3144")      # светлая плита
const SLAB_COLOR_B: Color = Color("#362c3e")      # тёмная плита
const CURB_COLOR: Color = Color("#6a5576")
const CURB_SHADOW: Color = Color("#2a1f33")
const FRONT_COLOR: Color = Color("#0b0912")

const COLUMN_WIDTH: float = 52.0
const FIRST_ROW_HEIGHT: float = 12.0
const ROW_GROWTH: float = 6.5

func _draw() -> void:
	var top: float = GameConfig.FLOOR_TOP_Y
	var bottom: float = GameConfig.FLOOR_BOTTOM_Y
	var width: float = GameConfig.LEVEL_LENGTH + 400.0
	var left: float = -200.0

	# 1. Дорога целиком (цвет швов).
	draw_rect(Rect2(left, top, width, bottom - top), ROAD_BASE_COLOR)
	# 2. Плиты.
	_draw_slabs(top, bottom)
	# 3. Верхний бордюр + тень под ним: граница между дорогой и фоном.
	draw_rect(Rect2(left, top - 5.0, width, 5.0), CURB_COLOR)
	draw_rect(Rect2(left, top, width, 3.0), CURB_SHADOW)
	# 4. Нижний бордюр и передний план (рамка кадра).
	draw_rect(Rect2(left, bottom, width, 4.0), CURB_SHADOW)
	draw_rect(Rect2(left, bottom + 4.0, width, 200.0), FRONT_COLOR)
	# 5. Дальний край дороги чуть темнее — дополнительная подсказка глубины.
	draw_rect(Rect2(left, top + 3.0, width, 20.0), Color(0.05, 0.03, 0.09, 0.25))

## Мостовая: ряды плит со смещением, высота ряда растёт к зрителю.
func _draw_slabs(top: float, bottom: float) -> void:
	var rows: int = 0
	var y: float = top

	while y < bottom - 1.0:
		var row_height: float = minf(FIRST_ROW_HEIGHT + float(rows) * ROW_GROWTH, bottom - y)
		var offset: float = COLUMN_WIDTH * 0.5 if rows % 2 == 1 else 0.0
		var column: int = 0
		var x: float = -100.0 + offset

		while x < GameConfig.LEVEL_LENGTH + 100.0:
			var slab_color: Color = SLAB_COLOR_A if (rows + column) % 2 == 0 else SLAB_COLOR_B
			draw_rect(Rect2(x, y, COLUMN_WIDTH - 1.0, row_height), slab_color)
			# Светлая кромка сверху плиты — блик от луны.
			draw_line(
				Vector2(x, y),
				Vector2(x + COLUMN_WIDTH - 1.0, y),
				slab_color.lightened(0.08),
				1.0
			)
			x += COLUMN_WIDTH
			column += 1

		y += row_height
		rows += 1
