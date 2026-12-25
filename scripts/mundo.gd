extends Node3D
## El centro comercial: pasillo central con 4 locales a cada lado. Los locales salen de datos/locales.json,
## así que alquilar uno es agregar sus datos (nombre, color, tipo y productos).

const ALTO := 4.2
const MARMOL := "res://assets/downtown/T_MarbleFloor_BaseColor.png"
const LADRILLO := "res://assets/downtown/T_RedBrick_BaseColor.png"
const METAL := "res://assets/downtown/T_MetalConcrete_BaseColor.png"
const Z_PLAZA := 8.0
const Z_FIN := -41.0

var datos: Dictionary = {}
var jugador: Jugador
var ui: Interfaz
var _mats: Dictionary = {}
var _locales: Array = []
var _carrito_prop: Node3D
var _carrito_int: Interactuable


func _ready() -> void:
	datos = _leer("res://datos/locales.json")
	_ambiente()
	_estructura()
	for l in datos.get("locales", []):
		_construir_local(l)
	_decoracion()

	jugador = Jugador.new()
	add_child(jugador)
	jugador.position = Vector3(0, 0.05, 5.5)

	ui = Interfaz.new()
	add_child(ui)
	ui.jugador = jugador
	ui.volver_al_creador.connect(_al_creador)
	var cen: Dictionary = datos.get("centro", {})
	ui.toast(str(cen.get("bienvenida", "Bienvenido al centro comercial.")))


func _al_creador() -> void:
	get_tree().current_scene.call_deferred("ir_al_creador")


func _leer(ruta: String) -> Dictionary:
	if not FileAccess.file_exists(ruta):
		return {}
	var r = JSON.parse_string(FileAccess.get_file_as_string(ruta))
	if typeof(r) == TYPE_DICTIONARY:
		return r
	return {}


# ---------- Materiales y piezas ----------

func _mat(tex: String, tinte: Color, escala: float = 0.5) -> StandardMaterial3D:
	var k: String = "%s|%s|%s" % [tex, tinte.to_html(), str(escala)]
	if _mats.has(k):
		return _mats[k]
	var m := StandardMaterial3D.new()
	m.albedo_color = tinte
	if tex != "" and ResourceLoader.exists(tex):
		m.albedo_texture = load(tex)
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(escala, escala, escala)
	m.roughness = 0.85
	_mats[k] = m
	return m


func _luz(c: Color, energia: float = 1.4) -> StandardMaterial3D:
	var k: String = "luz|%s|%s" % [c.to_html(), str(energia)]
	if _mats.has(k):
		return _mats[k]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energia
	_mats[k] = m
	return m


func _vidrio() -> StandardMaterial3D:
	if _mats.has("vidrio"):
		return _mats["vidrio"]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.6, 0.8, 1.0, 0.22)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.1
	_mats["vidrio"] = m
	return m


func _caja(centro: Vector3, tam: Vector3, mat: Material, colision: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = tam
	mi.mesh = bm
	mi.material_override = mat
	mi.position = centro
	add_child(mi)
	if colision:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = tam
		cs.shape = bs
		sb.add_child(cs)
		mi.add_child(sb)
	return mi


func _texto(t: String, pos: Vector3, tam: int, rot_y: float, c: Color = Color.WHITE, billboard: bool = false) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font_size = tam
	l.pixel_size = 0.006
	l.modulate = c
	l.outline_size = 12
	l.outline_modulate = Color(0, 0, 0)
	l.position = pos
	l.rotation.y = rot_y
	if billboard:
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(l)
	return l


func _modelo(ruta: String, pos: Vector3, escala: float = 1.0) -> void:
	if not ResourceLoader.exists(ruta):
		return
	var ps := load(ruta) as PackedScene
	if ps == null:
		return
	var n := ps.instantiate() as Node3D
	n.position = pos
	n.scale = Vector3(escala, escala, escala)
	add_child(n)


func _ambiente() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.03, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.97, 0.92)
	env.ambient_light_energy = 0.9
	we.environment = env
	add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-55, 20, 0)
	sol.light_energy = 0.45
	add_child(sol)


func _npc(pos: Vector3, mira_y: float, camisa: int = -1) -> void:
	var cfg: Dictionary = Avatar.config_al_azar()
	if camisa >= 0:
		cfg["camisa"] = camisa
	var n: Node3D = Avatar.crear(cfg)
	n.position = pos
	n.rotation.y = mira_y
	add_child(n)
	Avatar.animar(n, "Idle_Loop")


