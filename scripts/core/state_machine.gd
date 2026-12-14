class_name StateMachine
extends Node
## Конечный автомат (State Machine).
##
## Дочерние узлы-состояния (State) регистрируются по имени. Переключение —
## machine.change_state(&"Walk"). Сам актор (игрок/враг) получает вызовы
## physics_update каждый кадр физики.

signal state_changed(from_name: StringName, to_name: StringName)

@export var actor: Node
@export var initial_state: State

var current_state: State

var _states: Dictionary = {}  # имя состояния (String) -> State

func _ready() -> void:
	if actor == null:
		actor = get_parent()

	for child: Node in get_children():
		if child is State:
			var state: State = child
			state.machine = self
			state.actor = actor
			_states[String(state.name)] = state

	if initial_state != null and _states.has(String(initial_state.name)):
		current_state = initial_state
		current_state.enter(null)
	elif not _states.is_empty():
		current_state = _states.values()[0] as State
		current_state.enter(null)

func _physics_process(delta: float) -> void:
	physics_update(delta)

## Публичный тик автомата: его вызывает актор из своего _physics_process.
func physics_update(delta: float) -> void:
	if current_state != null:
		current_state.physics_update(delta)

## Переход в состояние по имени. Повторный переход игнорируется.
func change_state(state_name: StringName) -> void:
	var next: State = _states.get(String(state_name)) as State
	if next == null:
		push_warning("StateMachine: состояние '%s' не найдено" % state_name)
		return
	if next == current_state:
		return

	var previous: State = current_state
	if previous != null:
		previous.exit()

	current_state = next
	current_state.enter(previous)
	state_changed.emit(
		StringName(previous.name) if previous != null else &"",
		StringName(next.name)
	)

## Имя текущего состояния (для отладки и тестов).
func get_state_name() -> String:
	return String(current_state.name) if current_state != null else ""
