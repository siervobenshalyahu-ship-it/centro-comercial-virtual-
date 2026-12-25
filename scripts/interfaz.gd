class_name Interfaz
extends CanvasLayer
## Controles táctiles, avisos y ventanas (catálogos, carrito, pago de prueba, cartelera, juegos).

signal volver_al_creador

var jugador: Jugador
var objetivo: Interactuable = null
var modal_abierto: bool = false
var local_actual: String = ""

var _stick_id: int = -1
var _look_id: int = -1
var _stick_origen: Vector2 = Vector2.ZERO
var _base: Panel
var _perilla: Panel
var _btn_accion: Button
var _btn_carrito: Button
var _etq_lugar: Label
var _etq_aviso: Label
var _tween: Tween
var _panel: Control = null
var _cantidades: Dictionary = {}
var _total_etq: Label = null


func _ready() -> void:
	layer = 10
	_base = _circulo(90.0, Color(1, 1, 1, 0.10))
	_perilla = _circulo(42.0, Color(1, 1, 1, 0.32))
	_base.visible = false
	_perilla.visible = false

	_etq_lugar = Label.new()
	_etq_lugar.position = Vector2(20, 14)
	_etq_lugar.add_theme_font_size_override("font_size", 26)
	_etq_lugar.add_theme_color_override("font_color", Color(1, 0.9, 0.5))
	_etq_lugar.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_etq_lugar.add_theme_constant_override("outline_size", 8)
	add_child(_etq_lugar)

	var menu := _boton("Menú", abrir_menu)
	add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	menu.offset_left = -150
	menu.offset_top = 12
	menu.offset_right = -14
	menu.offset_bottom = 66

	_btn_carrito = _boton("Carrito (0)", _abrir_carrito_actual)
	add_child(_btn_carrito)
	_btn_carrito.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_btn_carrito.offset_left = -360
	_btn_carrito.offset_top = 12
	_btn_carrito.offset_right = -164
	_btn_carrito.offset_bottom = 66

	_btn_accion = _boton("", _pulsar_accion)
	_btn_accion.visible = false
	_btn_accion.add_theme_font_size_override("font_size", 28)
	add_child(_btn_accion)
	_btn_accion.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_btn_accion.offset_left = -520
	_btn_accion.offset_top = -120
	_btn_accion.offset_right = -24
	_btn_accion.offset_bottom = -34

	_etq_aviso = Label.new()
	_etq_aviso.add_theme_font_size_override("font_size", 26)
	_etq_aviso.add_theme_color_override("font_color", Color.WHITE)
	_etq_aviso.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_etq_aviso.add_theme_constant_override("outline_size", 10)
	_etq_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_etq_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_etq_aviso.modulate.a = 0.0
	add_child(_etq_aviso)
	_etq_aviso.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_etq_aviso.offset_left = -480
	_etq_aviso.offset_right = 480
	_etq_aviso.offset_top = 90
	_etq_aviso.offset_bottom = 190
	actualizar_carrito()


func _process(_d: float) -> void:
	if Input.is_action_just_pressed("ui_accept") and not modal_abierto:
		_pulsar_accion()


# ---------- Utilidades de interfaz ----------

func _estilo(c: Color, radio: int = 14) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(radio)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


func _circulo(radio: float, c: Color) -> Panel:
	var p := Panel.new()
	p.size = Vector2(radio * 2.0, radio * 2.0)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", _estilo(c, int(radio)))
	add_child(p)
	return p


