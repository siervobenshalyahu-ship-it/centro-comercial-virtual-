class_name MiniJuego
extends Control
## Juegos de la tienda arcade. Se juegan tocando la pantalla.
##  - "atrapa": toca las arepas que caen durante 20 segundos.
##  - "topos": toca el cuatro cuando se ilumina.

signal cerrado(puntos: int)

var tipo: String = "atrapa"
var titulo: String = ""
var color: Color = Color(0.95, 0.8, 0.2)

var tiempo: float = 20.0
var puntos: int = 0
var _vivo: bool = true
var _etq: Label
var _caida: Array = []
var _t_nueva: float = 0.0
var _huecos: Array = []
var _activo: int = -1
var _t_hueco: float = 0.0
var _fin: Label


func _estilo(c: Color, radio: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(radio)
	return sb


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var fondo := ColorRect.new()
	fondo.color = Color(0.03, 0.03, 0.09, 0.97)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)

	_etq = Label.new()
	_etq.position = Vector2(24, 14)
	_etq.add_theme_font_size_override("font_size", 30)
	add_child(_etq)

	var salir := Button.new()
	salir.text = "Salir"
	salir.add_theme_font_size_override("font_size", 24)
	add_child(salir)
	salir.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	salir.offset_left = -170
	salir.offset_top = 12
	salir.offset_right = -14
	salir.offset_bottom = 66
	salir.pressed.connect(_salir)

	_fin = Label.new()
	_fin.visible = false
	_fin.add_theme_font_size_override("font_size", 44)
	_fin.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
	_fin.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_fin.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fin.offset_left = -400
	_fin.offset_right = 400
	_fin.offset_top = -60
	_fin.offset_bottom = 60
	add_child(_fin)

	if tipo == "topos":
		_crear_huecos()
	_refrescar()


func _crear_huecos() -> void:
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.offset_top = 70
	add_child(centro)
	var rejilla := GridContainer.new()
	rejilla.columns = 3
	rejilla.add_theme_constant_override("h_separation", 18)
	rejilla.add_theme_constant_override("v_separation", 18)
	centro.add_child(rejilla)
	for i in 9:
		var b := Button.new()
		b.custom_minimum_size = Vector2(130, 130)
		b.add_theme_stylebox_override("normal", _estilo(Color(0.16, 0.18, 0.26), 20))
		b.add_theme_stylebox_override("hover", _estilo(Color(0.16, 0.18, 0.26), 20))
		b.add_theme_stylebox_override("pressed", _estilo(Color(0.3, 0.3, 0.4), 20))
		b.add_theme_stylebox_override("focus", _estilo(Color(0.16, 0.18, 0.26), 20))
		b.pressed.connect(_toca_hueco.bind(i))
		rejilla.add_child(b)
		_huecos.append(b)


func _toca_hueco(i: int) -> void:
	if not _vivo:
		return
	if i == _activo:
		puntos += 1
		_pintar_hueco(i, false)
		_activo = -1
		_refrescar()


func _pintar_hueco(i: int, encendido: bool) -> void:
	var b := _huecos[i] as Button
	var c: Color = color if encendido else Color(0.16, 0.18, 0.26)
	b.add_theme_stylebox_override("normal", _estilo(c, 20))
	b.add_theme_stylebox_override("hover", _estilo(c, 20))
	b.add_theme_stylebox_override("focus", _estilo(c, 20))


func _refrescar() -> void:
	_etq.text = "%s    Puntos: %d    Tiempo: %d" % [titulo, puntos, int(ceilf(maxf(tiempo, 0.0)))]


func _process(delta: float) -> void:
	if not _vivo:
		return
	tiempo -= delta
	if tiempo <= 0.0:
		_terminar()
		return
	if tipo == "topos":
		_t_hueco -= delta
		if _t_hueco <= 0.0:
			if _activo >= 0:
				_pintar_hueco(_activo, false)
			_activo = randi() % 9
			_pintar_hueco(_activo, true)
			_t_hueco = 0.75
	else:
		_t_nueva -= delta
		if _t_nueva <= 0.0:
			_t_nueva = 0.55
			_nueva_arepa()
		var vivas: Array = []
		for b in _caida:
			if is_instance_valid(b):
				var btn := b as Button
				btn.position.y += float(btn.get_meta("v")) * delta
				if btn.position.y > size.y:
					btn.queue_free()
				else:
					vivas.append(btn)
		_caida = vivas
	_refrescar()


func _nueva_arepa() -> void:
	var b := Button.new()
	b.custom_minimum_size = Vector2(96, 96)
	b.size = Vector2(96, 96)
	var c: Color = color.lerp(Color(randf(), randf(), randf()), 0.35)
	b.add_theme_stylebox_override("normal", _estilo(c, 48))
	b.add_theme_stylebox_override("hover", _estilo(c, 48))
	b.add_theme_stylebox_override("pressed", _estilo(c.lightened(0.4), 48))
	b.add_theme_stylebox_override("focus", _estilo(c, 48))
	b.position = Vector2(randf_range(20.0, maxf(40.0, size.x - 120.0)), -100.0)
	b.set_meta("v", randf_range(170.0, 300.0))
	b.pressed.connect(_arepa_tocada.bind(b))
	add_child(b)
	_caida.append(b)


func _arepa_tocada(b: Button) -> void:
	if _vivo:
		puntos += 1
		_refrescar()
	b.queue_free()


func _terminar() -> void:
	_vivo = false
	for b in _caida:
		if is_instance_valid(b):
			(b as Node).queue_free()
	_caida.clear()
	_fin.text = "¡Se acabó el tiempo!\nPuntos: %d" % puntos
	_fin.visible = true
	_refrescar()


func _salir() -> void:
	cerrado.emit(puntos)
	queue_free()