func _punto(pos: Vector3, texto: String, accion: Callable, radio: float = 1.6) -> Interactuable:
	var p := Interactuable.new()
	p.position = pos
	p.texto = texto
	p.radio = radio
	p.accion = accion
	add_child(p)
	return p


# ---------- Estructura general ----------

func _estructura() -> void:
	var marmol: StandardMaterial3D = _mat(MARMOL, Color(0.92, 0.92, 0.95), 0.4)
	var ladrillo: StandardMaterial3D = _mat(LADRILLO, Color(0.85, 0.8, 0.78), 0.5)
	var techo: StandardMaterial3D = _mat("", Color(0.93, 0.93, 0.95))
	var largo: float = Z_PLAZA - Z_FIN
	var zc: float = (Z_PLAZA + Z_FIN) * 0.5
	# Suelo del pasillo y la plaza
	_caja(Vector3(0, -0.1, zc), Vector3(10.0, 0.2, largo + 0.3), marmol)
	# Techo de todo el centro
	_caja(Vector3(0, ALTO + 0.1, zc), Vector3(31.0, 0.2, largo + 1.0), techo, false)
	# Paredes de la plaza
	_caja(Vector3(0, ALTO * 0.5, Z_PLAZA + 0.15), Vector3(10.6, ALTO, 0.3), ladrillo)
	for s in [-1, 1]:
		_caja(Vector3(s * 5.15, ALTO * 0.5, 3.5), Vector3(0.3, ALTO, 9.3), ladrillo)
	_caja(Vector3(0, ALTO * 0.5, Z_FIN - 0.15), Vector3(10.6, ALTO, 0.3), ladrillo)
	# Fondo de los locales y tabiques
	for s in [-1, 1]:
		_caja(Vector3(s * 15.15, ALTO * 0.5, -20.5), Vector3(0.3, ALTO, 41.3), ladrillo)
		for k in 5:
			var zb: float = -1.0 - 10.0 * k
			_caja(Vector3(s * 10.15, ALTO * 0.5, zb), Vector3(10.3, ALTO, 0.3), ladrillo)
	# Luces del techo del pasillo
	var tira: StandardMaterial3D = _luz(Color(1, 0.97, 0.9), 1.2)
	for z in [4.0, -4.0, -12.0, -20.0, -28.0, -36.0]:
		_caja(Vector3(0, ALTO - 0.03, z), Vector3(3.0, 0.05, 0.5), tira, false)
	# Letrero de la entrada
	var cen: Dictionary = datos.get("centro", {})
	_texto(str(cen.get("nombre", "CENTRO COMERCIAL")), Vector3(0, 3.0, Z_PLAZA - 0.05), 110, PI, Color(1, 0.88, 0.3))
	_texto("Bienvenidos", Vector3(0, 2.2, Z_PLAZA - 0.05), 60, PI, Color(0.9, 0.95, 1))


func _decoracion() -> void:
	_modelo("res://assets/downtown/Prop_Planter_Single.gltf", Vector3(-3.8, 0, 2.0))
	_modelo("res://assets/downtown/Prop_Planter_Single.gltf", Vector3(3.8, 0, 2.0))
	_caja(Vector3(-3.8, 0.3, 2.0), Vector3(1.8, 0.6, 1.8), _mat("", Color(1, 1, 1)), true).visible = false
	_caja(Vector3(3.8, 0.3, 2.0), Vector3(1.8, 0.6, 1.8), _mat("", Color(1, 1, 1)), true).visible = false
	var madera: StandardMaterial3D = _mat("", Color(0.45, 0.3, 0.18))
	for s in [-1, 1]:
		_caja(Vector3(s * 3.6, 0.25, 6.0), Vector3(0.6, 0.5, 2.0), madera)
		for z in [-11.0, -31.0]:
			_caja(Vector3(s * 4.3, 0.25, z), Vector3(0.6, 0.5, 2.0), madera)


# ---------- Locales ----------

