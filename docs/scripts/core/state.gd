class_name State
extends Node
## Базовый узел состояния конечного автомата.
##
## Наследники переопределяют enter/exit/physics_update.
## Ссылка на автомат хранится как Node, чтобы не было циклической
## зависимости между State и StateMachine; в наследниках она приводится
## к типу StateMachine в enter().

var machine: Node
var actor: Node

func enter(_previous: State) -> void:
	pass

func exit() -> void:
	pass

func physics_update(_delta: float) -> void:
	pass
