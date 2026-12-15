extends CanvasLayer
## Фон уровня (нуар): грозовое небо, бледная луна, силуэт города-замка и косой дождь.

const PARALLAX_FACTOR: float = 0.15
const SILHOUETTE_WIDTH: int = 840
const HORIZON_Y: int = 150
const RAIN_COUNT: int = 38

const FAR_MOUNTAIN_COLOR: Color = Color("#12141c")
const NEAR_MOUNTAIN_COLOR: Color = Color("#0c0d13")
const CASTLE_COLOR: Color = Color("#06070a")
const WINDOW_AMBER: Color = Color("#e09f3e")
const WINDOW_CRIMSON: Color = Color("#b81d2a")

var _far_silhouette: Sprite2D
var _castle_sprite: Sprite2D
var _camera: Camera2D
var _rain_drops: Array[Sprite2D] = []

func _ready() -> void:
	layer = -10
	_build_sky()
	_build_far_mountains()
	_build_castle()
	_build_rain()
	_camera = get_viewport().get_camera_2d()

func _process(delta: float) -> void:
	if _camera == null:
		_camera = get_viewport().get_camera_2d()
	if _camera != null:
		_far_silhouette.position.x = -_camera.global_position.x * PARALLAX_FACTOR * 0.6
		_castle_sprite.position.x = -_camera.global_position.x * PARALLAX_FACTOR

	for drop: Sprite2D in _rain_drops:
		drop.position += Vector2(-95.0, 260.0) * delta
		if drop.position.y > GameConfig.VIEW_HEIGHT + 16.0:
			drop.position.y = -16.0
			drop.position.x = randf_range(0.0, float(GameConfig.VIEW_WIDTH) + 60.0)
		elif drop.position.x < -16.0:
			drop.position.x = float(GameConfig.VIEW_WIDTH) + 16.0

func _build_sky() -> void:
	var sky: Sprite2D = Sprite2D.new()
	sky.texture = PixelFactory.vertical_gradient(
		GameConfig.VIEW_WIDTH,
		GameConfig.VIEW_HEIGHT,
		Color("#07080c"),
		Color("#1f2330")
	)
	sky.centered = false
	sky.z_index = -100
	add_child(sky)

	var moon: Sprite2D = Sprite2D.new()
	moon.texture = PixelFactory.soft_ellipse(42, 42, Color("#e8ecf5", 0.92))
	moon.position = Vector2(372.0, 38.0)
	moon.z_index = -90
	add_child(moon)

	var halo: Sprite2D = Sprite2D.new()
	halo.texture = PixelFactory.soft_ellipse(104, 104, Color("#b8c2d6", 0.14))
	halo.position = moon.position
	halo.z_index = -95
	add_child(halo)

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

func _build_castle() -> void:
	var image: Image = Image.create(SILHOUETTE_WIDTH, GameConfig.VIEW_HEIGHT, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))

	for x: int in SILHOUETTE_WIDTH:
		var ridge: float = 132.0 + 6.0 * sin(float(x) * 0.03) + 3.0 * sin(float(x) * 0.11 + 2.1)
		for y: int in range(int(ridge), GameConfig.VIEW_HEIGHT):
			image.set_pixel(x, y, NEAR_MOUNTAIN_COLOR)

	image.fill_rect(Rect2i(20, HORIZON_Y - 44, SILHOUETTE_WIDTH - 40, 44), CASTLE_COLOR)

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

	for t_idx: int in towers.size():
		var tower: Vector2 = towers[t_idx]
		var left: int = int(tower.x)
		var height: int = int(tower.y)
		var top_y: int = HORIZON_Y - height
		image.fill_rect(Rect2i(left, top_y, TOWER_WIDTH, height), CASTLE_COLOR)

		for i: int in 3:
			image.fill_rect(Rect2i(left + i * 12, top_y - 8, 8, 8), CASTLE_COLOR)

		var windows: int = maxi(int(height / 34.0), 1)
		for w: int in windows:
			var wy: int = top_y + 14 + w * 30
			if wy < HORIZON_Y - 6:
				var w_color: Color = WINDOW_CRIMSON if (t_idx + w) % 4 == 0 else WINDOW_AMBER
				image.fill_rect(Rect2i(left + 15, wy, 4, 6), w_color)

	_castle_sprite = Sprite2D.new()
	_castle_sprite.texture = ImageTexture.create_from_image(image)
	_castle_sprite.centered = false
	_castle_sprite.z_index = -70
	add_child(_castle_sprite)

func _build_rain() -> void:
	var tex: ImageTexture = PixelFactory.rain_streak(10, Color("#cfd6e6", 0.28))
	for i: int in RAIN_COUNT:
		var drop: Sprite2D = Sprite2D.new()
		drop.texture = tex
		drop.position = Vector2(
			randf_range(0.0, float(GameConfig.VIEW_WIDTH)),
			randf_range(0.0, float(GameConfig.VIEW_HEIGHT))
		)
		drop.z_index = -40
		add_child(drop)
		_rain_drops.append(drop)
