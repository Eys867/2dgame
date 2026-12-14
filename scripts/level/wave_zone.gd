class_name WaveZone
extends Node2D
## Волна врагов с блокировкой камеры (Этап 4).
##
## Игрок доходит до trigger_x — камера фиксируется на арене, игрок не может
## уйти назад или дальше, спавнится волна. Когда все враги мертвы, камера
## и границы отпускают игрока, зона шлёт сигнал cleared (уровень показывает
## мигающую стрелку «GO →»).

signal cleared(zone: WaveZone)

const ENEMY_SCENE: String = "res://scenes/enemies/enemy.tscn"
const ARENA_PADDING: float = 30.0

var trigger_x: float = 0.0
var center_x: float = 0.0
var half_width: float = 300.0
var entries: Array[Dictionary] = []
var boss_health_multiplier: float = 1.0

var _started: bool = false
var _enemies: Array[Enemy] = []
var _player: Player
var _camera: Camera2D
var _entities: Node2D

func configure(data: Dictionary) -> void:
	trigger_x = float(data.get("trigger_x", 0.0))
	center_x = float(data.get("center_x", center_x))
	half_width = float(data.get("half_width", half_width))
	boss_health_multiplier = float(data.get("boss", 1.0))
	entries.clear()
	for entry: Dictionary in data.get("enemies", []):
		entries.append(entry)

func _process(_delta: float) -> void:
	if _started:
		_check_cleared()
		return

	_resolve_references()
	if _player == null:
		return
	if _player.global_position.x >= trigger_x:
		_start()

func _resolve_references() -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
	if _camera == null:
		_camera = get_viewport().get_camera_2d()
	if _entities == null:
		var parent: Node = get_parent()
		if parent != null:
			_entities = parent.get_node_or_null("Entities") as Node2D

func _start() -> void:
	_started = true
	_resolve_references()

	# Камера и игрок заперты в арене.
	if _camera != null and _camera.has_method("lock_arena"):
		_camera.call("lock_arena", center_x, half_width)
	if _player != null:
		_player.set_arena_bounds(
			center_x - half_width + ARENA_PADDING,
			center_x + half_width - ARENA_PADDING
		)

	_spawn_enemies()

func _spawn_enemies() -> void:
	var scene: PackedScene = load(ENEMY_SCENE)
	if scene == null or _entities == null:
		return

	for entry: Dictionary in entries:
		var enemy: Enemy = scene.instantiate() as Enemy
		enemy.configure(
			int(entry.get("type", 0)),
			float(entry.get("health", boss_health_multiplier))
		)
		enemy.position = Vector2(
			float(entry.get("x", center_x)),
			float(entry.get("y", 200.0))
		)
		_entities.add_child(enemy)
		enemy.died.connect(_on_enemy_died)
		_enemies.append(enemy)

func _on_enemy_died(_enemy: Enemy) -> void:
	pass

func _check_cleared() -> void:
	for enemy: Enemy in _enemies:
		if enemy != null and is_instance_valid(enemy) and enemy.is_alive():
			return

	_started = false
	set_process(false)
	if _camera != null and _camera.has_method("unlock"):
		_camera.call("unlock")
	if _player != null:
		_player.clear_arena_bounds()
	cleared.emit(self)
