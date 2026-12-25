extends Node3D
## Creador de avatar: elige cuerpo, piel, peinado y ropa, y entra al centro comercial.

var cfg: Dictionary = {}
var _modelo: Node3D
var _giro: float = PI
var _caja: VBoxContainer
var _muestras: Dictionary = {}   # clave -> Array de {btn, sb}
var _etq_pelo: Label
var _fila_barba: Control
var _btn_chico: Button
var _btn_chica: Button
var _btn_corta: Button
var _btn_larga: Button
var _btn_barba: Button


func _ready() -> void:
	if Estado.tiene_avatar():
		cfg = Estado.avatar.duplicate()
	else:
		cfg = Avatar.config_inicial()
	_escena()
	_interfaz()
	_reconstruir()


func _escena() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.07, 0.09, 0.16)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.9, 0.9, 1.0)
	env.ambient_light_energy = 0.8
	we.environment = env
	add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-40, 25, 0)
	sol.light_energy = 0.8
	add_child(sol)
	var cam := Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.15, 4.2), Vector3(0, 0.95, 0))
	cam.current = true
	var base := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 0.9
	cil.bottom_radius = 0.95
	cil.height = 0.06
	base.mesh = cil
	var mb := StandardMaterial3D.new()
	mb.albedo_color = Color(0.15, 0.2, 0.35)
	base.material_override = mb
	base.position = Vector3(-1.0, -0.03, 0)
	add_child(base)


func _reconstruir() -> void:
	if _modelo != null:
		_modelo.queue_free()
	_modelo = Avatar.crear(cfg)
	_modelo.position = Vector3(-1.0, 0, 0)
	_modelo.rotation.y = _giro
	add_child(_modelo)
	Avatar.animar(_modelo, "Idle_Loop")
	_refrescar()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.position.x < get_viewport().get_visible_rect().size.x - 450.0:
			_giro += d.relative.x * 0.01
			if _modelo != null:
				_modelo.rotation.y = _giro


# ---------- Interfaz ----------