func _construir_local(l: Dictionary) -> void:
	var lado: int = -1 if str(l["lado"]) == "izq" else 1
	var zc: float = -6.0 - 10.0 * int(l["puesto"])
	var color: Color = Color.html(str(l["color"]))
	var ladrillo: StandardMaterial3D = _mat(LADRILLO, Color(0.85, 0.8, 0.78), 0.5)
	var cara_y: float = -lado * PI * 0.5   # gira un objeto para que mire hacia la puerta (el pasillo)
	_locales.append({"lado": lado, "puesto": int(l["puesto"]), "nombre": str(l["nombre"]), "id": str(l["id"]) if str(l["tipo"]) != "libre" else ""})

	# Piso del local con el color de la tienda
	_caja(Vector3(lado * 10.0, -0.1, zc), Vector3(10.0, 0.2, 10.0), _mat(MARMOL, color.lerp(Color.WHITE, 0.55), 0.4))
	# Franja de color en el fondo
	_caja(Vector3(lado * 14.95, 2.0, zc), Vector3(0.06, 2.6, 8.0), _mat("", color.darkened(0.15)), false)
	# Fachada: muro bajo, vidrio, franja alta, a cada lado de la puerta (de 3 m)
	var x: float = lado * 5.15
	for sz in [-1, 1]:
		var cz: float = zc + sz * 3.25
		_caja(Vector3(x, 0.5, cz), Vector3(0.3, 1.0, 3.5), ladrillo)
		_caja(Vector3(x, 1.8, cz), Vector3(0.06, 1.6, 3.5), _vidrio(), false)
		_caja(Vector3(x, 3.4, cz), Vector3(0.3, 1.6, 3.5), ladrillo)
	_caja(Vector3(x, 3.4, zc), Vector3(0.3, 1.6, 3.0), ladrillo)
	# Letrero luminoso
	var panel_color: Color = color if str(l["tipo"]) != "libre" else Color(0.35, 0.38, 0.45)
	_caja(Vector3(lado * 4.88, 3.55, zc), Vector3(0.2, 0.9, 9.4), _luz(panel_color, 0.9), false)
	_texto(str(l["nombre"]), Vector3(lado * 4.77, 3.55, zc), 80, cara_y)
	# Luz del local
	_caja(Vector3(lado * 10.0, ALTO - 0.03, zc), Vector3(4.0, 0.05, 0.5), _luz(Color(1, 0.97, 0.9), 1.1), false)

	match str(l["tipo"]):
		"super":
			_super(l, lado, zc)
		"tienda":
			_tienda(l, lado, zc, cara_y)
		"cine":
			_cine(l, lado, zc, cara_y)
		"arcade":
			_arcade(l, lado, zc, cara_y)
		_:
			_libre(l, lado, zc)


func _lp(lado: int, d: float, lat: float, y: float, zc: float) -> Vector3:
	return Vector3(lado * (5.0 + d), y, zc + lat)


func _producto_caja(pos: Vector3, c: Color, tam: Vector3) -> void:
	_caja(pos, tam, _mat("", c), false)


# --- Supermercado ---

func _super(l: Dictionary, lado: int, zc: float) -> void:
	var id_local: String = str(l["id"])
	var prods: Array = l["productos"]
	var metal: StandardMaterial3D = _mat(METAL, Color(0.8, 0.82, 0.86), 0.5)
	var n: int = 0
	for gl in [-2.5, 2.5]:
		_caja(_lp(lado, 6.2, gl, 0.9, zc), Vector3(5.0, 1.8, 0.8), metal)
		for cara in [-1, 1]:
			var lat_cara: float = gl + cara * 0.43
			var lat_pasillo: float = gl + cara * 0.95
			for i in 3:
				if n >= prods.size():
					break
				var prod: Dictionary = prods[n]
				n += 1
				var d: float = 4.6 + i * 1.5
				var c: Color = Color.html(str(prod["color"]))
				for nivel in [0.45, 1.0, 1.55]:
					_producto_caja(_lp(lado, d, lat_cara, nivel, zc), c, Vector3(0.7, 0.32, 0.06))
				_texto(str(prod["nombre"]), _lp(lado, d, lat_cara, 1.95, zc), 34, 0.0, Color.WHITE, true)
				_punto(_lp(lado, d, lat_pasillo, 0.0, zc), "Tomar: %s (%s)" % [str(prod["nombre"]), Estado.dinero(float(prod["precio"]))], _tomar.bind(id_local, prod), 1.1)

	# Carrito en la entrada
	_carrito_prop = Node3D.new()
	_carrito_prop.position = _lp(lado, 1.6, 3.6, 0.0, zc)
	add_child(_carrito_prop)
	var metal2: StandardMaterial3D = _mat("", Color(0.75, 0.77, 0.8))
	var cesta := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.6, 0.32, 0.85)
	cesta.mesh = bm
	cesta.material_override = metal2
	cesta.position = Vector3(0, 0.62, 0)
	_carrito_prop.add_child(cesta)
	_carrito_int = _punto(_lp(lado, 1.6, 3.6, 0.0, zc), "Tomar un carrito", _alternar_carrito, 1.8)

	# Caja con cajero
	_caja(_lp(lado, 1.8, -3.6, 0.5, zc), Vector3(0.9, 1.0, 2.2), _mat("", Color(0.3, 0.32, 0.4)))
	_npc(_lp(lado, 2.9, -3.6, 0.0, zc), lado * PI * 0.5, 0)
	_punto(_lp(lado, 1.0, -3.6, 0.0, zc), "Pagar en la caja", abrir_caja_super.bind(l), 1.8)


