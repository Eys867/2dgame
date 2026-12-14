class_name TouchControls
extends Control
## Экранное управление (Android).
##
## Слева — виртуальный стик на 8 направлений, справа — три кнопки:
## A (атака), B (прыжок), C (магия). HUD не рисует свои действия, а нажимает
## те же действия Input Map, что и клавиатура. Поэтому игрок ничего не знает
## про источник ввода, а на ПК всё работает с WASD + J/K/L.
##
## Мультитач: каждое касание запоминается по index, поэтому можно
## одновременно держать стик и жать кнопку.

# Раскладка в координатах внутреннего разрешения 480x270.
const STICK_CENTER: Vector2 = Vector2(76.0, 202.0)
const STICK_RADIUS: float = 34.0
const STICK_DEADZONE: float = 7.0
const KNOB_RADIUS: float = 13.0

const ATTACK_POS: Vector2 = Vector2(426.0, 210.0)
const ATTACK_RADIUS: float = 21.0
const JUMP_POS: Vector2 = Vector2(370.0, 199.0)
const JUMP_RADIUS: float = 17.0
const MAGIC_POS: Vector2 = Vector2(452.0, 154.0)
const MAGIC_RADIUS: float = 15.0

const MOUSE_INDEX: int = -1

var _stick_touch_id: int = -1
var _stick_offset: Vector2 = Vector2.ZERO
var _button_touch: Dictionary = {}        # touch index -> action
var _action_press_count: Dictionary = {}  # action -> число нажатий
var _held_actions: Dictionary = {}        # действия стика, которые держим

# --- Ввод ---

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_handle_touch(event as InputEventScreenTouch)
	elif event is InputEventScreenDrag:
		_handle_drag(event as InputEventScreenDrag)
	elif event is InputEventMouseButton:
		_handle_mouse_button(event as InputEventMouseButton)
	elif event is InputEventMouseMotion:
		_handle_mouse_motion(event as InputEventMouseMotion)

func _handle_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		# Повторное касание тем же пальцем по стику — просто пересчёт направления.
		if event.index == _stick_touch_id:
			_update_stick(event.position)
			return

		# Стик ловит касание в своём секторе (с запасом, чтобы не промахнуться).
		if _stick_touch_id == -1 \
				and event.position.distance_to(STICK_CENTER) <= STICK_RADIUS * 1.8:
			_stick_touch_id = event.index
			_update_stick(event.position)
			return

		var action: StringName = _button_at(event.position)
		if action != &"":
			_button_touch[event.index] = action
			_press_action(action, true)
		return

	# Отпускание.
	if event.index == _stick_touch_id:
		_stick_touch_id = -1
		_stick_offset = Vector2.ZERO
		_apply_move_actions(Vector2.ZERO)
		queue_redraw()
	elif _button_touch.has(event.index):
		var action: StringName = _button_touch[event.index]
		_button_touch.erase(event.index)
		_press_action(action, false)
		queue_redraw()

func _handle_drag(event: InputEventScreenDrag) -> void:
	if event.index == _stick_touch_id:
		_update_stick(event.position)

func _handle_mouse_button(event: InputEventMouseButton) -> void:
	if event.button_index != MOUSE_BUTTON_LEFT:
		return
	var fake: InputEventScreenTouch = InputEventScreenTouch.new()
	fake.index = MOUSE_INDEX
	fake.position = event.position
	fake.pressed = event.pressed
	_handle_touch(fake)

func _handle_mouse_motion(event: InputEventMouseMotion) -> void:
	if _stick_touch_id != MOUSE_INDEX:
		return
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return
	_update_stick(event.position)

# --- Стик ---

func _update_stick(pointer: Vector2) -> void:
	var offset: Vector2 = pointer - STICK_CENTER
	if offset.length() > STICK_RADIUS:
		offset = offset.normalized() * STICK_RADIUS
	_stick_offset = offset
	_apply_move_actions(quantize_to_8(offset))
	queue_redraw()