func _estilo(c: Color, radio: int = 12, borde: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(radio)
	sb.set_border_width_all(borde)
	sb.border_color = Color(1, 0.9, 0.3)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


func _titulo(t: String) -> void:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", 22)
	l.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
	_caja.add_child(l)


func _boton(texto: String, accion: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(0, 52)
	b.add_theme_font_size_override("font_size", 20)
	b.add_theme_stylebox_override("normal", _estilo(Color(0.16, 0.2, 0.32)))
	b.add_theme_stylebox_override("hover", _estilo(Color(0.22, 0.28, 0.44)))
	b.add_theme_stylebox_override("pressed", _estilo(Color(0.3, 0.38, 0.6)))
	b.add_theme_stylebox_override("focus", _estilo(Color(0.22, 0.28, 0.44)))
	b.pressed.connect(accion)
	return b


func _marcar(b: Button, activo: bool) -> void:
	var c: Color = Color(0.85, 0.65, 0.1) if activo else Color(0.16, 0.2, 0.32)
	b.add_theme_stylebox_override("normal", _estilo(c))
	b.add_theme_stylebox_override("hover", _estilo(c))
	b.add_theme_stylebox_override("focus", _estilo(c))


func _fila_muestras(clave: String, colores: Array, vista: Array = []) -> void:
	var fila := HFlowContainer.new()
	fila.add_theme_constant_override("h_separation", 8)
	fila.add_theme_constant_override("v_separation", 8)
	_caja.add_child(fila)
	var lista: Array = []
	for i in colores.size():
		var c: Color = vista[i] if vista.size() > i else colores[i]
		var b := Button.new()
		b.custom_minimum_size = Vector2(52, 52)
		var sb := _estilo(c, 10, 0)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		b.add_theme_stylebox_override("pressed", sb)
		b.add_theme_stylebox_override("focus", sb)
		b.pressed.connect(_elegir.bind(clave, i))
		fila.add_child(b)
		lista.append({"btn": b, "sb": sb})
	_muestras[clave] = lista


func _elegir(clave: String, i: int) -> void:
	cfg[clave] = i
	_reconstruir()


func _interfaz() -> void:
	var capa := CanvasLayer.new()
	add_child(capa)
	var marco := PanelContainer.new()
	marco.add_theme_stylebox_override("panel", _estilo(Color(0.06, 0.08, 0.14, 0.95), 18))
	capa.add_child(marco)
	marco.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	marco.offset_left = -440
	marco.offset_right = -10
	marco.offset_top = 10
	marco.offset_bottom = -10
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	marco.add_child(col)
	var tit := Label.new()
	tit.text = "Crea tu avatar"
	tit.add_theme_font_size_override("font_size", 30)
	col.add_child(tit)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	_caja = VBoxContainer.new()
	_caja.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_caja.add_theme_constant_override("separation", 8)
	scroll.add_child(_caja)

	_titulo("Nombre")
	var nombre := LineEdit.new()
	nombre.placeholder_text = "Tu nombre"
	nombre.max_length = 16
	nombre.text = str(cfg.get("nombre", ""))
	nombre.custom_minimum_size = Vector2(0, 52)
	nombre.add_theme_font_size_override("font_size", 22)
	nombre.text_changed.connect(_nombre_cambiado)
	_caja.add_child(nombre)

	_titulo("Cuerpo")
	var f1 := HBoxContainer.new()
	f1.add_theme_constant_override("separation", 8)
	_btn_chico = _boton("Chico", _set_cuerpo.bind(false))
	_btn_chica = _boton("Chica", _set_cuerpo.bind(true))
	_btn_chico.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_chica.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	f1.add_child(_btn_chico)
	f1.add_child(_btn_chica)
	_caja.add_child(f1)

	_titulo("Piel")
	var vista_piel: Array = []
	for t in Avatar.PIELES:
		vista_piel.append(Color(0.88, 0.68, 0.52) * t)
	_fila_muestras("piel", Avatar.PIELES, vista_piel)

	_titulo("Peinado")
	var f2 := HBoxContainer.new()
	f2.add_theme_constant_override("separation", 8)
	var ant := _boton("<", _pelo_paso.bind(-1))
	ant.custom_minimum_size = Vector2(64, 52)
	f2.add_child(ant)
	_etq_pelo = Label.new()
	_etq_pelo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_etq_pelo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_etq_pelo.add_theme_font_size_override("font_size", 22)
	f2.add_child(_etq_pelo)
	var sig := _boton(">", _pelo_paso.bind(1))
	sig.custom_minimum_size = Vector2(64, 52)
	f2.add_child(sig)
	_caja.add_child(f2)

	_titulo("Color de pelo")
	_fila_muestras("pelo_color", Avatar.PELO_COLORES)

	_btn_barba = _boton("Barba", _alternar_barba)
	_fila_barba = _btn_barba
	_caja.add_child(_btn_barba)

	_titulo("Camisa")
	_fila_muestras("camisa", Avatar.ROPA_COLORES)
	var f3 := HBoxContainer.new()
	f3.add_theme_constant_override("separation", 8)
	_btn_corta = _boton("Mangas cortas", _set_mangas.bind(false))
	_btn_larga = _boton("Mangas largas", _set_mangas.bind(true))
	_btn_corta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_larga.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	f3.add_child(_btn_corta)
	f3.add_child(_btn_larga)
	_caja.add_child(f3)

	_titulo("Pantalón")
	_fila_muestras("pantalon", Avatar.PANTALON_COLORES)
	_titulo("Zapatos")
	_fila_muestras("zapatos", Avatar.ZAPATO_COLORES)

	var azar := _boton("Al azar", _al_azar)
	_caja.add_child(azar)
	var entrar := _boton("Entrar al centro comercial", _entrar)
	entrar.add_theme_font_size_override("font_size", 24)
	entrar.custom_minimum_size = Vector2(0, 64)
	_marcar(entrar, true)
	col.add_child(entrar)


func _nombre_cambiado(t: String) -> void:
	cfg["nombre"] = t


func _set_cuerpo(mujer: bool) -> void:
	cfg["mujer"] = mujer
	if mujer:
		cfg["barba"] = false
	_reconstruir()


func _set_mangas(larga: bool) -> void:
	cfg["manga_larga"] = larga
	_reconstruir()


func _pelo_paso(dir: int) -> void:
	var n: int = Avatar.PELO_ARCHIVOS.size()
	cfg["pelo"] = (int(cfg.get("pelo", 0)) + dir + n) % n
	_reconstruir()


func _alternar_barba() -> void:
	cfg["barba"] = not bool(cfg.get("barba", false))
	_reconstruir()


func _al_azar() -> void:
	var nombre: String = str(cfg.get("nombre", ""))
	cfg = Avatar.config_al_azar()
	cfg["nombre"] = nombre
	_reconstruir()


func _refrescar() -> void:
	var mujer: bool = bool(cfg.get("mujer", false))
	_marcar(_btn_chico, not mujer)
	_marcar(_btn_chica, mujer)
	_marcar(_btn_corta, not bool(cfg.get("manga_larga", false)))
	_marcar(_btn_larga, bool(cfg.get("manga_larga", false)))
	_fila_barba.visible = not mujer
	_marcar(_btn_barba, bool(cfg.get("barba", false)))
	_btn_barba.text = "Barba: sí" if bool(cfg.get("barba", false)) else "Barba: no"
	_etq_pelo.text = Avatar.PELO_NOMBRES[clampi(int(cfg.get("pelo", 0)), 0, Avatar.PELO_NOMBRES.size() - 1)]
	for clave in _muestras:
		var lista: Array = _muestras[clave]
		for i in lista.size():
			var sb: StyleBoxFlat = lista[i]["sb"]
			sb.set_border_width_all(5 if i == int(cfg.get(clave, 0)) else 0)


func _entrar() -> void:
	var n: String = str(cfg.get("nombre", "")).strip_edges()
	if n == "":
		n = "Chamo"
	cfg["nombre"] = n
	Estado.avatar = cfg.duplicate()
	Estado.guardar()
	get_tree().current_scene.call_deferred("ir_al_centro")