func _boton(texto: String, accion: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(0, 56)
	b.add_theme_font_size_override("font_size", 22)
	b.add_theme_stylebox_override("normal", _estilo(Color(0.16, 0.2, 0.32, 0.92)))
	b.add_theme_stylebox_override("hover", _estilo(Color(0.22, 0.28, 0.44, 0.95)))
	b.add_theme_stylebox_override("pressed", _estilo(Color(0.3, 0.38, 0.6, 1.0)))
	b.add_theme_stylebox_override("focus", _estilo(Color(0.22, 0.28, 0.44, 0.95)))
	if accion.is_valid():
		b.pressed.connect(accion)
	return b


func _etiqueta(texto: String, tam: int = 22, c: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", c)
	return l


## Texto largo que se parte en varias líneas (solo dentro de una columna que fija el ancho).
func _parrafo(texto: String, tam: int = 22, c: Color = Color.WHITE) -> Label:
	var l := _etiqueta(texto, tam, c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func toast(texto: String) -> void:
	_etq_aviso.text = texto
	if _tween != null:
		_tween.kill()
	_etq_aviso.modulate.a = 1.0
	_tween = create_tween()
	_tween.tween_interval(2.6)
	_tween.tween_property(_etq_aviso, "modulate:a", 0.0, 0.6)


func set_ubicacion(nombre: String, id_local: String) -> void:
	_etq_lugar.text = nombre
	if id_local != local_actual:
		local_actual = id_local
		actualizar_carrito()


func set_objetivo(o: Interactuable) -> void:
	objetivo = o
	_btn_accion.visible = o != null and not modal_abierto
	if o != null:
		_btn_accion.text = o.texto


func actualizar_carrito() -> void:
	if _btn_carrito != null:
		_btn_carrito.text = "Carrito (%d)" % Estado.total_articulos(local_actual)


func _pulsar_accion() -> void:
	if objetivo != null and not modal_abierto and objetivo.accion.is_valid():
		objetivo.accion.call()


# ---------- Controles táctiles ----------

func _unhandled_input(event: InputEvent) -> void:
	if modal_abierto or jugador == null:
		return
	var ancho: float = get_viewport().get_visible_rect().size.x
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			if t.position.x < ancho * 0.45 and _stick_id == -1:
				_stick_id = t.index
				_stick_origen = t.position
				_base.position = t.position - _base.size * 0.5
				_perilla.position = t.position - _perilla.size * 0.5
				_base.visible = true
				_perilla.visible = true
			elif t.position.x >= ancho * 0.45 and _look_id == -1:
				_look_id = t.index
		else:
			if t.index == _stick_id:
				_stick_id = -1
				jugador.entrada = Vector2.ZERO
				_base.visible = false
				_perilla.visible = false
			elif t.index == _look_id:
				_look_id = -1
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _stick_id:
			var v: Vector2 = d.position - _stick_origen
			var radio: float = 90.0
			if v.length() > radio:
				v = v.normalized() * radio
			jugador.entrada = v / radio
			_perilla.position = _stick_origen + v - _perilla.size * 0.5
		elif d.index == _look_id:
			jugador.mirar(d.relative)


func _abrir() -> void:
	modal_abierto = true
	_btn_accion.visible = false
	if jugador != null:
		jugador.bloqueado = true
		jugador.entrada = Vector2.ZERO
	_stick_id = -1
	_look_id = -1
	_base.visible = false
	_perilla.visible = false


func cerrar_panel() -> void:
	if _panel != null:
		_panel.queue_free()
		_panel = null
	_cantidades.clear()
	_total_etq = null
	modal_abierto = false
	if jugador != null:
		jugador.bloqueado = false
	_btn_accion.visible = objetivo != null
	actualizar_carrito()


## Ventana modal: devuelve {cont, pie}.
func _modal(titulo: String, ancho: float = 780.0) -> Dictionary:
	if _panel != null:
		_panel.queue_free()
		_panel = null
	_cantidades.clear()
	_total_etq = null
	_abrir()
	var raiz := Control.new()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(raiz)
	var velo := ColorRect.new()
	velo.color = Color(0, 0, 0, 0.62)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(velo)
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(centro)
	var marco := PanelContainer.new()
	marco.custom_minimum_size = Vector2(ancho, 0)
	marco.add_theme_stylebox_override("panel", _estilo(Color(0.07, 0.09, 0.15, 0.98), 18))
	centro.add_child(marco)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 10)
	marco.add_child(caja)
	caja.add_child(_etiqueta(titulo, 30, Color(1, 0.85, 0.3)))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 330)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	caja.add_child(scroll)
	var cont := VBoxContainer.new()
	cont.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cont.add_theme_constant_override("separation", 8)
	scroll.add_child(cont)
	var pie := HBoxContainer.new()
	pie.add_theme_constant_override("separation", 10)
	pie.alignment = BoxContainer.ALIGNMENT_END
	caja.add_child(pie)
	_panel = raiz
	return {"cont": cont, "pie": pie}


func _muestra(c: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = c
	r.custom_minimum_size = Vector2(48, 48)
	return r


# ---------- Menú ----------

func abrir_menu() -> void:
	if modal_abierto:
		return
	var m: Dictionary = _modal("Menú", 560.0)
	var cont: VBoxContainer = m["cont"]
	cont.add_child(_boton("Cambiar mi avatar", _al_creador))
	cont.add_child(_boton("Mis pedidos", abrir_pedidos))
	cont.add_child(_parrafo("Centro Comercial Chamos — versión de prueba. Los pagos y envíos son simulados.", 18, Color(0.7, 0.75, 0.85)))
	(m["pie"] as HBoxContainer).add_child(_boton("Cerrar", cerrar_panel))


func _al_creador() -> void:
	cerrar_panel()
	volver_al_creador.emit()


# ---------- Catálogo de una tienda ----------

func abrir_catalogo(local: Dictionary) -> void:
	var id_local: String = str(local["id"])
	var m: Dictionary = _modal(str(local["nombre"]) + " — catálogo")
	var cont: VBoxContainer = m["cont"]
	var pie: HBoxContainer = m["pie"]
	for p in local["productos"]:
		var prod: Dictionary = p
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", 10)
		fila.add_child(_muestra(Color.html(str(prod["color"]))))
		var nombre := _etiqueta(str(prod["nombre"]), 22)
		nombre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fila.add_child(nombre)
		fila.add_child(_etiqueta(Estado.dinero(float(prod["precio"])), 22, Color(0.6, 1, 0.6)))
		fila.add_child(_boton("-", _cambiar_cant.bind(id_local, prod, -1)))
		var q := _etiqueta(str(Estado.cantidad(id_local, str(prod["id"]))), 24)
		q.custom_minimum_size = Vector2(34, 0)
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		fila.add_child(q)
		_cantidades[str(prod["id"])] = q
		fila.add_child(_boton("+", _cambiar_cant.bind(id_local, prod, 1)))
		cont.add_child(fila)
	_total_etq = _etiqueta("", 24, Color(1, 0.9, 0.5))
	_total_etq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pie.add_child(_total_etq)
	pie.add_child(_boton("Ver pedido y pagar", abrir_carrito.bind(id_local)))
	pie.add_child(_boton("Cerrar", cerrar_panel))
	_refrescar_total(id_local)


func _cambiar_cant(id_local: String, prod: Dictionary, delta: int) -> void:
	Estado.agregar(id_local, str(prod["id"]), str(prod["nombre"]), float(prod["precio"]), delta)
	var q: Label = _cantidades.get(str(prod["id"]))
	if q != null:
		q.text = str(Estado.cantidad(id_local, str(prod["id"])))
	_refrescar_total(id_local)


func _refrescar_total(id_local: String) -> void:
	if _total_etq != null:
		_total_etq.text = "Total: %s (%d artículos)" % [Estado.dinero(Estado.total_precio(id_local)), Estado.total_articulos(id_local)]
	actualizar_carrito()


# ---------- Producto de una vitrina ----------

func abrir_producto(local: Dictionary, prod: Dictionary) -> void:
	var id_local: String = str(local["id"])
	var m: Dictionary = _modal(str(prod["nombre"]), 600.0)
	var cont: VBoxContainer = m["cont"]
	var g := _muestra(Color.html(str(prod["color"])))
	g.custom_minimum_size = Vector2(0, 150)
	cont.add_child(g)
	cont.add_child(_parrafo("Precio: " + Estado.dinero(float(prod["precio"])), 28, Color(0.6, 1, 0.6)))
	cont.add_child(_parrafo("En el pedido: %d" % Estado.cantidad(id_local, str(prod["id"])), 22))
	cont.add_child(_parrafo("Vendido por " + str(local["nombre"]).capitalize() + ". Para pedir, habla con el encargado o agrégalo aquí.", 18, Color(0.7, 0.75, 0.85)))
	var pie: HBoxContainer = m["pie"]
	pie.add_child(_boton("Agregar al pedido", _agregar_y_reabrir.bind(local, prod)))
	pie.add_child(_boton("Ver pedido y pagar", abrir_carrito.bind(id_local)))
	pie.add_child(_boton("Cerrar", cerrar_panel))


func _agregar_y_reabrir(local: Dictionary, prod: Dictionary) -> void:
	Estado.agregar(str(local["id"]), str(prod["id"]), str(prod["nombre"]), float(prod["precio"]), 1)
	toast("Agregado: " + str(prod["nombre"]))
	abrir_producto(local, prod)


# ---------- Carrito y pago de prueba ----------

func _abrir_carrito_actual() -> void:
	if modal_abierto:
		return
	if local_actual == "":
		toast("Entra a una tienda para armar tu pedido.")
		return
	abrir_carrito(local_actual)


func abrir_carrito(id_local: String) -> void:
	var m: Dictionary = _modal("Tu pedido")
	var cont: VBoxContainer = m["cont"]
	var pie: HBoxContainer = m["pie"]
	var hay := false
	for l in Estado.carrito:
		var linea: Dictionary = l
		if str(linea["local"]) != id_local:
			continue
		hay = true
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", 10)
		var nombre := _etiqueta("%d × %s" % [int(linea["cant"]), str(linea["nombre"])], 22)
		nombre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fila.add_child(nombre)
		fila.add_child(_etiqueta(Estado.dinero(float(linea["precio"]) * int(linea["cant"])), 22, Color(0.6, 1, 0.6)))
		fila.add_child(_boton("Quitar", _quitar_linea.bind(id_local, linea)))
		cont.add_child(fila)
	if not hay:
		cont.add_child(_parrafo("Tu pedido está vacío.", 24))
	pie.add_child(_etiqueta("Total: " + Estado.dinero(Estado.total_precio(id_local)), 26, Color(1, 0.9, 0.5)))
	var esp := Control.new()
	esp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pie.add_child(esp)
	if hay:
		pie.add_child(_boton("Pagar (prueba)", abrir_pago.bind(id_local)))
	pie.add_child(_boton("Cerrar", cerrar_panel))


func _quitar_linea(id_local: String, linea: Dictionary) -> void:
	Estado.agregar(id_local, str(linea["id"]), str(linea["nombre"]), float(linea["precio"]), -int(linea["cant"]))
	abrir_carrito(id_local)


func abrir_pago(id_local: String) -> void:
	var m: Dictionary = _modal("Entrega y pago", 700.0)
	var cont: VBoxContainer = m["cont"]
	var pie: HBoxContainer = m["pie"]
	cont.add_child(_parrafo("PAGO DE PRUEBA: no se cobra nada y no se pide ningún dato de tarjeta. Es solo para probar cómo funcionará el centro comercial.", 20, Color(1, 0.8, 0.3)))
	cont.add_child(_parrafo("Nombre de quien recibe", 20))
	var nombre := LineEdit.new()
	nombre.text = str(Estado.avatar.get("nombre", ""))
	nombre.custom_minimum_size = Vector2(0, 52)
	nombre.add_theme_font_size_override("font_size", 22)
	cont.add_child(nombre)
	cont.add_child(_parrafo("Dirección de entrega (llega a la puerta de tu casa)", 20))
	var dir := LineEdit.new()
	dir.placeholder_text = "Calle, casa o edificio, ciudad"
	dir.custom_minimum_size = Vector2(0, 52)
	dir.add_theme_font_size_override("font_size", 22)
	cont.add_child(dir)
	cont.add_child(_parrafo("Total a pagar: " + Estado.dinero(Estado.total_precio(id_local)), 26, Color(1, 0.9, 0.5)))
	pie.add_child(_boton("Volver", abrir_carrito.bind(id_local)))
	pie.add_child(_boton("Confirmar pedido", _confirmar.bind(id_local, nombre, dir)))


func _confirmar(id_local: String, nombre: LineEdit, dir: LineEdit) -> void:
	if dir.text.strip_edges() == "":
		toast("Escribe la dirección de entrega.")
		return
	var n: String = nombre.text.strip_edges()
	if n == "":
		n = "Cliente"
	var p: Dictionary = Estado.confirmar_pedido(id_local, n, dir.text.strip_edges())
	if id_local == "super" and jugador != null:
		jugador.soltar_carrito()
	var m: Dictionary = _modal("¡Pedido confirmado!", 640.0)
	var cont: VBoxContainer = m["cont"]
	cont.add_child(_parrafo("Pedido #%d" % int(p["numero"]), 30, Color(0.6, 1, 0.6)))
	cont.add_child(_parrafo("Total: " + Estado.dinero(float(p["total"])), 24))
	cont.add_child(_parrafo("Lo llevaremos a: " + str(p["direccion"]), 22))
	cont.add_child(_parrafo("(Simulación: en la versión real, el encargado de la tienda prepara tu pedido y lo recibes en la puerta de tu casa.)", 18, Color(0.7, 0.75, 0.85)))
	(m["pie"] as HBoxContainer).add_child(_boton("Listo", cerrar_panel))


func abrir_pedidos() -> void:
	var m: Dictionary = _modal("Mis pedidos")
	var cont: VBoxContainer = m["cont"]
	if Estado.pedidos.is_empty():
		cont.add_child(_parrafo("Todavía no has hecho pedidos.", 24))
	for i in range(Estado.pedidos.size() - 1, -1, -1):
		var p: Dictionary = Estado.pedidos[i]
		cont.add_child(_parrafo("#%d — %s — %s (prueba)" % [int(p["numero"]), str(p["local"]), Estado.dinero(float(p["total"]))], 22))
	(m["pie"] as HBoxContainer).add_child(_boton("Cerrar", cerrar_panel))


# ---------- Cine, locales libres y arcade ----------

func abrir_cartelera(local: Dictionary) -> void:
	var m: Dictionary = _modal(str(local["nombre"]) + " — cartelera")
	var cont: VBoxContainer = m["cont"]
	for f in local["cartelera"]:
		var peli: Dictionary = f
		cont.add_child(_parrafo(str(peli["titulo"]), 26, Color(1, 0.9, 0.5)))
		cont.add_child(_parrafo(str(peli["detalle"]), 20, Color(0.75, 0.8, 0.9)))
	(m["pie"] as HBoxContainer).add_child(_boton("Cerrar", cerrar_panel))


func abrir_alquiler(texto: String) -> void:
	var m: Dictionary = _modal("Local disponible", 620.0)
	var cont: VBoxContainer = m["cont"]
	cont.add_child(_parrafo("Este local se alquila para que una tienda ofrezca sus productos aquí, con su propio encargado y vitrinas.", 24))
	cont.add_child(_parrafo(texto, 22, Color(1, 0.9, 0.5)))
	(m["pie"] as HBoxContainer).add_child(_boton("Cerrar", cerrar_panel))


func abrir_juego(juego: Dictionary) -> void:
	if modal_abierto:
		return
	_abrir()
	var mj := MiniJuego.new()
	mj.tipo = "topos" if str(juego["id"]) == "topos" else "atrapa"
	mj.titulo = str(juego["nombre"])
	mj.color = Color.html(str(juego["color"]))
	mj.cerrado.connect(_juego_cerrado)
	add_child(mj)
	_panel = mj


func _juego_cerrado(puntos: int) -> void:
	_panel = null
	cerrar_panel()
	toast("Terminaste con %d puntos." % puntos)
