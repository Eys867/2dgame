extends Node
## GameConfig — глобальные константы прототипа (autoload "GameConfig").
##
## Здесь собраны в одном месте размеры экрана, границы полосы пола
## (ось Z = глубина), допуск по глубине для ударов и номера физических слоёв.
## Все остальные скрипты берут числа отсюда, чтобы не дублировать магию.

# --- Разрешение пиксель-арта (растягивается до FullHD настройкой stretch) ---
const VIEW_WIDTH: int = 480
const VIEW_HEIGHT: int = 270

# --- Полоса пола: верхняя и нижняя граница ходьбы по глубине ---
# Y в мире = глубина (ближе к зрителю = больше Y), а не высота.
const FLOOR_TOP_Y: float = 150.0
const FLOOR_BOTTOM_Y: float = 232.0

# --- Длина уровня по X (для границ камеры и пола) ---
const LEVEL_LENGTH: float = 2400.0

# --- Допуск по глубине: удар проходит, только если |Z1 - Z2| <= этого значения ---
const Z_TOLERANCE: float = 12.0

# --- Физические слои (битовые маски, см. [layer_names] в project.godot) ---
const LAYER_WORLD: int = 1 << 0          # слой 1: земля, стены
const LAYER_PLAYER_BODY: int = 1 << 1    # слой 2: тело игрока
const LAYER_ENEMY_BODY: int = 1 << 2     # слой 3: тело врага
const LAYER_HURTBOX: int = 1 << 3         # слой 4: зона урона врагов
const LAYER_HITBOX: int = 1 << 4          # слой 5: зона удара
const LAYER_PICKUP: int = 1 << 5          # слой 6: мана и еда
const LAYER_MOUNT: int = 1 << 6           # слой 7: ездовое животное
const LAYER_PLAYER_HURTBOX: int = 1 << 7  # слой 8: Hurtbox игрока (враги бьют сюда)

# --- Цвета интерфейса и вспышек (общая палитра прототипа) ---
const COLOR_MANA: Color = Color("#3c6ee0")
const COLOR_HEALTH: Color = Color("#d94b3a")
const COLOR_TEXT: Color = Color("#f3e9d2")


## Ограничивает позицию по глубине (Z = world Y) границами полосы пола.
func clamp_depth(depth_y: float) -> float:
	return clampf(depth_y, FLOOR_TOP_Y, FLOOR_BOTTOM_Y)


## Проверяет, находятся ли две сущности на одной глубине (для ударов).
func in_depth_range(a: Node2D, b: Node2D) -> bool:
	return absf(a.global_position.y - b.global_position.y) <= Z_TOLERANCE


## Позиция по глубине в диапазоне 0..1 (0 = дальний край дороги, 1 = ближний).
func depth_ratio(depth_y: float) -> float:
	return inverse_lerp(FLOOR_TOP_Y, FLOOR_BOTTOM_Y, clampf(depth_y, FLOOR_TOP_Y, FLOOR_BOTTOM_Y))