## Квантование вектора на 8 направлений (стик, а не аналог).
func quantize_to_8(offset: Vector2) -> Vector2:
	if offset.length() < STICK_DEADZONE:
		return Vector2.ZERO
	var octant: int = int(round(atan2(offset.y, offset.x) / (PI / 4.0)))
	var angle: float = float(octant) * PI / 4.0
	return Vector2(snappedf(cos(angle), 1.0), snappedf(sin(angle), 1.0))

func _apply_move_actions(direction: Vector2) -> void:
	_hold(&"move_left", direction.x < 0.0)
	_hold(&"move_right", direction.x > 0.0)
	_hold(&"move_up", direction.y < 0.0)
	_hold(&"move_down", direction.y > 0.0)

## Держит действие стика, не отправляя лишние нажатия.
func _hold(action: StringName, pressed: bool) -> void:
	if pressed and not _held_actions.has(action):
		_held_actions[action] = true
		Input.action_press(action)
	elif not pressed and _held_actions.has(action):
		_held_actions.erase(action)
		Input.action_release(action)

# --- Кнопки ---

func _button_at(point: Vector2) -> StringName:
	if point.distance_to(ATTACK_POS) <= ATTACK_RADIUS:
		return &"attack"
	if point.distance_to(JUMP_POS) <= JUMP_RADIUS:
		return &"jump"
	if point.distance_to(MAGIC_POS) <= MAGIC_RADIUS:
		return &"magic"
	return &""

## Счётчик нажатий: две кнопки не «отпускают» одно действие раньше времени.
func _press_action(action: StringName, pressed: bool) -> void:
	var count: int = int(_action_press_count.get(action, 0))
	if pressed:
		count += 1
		_action_press_count[action] = count
		if count == 1:
			Input.action_press(action)
	else:
		count = maxi(count - 1, 0)
		_action_press_count[action] = count
		if count == 0:
			Input.action_release(action)

func _is_action_down(action: StringName) -> bool:
	return int(_action_press_count.get(action, 0)) > 0

# --- Отрисовка ---

func _draw() -> void:
	_draw_stick()
	_draw_button(ATTACK_POS, ATTACK_RADIUS, "A", Color(0.85, 0.25, 0.2, 0.32), &"attack")
	_draw_button(JUMP_POS, JUMP_RADIUS, "B", Color(0.9, 0.75, 0.25, 0.28), &"jump")
	_draw_button(MAGIC_POS, MAGIC_RADIUS, "C", Color(0.3, 0.45, 0.9, 0.3), &"magic")

func _draw_stick() -> void:
	draw_circle(STICK_CENTER, STICK_RADIUS, Color(1.0, 1.0, 1.0, 0.08))
	draw_arc(STICK_CENTER, STICK_RADIUS, 0.0, TAU, 40, Color(1.0, 1.0, 1.0, 0.35), 1.0)
	draw_circle(STICK_CENTER + _stick_offset, KNOB_RADIUS, Color(1.0, 1.0, 1.0, 0.22))
	draw_arc(STICK_CENTER + _stick_offset, KNOB_RADIUS, 0.0, TAU, 24, Color(1.0, 1.0, 1.0, 0.5), 1.0)

func _draw_button(center: Vector2, radius: float, letter: String, color: Color, action: StringName) -> void:
	var alpha: float = 1.0 if _is_action_down(action) else 0.7
	var fill: Color = Color(color.r, color.g, color.b, color.a * alpha)
	draw_circle(center, radius, fill)
	draw_arc(center, radius, 0.0, TAU, 28, Color(1.0, 1.0, 1.0, 0.45 * alpha), 1.0)
	_draw_centered_text(center, letter, 12, Color(1.0, 1.0, 1.0, 0.85 * alpha))

func _draw_centered_text(center: Vector2, text: String, font_size: int, color: Color) -> void:
	var font: Font = ThemeDB.fallback_font
	var size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var position: Vector2 = center - Vector2(size.x * 0.5, -size.y * 0.28)
	draw_string(font, position, text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size, color)
