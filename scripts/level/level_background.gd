extends CanvasLayer
## Фон уровня: ночное небо, луна, горы и силуэт замка.
##
## Всё рисуется процедурно в рантайме, внешние файлы не нужны.
## Слой слабо смещается за камерой (параллакс), поэтому стоит в CanvasLayer
## и двигается вручную по X.

const PARALLAX_FACTOR: float = 0.15
const SILHOUETTE_WIDTH: int = 840

## Горизонт: линия, на которой стоит замок (чуть выше верхнего бордюра дороги).
const HORIZON_Y: int = 150

const FAR_MOUNTAIN_COLOR: Color = Color("#2a1f3d")
const NEAR_MOUNTAIN_COLOR: Color = Color("#1e1630")
const CASTLE_COLOR: Color = Color("#100b1a")
const WINDOW_COLOR: Color = Color("#e0a94a")

var _far_silhouette: Sprite2D
var _castle_sprite: Sprite2D
var _camera: Camera2D

func _ready() -> void:
	layer = -10
	_build_sky()
	_build_far_mountains()
	_build_castle()
	_camera = get_viewport().get_camera_2d()

func _process(_delta: float) -> void:
	if _camera == null:
		_camera = get_viewport().get_camera_2d()
		if _camera == null:
			return
	# Дальние горы едут медленнее, замок — чуть быстрее (параллакс в два слоя).
	_far_silhouette.position.x = -_camera.global_position.x * PARALLAX_FACTOR * 0.6
	_castle_sprite.position.x = -_camera.global_position.x * PARALLAX_FACTOR

## Небо + луна. Координаты экранные, камера на них не влияет.
func _build_sky() -> void:
	var sky: Sprite2D = Sprite2D.new()
	sky.texture = PixelFactory.vertical_gradient(
		GameConfig.VIEW_WIDTH,
		GameConfig.VIEW_HEIGHT,
		Color("#140e22"),
		Color("#472640")
	)
	sky.centered = false
	sky.z_index = -100
	add_child(sky)

	var moon: Sprite2D = Sprite2D.new()
	moon.texture = PixelFactory.soft_ellipse(44, 44, Color("#f0e6c8", 0.95))
	moon.position = Vector2(372.0, 38.0)
	moon.z_index = -90
	add_child(moon)

	# Слабое свечение вокруг луны.
	var halo: Sprite2D = Sprite2D.new()
	halo.texture = PixelFactory.soft_ellipse(92, 92, Color("#f0e6c8", 0.18))
	halo.position = moon.position
	halo.z_index = -95
	add_child(halo)

## Дальние горы: сумма синусов даёт неровный повторяемый хребет.
func _build_far_mountains() -> void:
	var image: Image = Image.create(SILHOUETTE_WIDTH, GameConfig.VIEW_HEIGHT, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))

	for x: int in SILHOUETTE_WIDTH:
		var fx: float = float(x)
		var ridge: float = 104.0 \
			+ 20.0 * sin(fx * 0.014) \
			+ 10.0 * sin(fx * 0.041 + 1.7) \
			+ 5.0 * sin(fx * 0.097)
		for y: int in range(int(ridge), GameConfig.VIEW_HEIGHT):
			image.set_pixel(x, y, FAR_MOUNTAIN_COLOR)

	_far_silhouette = Sprite2D.new()
	_far_silhouette.texture = ImageTexture.create_from_image(image)
	_far_silhouette.centered = false
	_far_silhouette.z_index = -80
	add_child(_far_silhouette)

## Силуэт замка на горизонте: стена, башни с зубцами и горящие окна.
func _build_castle() -> void:
	var image: Image = Image.create(SILHOUETTE_WIDTH, GameConfig.VIEW_HEIGHT, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))

	# Передний хребет (подножие стен).
	for x: int in SILHOUETTE_WIDTH:
		var ridge: float = 132.0 + 6.0 * sin(float(x) * 0.03) + 3.0 * sin(float(x) * 0.11 + 2.1)
		for y: int in range(int(ridge), GameConfig.VIEW_HEIGHT):
			image.set_pixel(x, y, NEAR_MOUNTAIN_COLOR)

	# Стена между башнями.
	image.fill_rect(Rect2i(20, HORIZON_Y - 44, SILHOUETTE_WIDTH - 40, 44), CASTLE_COLOR)

	# Пары "x, высота" для башен.
	var towers: Array[Vector2] = [
		Vector2(70.0, 88.0),
		Vector2(130.0, 60.0),
		Vector2(340.0, 96.0),
		Vector2(400.0, 64.0),
		Vector2(600.0, 82.0),
		Vector2(660.0, 56.0),
		Vector2(770.0, 70.0),
	]
	const TOWER_WIDTH: int = 34

	for tower: Vector2 in towers:
		var left: int = int(tower.x)
		var height: int = int(tower.y)
		var top_y: int = HORIZON_Y - height
		image.fill_rect(Rect2i(left, top_y, TOWER_WIDTH, height), CASTLE_COLOR)

		# Зубцы: три выступа над башней.
		for i: int in 3:
			image.fill_rect(Rect2i(left + i * 12, top_y - 8, 8, 8), CASTLE_COLOR)

		# Горящие окна — маленькие жёлтые точки по вертикали.
		var windows: int = maxi(int(height / 34.0), 1)
		for w: int in windows:
			var wy: int = top_y + 14 + w * 30
			if wy < HORIZON_Y - 6:
				image.fill_rect(Rect2i(left + 15, wy, 4, 6), WINDOW_COLOR)

	_castle_sprite = Sprite2D.new()
	_castle_sprite.texture = ImageTexture.create_from_image(image)
	_castle_sprite.centered = false
	_castle_sprite.z_index = -70
	add_child(_castle_sprite)
