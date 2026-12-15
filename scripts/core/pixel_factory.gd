class_name PixelFactory
extends RefCounted
## Процедурная пиксель-арт графика (стиль нуар).
##
## Все текстуры строятся в рантайме из ASCII-карт и математических масок,
## что позволяет запускать игру без внешних файлов ассетов.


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
				image.set_pixel(x, y, palette[symbol])

	return ImageTexture.create_from_image(image)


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


static func vertical_gradient(width: int, height: int, top: Color, bottom: Color) -> ImageTexture:
	var image: Image = Image.create(maxi(width, 1), maxi(height, 1), false, Image.FORMAT_RGBA8)
	var steps: float = float(maxi(height - 1, 1))

	for y: int in image.get_height():
		var t: float = float(y) / steps
		var color: Color = top.lerp(bottom, t)
		for x: int in image.get_width():
			image.set_pixel(x, y, color)

	return ImageTexture.create_from_image(image)


static func solid(width: int, height: int, color: Color) -> ImageTexture:
	var image: Image = Image.create(maxi(width, 1), maxi(height, 1), false, Image.FORMAT_RGBA8)
	image.fill(color)
	return ImageTexture.create_from_image(image)


## Нуарная дуга удара: острая стальная кромка с дымчатым шлейфом.
static func slash_arc(width: int, height: int, color: Color) -> ImageTexture:
	var image: Image = Image.create(maxi(width, 2), maxi(height, 2), false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))

	var center: Vector2 = Vector2(2.0, float(image.get_height()) * 0.5)
	var radius: float = float(image.get_width()) - 4.0

	for y: int in image.get_height():
		for x: int in image.get_width():
			var distance: float = Vector2(float(x), float(y)).distance_to(center)
			if distance < 4.0 or distance > radius + 2.0:
				continue
			var angle: float = absf(atan2(float(y) - center.y, float(x) - center.x))
			if angle > 1.05:
				continue
			var edge: float = smoothstep(radius - 2.2, radius, distance)
			var trail: float = smoothstep(radius - 7.0, radius - 1.5, distance) * 0.45
			var fade: float = 1.0 - angle / 1.15
			var pixel_color: Color = Color.WHITE.lerp(color, 0.65) if edge > 0.6 else color
			var alpha: float = clampf((edge + trail) * fade, 0.0, 1.0) * color.a
			image.set_pixel(x, y, Color(pixel_color.r, pixel_color.g, pixel_color.b, alpha))

	return ImageTexture.create_from_image(image)


## Косой штрих дождя для атмосферного фона.
static func rain_streak(length: int, color: Color) -> ImageTexture:
	var size: int = maxi(length, 4)
	var image: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))
	for i: int in size:
		var px: int = clampi(size - 1 - i / 2, 0, size - 1)
		var alpha: float = (1.0 - float(i) / float(size)) * color.a
		image.set_pixel(px, i, Color(color.r, color.g, color.b, alpha))
	return ImageTexture.create_from_image(image)