func _alternar_carrito() -> void:
	if jugador.tiene_carrito():
		jugador.soltar_carrito()
		_carrito_prop.visible = true
		_carrito_int.texto = "Tomar un carrito"
		ui.toast("Dejaste el carrito.")
	else:
		jugador.tomar_carrito()
		_carrito_prop.visible = false
		_carrito_int.texto = "Devolver el carrito"
		ui.toast("Tienes un carrito. Recorre los pasillos y toma lo que necesites.")
	ui.set_objetivo(_carrito_int)


func _tomar(id_local: String, prod: Dictionary) -> void:
	if not jugador.tiene_carrito():
		ui.toast("Primero toma un carrito en la entrada.")
		return
	Estado.agregar(id_local, str(prod["id"]), str(prod["nombre"]), float(prod["precio"]), 1)
	ui.toast("+1 %s   (en el carrito: %d)" % [str(prod["nombre"]), Estado.cantidad(id_local, str(prod["id"]))])
	ui.actualizar_carrito()


func abrir_caja_super(l: Dictionary) -> void:
	ui.abrir_carrito(str(l["id"]))


# --- Tiendas con encargado ---

func _tienda(l: Dictionary, lado: int, zc: float, cara_y: float) -> void:
	var prods: Array = l["productos"]
	var mostrador: StandardMaterial3D = _mat("", Color.html(str(l["color"])).darkened(0.35))
	_caja(_lp(lado, 6.0, 0.0, 0.5, zc), Vector3(0.8, 1.0, 4.0), mostrador)
	_npc(_lp(lado, 7.3, 0.0, 0.0, zc), -cara_y)
	_punto(_lp(lado, 4.9, 0.0, 0.0, zc), "Hablar con el encargado (hacer pedido)", ui_catalogo.bind(l), 1.9)
	# Estantería decorativa al fondo
	_caja(_lp(lado, 9.6, 0.0, 1.1, zc), Vector3(0.6, 2.2, 8.4), _mat("", Color(0.55, 0.4, 0.28)))
	# Vitrinas con productos
	var pedestal: StandardMaterial3D = _mat("", Color(0.9, 0.9, 0.92))
	for i in prods.size():
		var prod: Dictionary = prods[i]
		var lat: float = 3.9 if i % 2 == 0 else -3.9
		var d: float = 2.2 + int(i / 2) * 2.5
		_caja(_lp(lado, d, lat, 0.45, zc), Vector3(0.9, 0.9, 0.9), pedestal)
		_producto_caja(_lp(lado, d, lat, 1.15, zc), Color.html(str(prod["color"])), Vector3(0.5, 0.5, 0.5))
		_texto("%s\n%s" % [str(prod["nombre"]), Estado.dinero(float(prod["precio"]))], _lp(lado, d, lat, 1.85, zc), 34, 0.0, Color.WHITE, true)
		var hacia_centro: float = -signf(lat) * 0.9
		_punto(_lp(lado, d, lat + hacia_centro, 0.0, zc), "Ver: " + str(prod["nombre"]), ui_producto.bind(l, prod), 1.3)


func ui_catalogo(l: Dictionary) -> void:
	ui.abrir_catalogo(l)


func ui_producto(l: Dictionary, prod: Dictionary) -> void:
	ui.abrir_producto(l, prod)


# --- Cine ---

