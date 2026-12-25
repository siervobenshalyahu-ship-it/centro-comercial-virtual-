class_name Interactuable
extends Node3D
## Punto del mundo con el que el jugador puede interactuar al acercarse.

var texto: String = "Interactuar"
var radio: float = 1.6
var accion: Callable = Callable()


func _ready() -> void:
	add_to_group("interactuable")
