extends Node
## Cambia entre el creador de avatar y el centro comercial.

var _actual: Node


func _ready() -> void:
	if Estado.tiene_avatar():
		ir_al_centro()
	else:
		ir_al_creador()


func ir_al_creador() -> void:
	_cambiar(load("res://scripts/creador.gd").new())


func ir_al_centro() -> void:
	_cambiar(load("res://scripts/mundo.gd").new())


func _cambiar(nuevo: Node) -> void:
	if _actual != null:
		_actual.queue_free()
	_actual = nuevo
	add_child(nuevo)