func _cine(l: Dictionary, lado: int, zc: float, cara_y: float) -> void:
	_caja(_lp(lado, 9.7, 0.0, 2.2, zc), Vector3(0.1, 3.0, 7.0), _luz(Color(0.8, 0.85, 1.0), 0.8), false)
	_texto("CARTELERA", _lp(lado, 9.6, 0.0, 2.2, zc), 90, cara_y, Color(0.1, 0.1, 0.3))
	var butaca: StandardMaterial3D = _mat("", Color(0.6, 0.1, 0.15))
	for fila in 3:
		var d: float = 4.0 + fila * 1.6
		for lat in [-3.6, -2.4, -1.2, 1.2, 2.4, 3.6]:
			_caja(_lp(lado, d, lat, 0.3, zc), Vector3(0.7, 0.6, 0.7), butaca)
			_caja(_lp(lado, d + 0.33, lat, 0.75, zc), Vector3(0.12, 0.7, 0.7), butaca, false)
	_caja(_lp(lado, 1.8, -3.6, 0.5, zc), Vector3(0.9, 1.0, 2.2), _mat("", Color(0.25, 0.15, 0.35)))
	_npc(_lp(lado, 2.9, -3.6, 0.0, zc), -cara_y)
	_punto(_lp(lado, 1.0, -3.6, 0.0, zc), "Hablar con la taquilla (cartelera)", ui_cartelera.bind(l), 1.8)
	_punto(_lp(lado, 3.0, 0.0, 0.0, zc), "Ver la cartelera", ui_cartelera.bind(l), 1.8)


func ui_cartelera(l: Dictionary) -> void:
	ui.abrir_cartelera(l)


# --- Arcade ---

func _arcade(l: Dictionary, lado: int, zc: float, cara_y: float) -> void:
	var juegos: Array = l["juegos"]
	var lats: Array = [-3.6, -1.2, 1.2, 3.6]
	for i in juegos.size():
		var j: Dictionary = juegos[i]
		var c: Color = Color.html(str(j["color"]))
		var lat: float = lats[i]
		_caja(_lp(lado, 8.6, lat, 0.9, zc), Vector3(0.8, 1.8, 0.9), _mat("", c.darkened(0.4)))
		_caja(_lp(lado, 8.18, lat, 1.35, zc), Vector3(0.06, 0.55, 0.7), _luz(c, 1.6), false)
		_texto(str(j["nombre"]), _lp(lado, 8.1, lat, 1.95, zc), 30, cara_y, Color.WHITE, true)
		_punto(_lp(lado, 7.3, lat, 0.0, zc), "Jugar: " + str(j["nombre"]), ui_juego.bind(j), 1.3)
	# Neones del piso
	_caja(_lp(lado, 5.0, 0.0, 0.01, zc), Vector3(0.1, 0.02, 8.0), _luz(Color(0.2, 0.8, 1.0), 1.5), false)


func ui_juego(j: Dictionary) -> void:
	ui.abrir_juego(j)


# --- Local libre ---

func _libre(_l: Dictionary, lado: int, zc: float) -> void:
	var tel: String = str(datos.get("alquiler_contacto", "Escríbenos para alquilar este local."))
	_punto(_lp(lado, 3.0, 0.0, 0.0, zc), "Ver información del local", ui_alquiler.bind(tel), 2.2)


func ui_alquiler(t: String) -> void:
	ui.abrir_alquiler(t)


# ---------- Cada cuadro ----------

func _process(_d: float) -> void:
	if jugador == null or ui == null:
		return
	# Punto de interacción más cercano
	var mejor: Interactuable = null
	var mejor_d: float = 1e9
	var pj: Vector3 = jugador.global_position
	for n in get_tree().get_nodes_in_group("interactuable"):
		var it := n as Interactuable
		if it == null or not it.visible:
			continue
		var dx: float = it.global_position.x - pj.x
		var dz: float = it.global_position.z - pj.z
		var dist: float = sqrt(dx * dx + dz * dz)
		if dist < it.radio and dist < mejor_d:
			mejor = it
			mejor_d = dist
	if mejor != ui.objetivo or (mejor != null and ui._btn_accion.text != mejor.texto):
		ui.set_objetivo(mejor)
	# Dónde estoy
	var nombre: String = "Plaza de entrada" if pj.z > -1.0 else "Pasillo principal"
	var id_local: String = ""
	if absf(pj.x) > 5.0 and pj.z < -1.0 and pj.z > -41.0:
		var lado: int = -1 if pj.x < 0.0 else 1
		var puesto: int = int(floor((-1.0 - pj.z) / 10.0))
		for e in _locales:
			if int(e["lado"]) == lado and int(e["puesto"]) == puesto:
				nombre = str(e["nombre"]).capitalize()
				id_local = str(e["id"])
	ui.set_ubicacion(nombre, id_local)
