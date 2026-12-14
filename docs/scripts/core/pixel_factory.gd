class_name PixelFactory
extends RefCounted
## Процедурная пиксель-арт графика.
##
## Внешних спрайтов в проекте нет, поэтому все текстуры строятся в рантайме:
## из ASCII-карты (from_ascii), градиента (vertical_gradient),
## мягкой тени (soft_ellipse) или сплошной заливки (solid).
## Это позволяет запускать игру без отсутствующих файлов.


## Собирает ImageTexture из ASCII-карты.
## rows: массив строк одинаковой длины; palette: символ -> Color.
## Символы, которых нет в palette, считаются прозрачными.
static func from_ascii(rows: PackedStringArray, palette: Dictionary) -> ImageTexture:
	if rows.is_empty():
		return ImageTexture.create_from_image(Image.create(1, 1, false, Image.FORMAT_RGBA8))

	var height: int = rows.size()
	var width: int = rows[0].length()
	var image: Image = Image.create(width, height, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))

	for y: int in height:
		var row: String = rows[y]
		for x: int in width:
			if x >= row.length():
				continue
			var symbol: String = row[x]
			if palette.has(symbol):
				var color: Color = palette[symbol]
				image.set_pixel(x, y, color)

	return ImageTexture.create_from_image(image)


## Мягкая эллиптическая тень (нужна для чтения позиции в 2.5D).
static func soft_ellipse(width: int, height: int, color: Color) -> ImageTexture:
	var image: Image = Image.create(maxi(width, 2), maxi(height, 2), false, Image.FORMAT_RGBA8)
	var center_x: float = (image.get_width() - 1) * 0.5
	var center_y: float = (image.get_height() - 1) * 0.5
	var radius_x: float = maxf(center_x, 0.5)
	var radius_y: float = maxf(center_y, 0.5)

	for y: int in image.get_height():
		for x: int in image.get_width():
			var dx: float = (float(x) - center_x) / radius_x
			var dy: float = (float(y) - center_y) / radius_y
			var distance: float = sqrt(dx * dx + dy * dy)
			var alpha: float = 1.0 - smoothstep(0.35, 1.0, distance)
			image.set_pixel(x, y, Color(color.r, color.g, color.b, color.a * alpha))

	return ImageTexture.create_from_image(image)


## Вертикальный градиент (небо, шкалы интерфейса).
static func vertical_gradient(width: int, height: int, top: Color, bottom: Color) -> ImageTexture:
	var image: Image = Image.create(maxi(width, 1), maxi(height, 1), false, Image.FORMAT_RGBA8)
	var steps: float = float(maxi(height - 1, 1))

	for y: int in image.get_height():
		var t: float = float(y) / steps
		var color: Color = top.lerp(bottom, t)
		for x: int in image.get_width():
			image.set_pixel(x, y, color)

	return ImageTexture.create_from_image(image)


## Сплошной прямоугольник (для отладочных хитбоксов и полосок).
static func solid(width: int, height: int, color: Color) -> ImageTexture:
	var image: Image = Image.create(maxi(width, 1), maxi(height, 1), false, Image.FORMAT_RGBA8)
	image.fill(color)
	return ImageTexture.create_from_image(image)


## Дуга удара мечом: след клинка перед персонажем (спрайт смотрит вправо).
## Используется как быстрый визуальный отклик на попадание без листов анимации.
static func slash_arc(width: int, height: int, color: Color) -> ImageTexture:
	var image: Image = Image.create(maxi(width, 2), maxi(height, 2), false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))

	var center: Vector2 = Vector2(2.0, float(image.get_height()) * 0.5)
	var radius: float = float(image.get_width()) - 4.0

	for y: int in image.get_height():
		for x: int in image.get_width():
			var distance: float = Vector2(float(x), float(y)).distance_to(center)
			if distance < 3.0 or distance > radius + 3.0:
				continue
			var angle: float = absf(atan2(float(y) - center.y, float(x) - center.x))
			if angle > 1.0:
				continue
			# Чем ближе к внешнему краю дуги, тем ярче пиксель.
			var thickness: float = smoothstep(radius - 5.0, radius, distance)
			var fade: float = 1.0 - angle / 1.1
			image.set_pixel(x, y, Color(color.r, color.g, color.b, color.a * thickness * fade))

	return ImageTexture.create_from_image(image)
