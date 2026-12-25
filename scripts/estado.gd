extends Node
## Datos que se guardan entre sesiones: avatar, carrito y pedidos (todo de prueba, sin cobros reales).

const ARCHIVO := "user://centro_comercial.json"

var avatar: Dictionary = {}
var carrito: Array = []   # [{local, id, nombre, precio, cant}]
var pedidos: Array = []   # [{numero, fecha, nombre, direccion, total, lineas}]


func _ready() -> void:
	cargar()


func tiene_avatar() -> bool:
	return not avatar.is_empty()


func cargar() -> void:
	if not FileAccess.file_exists(ARCHIVO):
		return
	var f := FileAccess.open(ARCHIVO, FileAccess.READ)
	if f == null:
		return
	var datos = JSON.parse_string(f.get_as_text())
	if typeof(datos) != TYPE_DICTIONARY:
		return
	var d: Dictionary = datos
	avatar = d.get("avatar", {})
	pedidos = d.get("pedidos", [])


func guardar() -> void:
	var f := FileAccess.open(ARCHIVO, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"avatar": avatar, "pedidos": pedidos}))


# ----- Carrito -----

func agregar(local: String, id: String, nombre: String, precio: float, cant: int = 1) -> void:
	for l in carrito:
		if l["local"] == local and l["id"] == id:
			l["cant"] = int(l["cant"]) + cant
			if int(l["cant"]) <= 0:
				carrito.erase(l)
			return
	if cant > 0:
		carrito.append({"local": local, "id": id, "nombre": nombre, "precio": precio, "cant": cant})


func cantidad(local: String, id: String) -> int:
	for l in carrito:
		if l["local"] == local and l["id"] == id:
			return int(l["cant"])
	return 0


func total_articulos(local: String = "") -> int:
	var n := 0
	for l in carrito:
		if local == "" or l["local"] == local:
			n += int(l["cant"])
	return n


func total_precio(local: String = "") -> float:
	var t := 0.0
	for l in carrito:
		if local == "" or l["local"] == local:
			t += float(l["precio"]) * int(l["cant"])
	return t


func vaciar(local: String = "") -> void:
	if local == "":
		carrito.clear()
		return
	var nuevo: Array = []
	for l in carrito:
		if l["local"] != local:
			nuevo.append(l)
	carrito = nuevo


## Crea un pedido de prueba con lo que hay en el carrito de ese local (no se cobra nada).
func confirmar_pedido(local: String, nombre: String, direccion: String) -> Dictionary:
	var lineas: Array = []
	for l in carrito:
		if local == "" or l["local"] == local:
			lineas.append(l.duplicate())
	var p := {
		"numero": 1000 + pedidos.size() + 1,
		"fecha": Time.get_datetime_string_from_system(),
		"local": local,
		"nombre": nombre,
		"direccion": direccion,
		"total": total_precio(local),
		"lineas": lineas,
	}
	pedidos.append(p)
	vaciar(local)
	guardar()
	return p


func dinero(x: float) -> String:
	return "$%.2f" % x
