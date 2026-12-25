class_name Avatar
extends RefCounted
## Avatares del centro comercial. Cuerpo, peinados y animaciones de Quaternius (CC0).
## La ropa se pinta con un sombreador según la altura del cuerpo (zapatos, pantalón y camisa).

const RUTA := "res://assets/humanos/"
const MANIQUI := "res://assets/personajes/mannequin.glb"

const PIELES: Array[Color] = [
	Color(1.0, 1.0, 1.0), Color(0.93, 0.82, 0.7), Color(0.8, 0.65, 0.5),
	Color(0.62, 0.46, 0.34), Color(0.45, 0.32, 0.23), Color(0.32, 0.22, 0.16),
]
const PELO_NOMBRES: Array[String] = ["Sin pelo", "Rapado", "Corto", "Largo", "Moños", "Rapado fino"]
const PELO_ARCHIVOS: Array[String] = ["", "Hair_Buzzed", "Hair_SimpleParted", "Hair_Long", "Hair_Buns", "Hair_BuzzedFemale"]
const PELO_COLORES: Array[Color] = [
	Color(0.07, 0.06, 0.06), Color(0.3, 0.18, 0.1), Color(0.55, 0.38, 0.2),
	Color(0.9, 0.72, 0.4), Color(0.75, 0.3, 0.12), Color(0.72, 0.72, 0.74),
]
const ROPA_COLORES: Array[Color] = [
	Color(0.8, 0.1, 0.12), Color(0.12, 0.3, 0.75), Color(0.97, 0.8, 0.1), Color(0.15, 0.6, 0.25),
	Color(0.95, 0.95, 0.95), Color(0.08, 0.08, 0.1), Color(0.95, 0.5, 0.1), Color(0.5, 0.25, 0.7),
]
const PANTALON_COLORES: Array[Color] = [
	Color(0.18, 0.28, 0.5), Color(0.08, 0.08, 0.1), Color(0.62, 0.55, 0.4), Color(0.4, 0.4, 0.42),
	Color(0.93, 0.93, 0.93), Color(0.35, 0.22, 0.12), Color(0.28, 0.33, 0.18), Color(0.1, 0.14, 0.3),
]
const ZAPATO_COLORES: Array[Color] = [
	Color(0.06, 0.06, 0.07), Color(0.92, 0.92, 0.92), Color(0.4, 0.25, 0.14), Color(0.8, 0.1, 0.12),
]

static var _biblio: AnimationLibrary


static func config_inicial() -> Dictionary:
	return {"nombre": "", "mujer": false, "piel": 2, "pelo": 2, "pelo_color": 1, "barba": false,
		"camisa": 1, "pantalon": 0, "zapatos": 0, "manga_larga": false}


static func config_al_azar() -> Dictionary:
	return {"nombre": "", "mujer": randi() % 2 == 0, "piel": randi() % 6, "pelo": 1 + randi() % 5,
		"pelo_color": randi() % 6, "barba": randi() % 5 == 0,
		"camisa": randi() % ROPA_COLORES.size(), "pantalon": randi() % PANTALON_COLORES.size(),
		"zapatos": randi() % ZAPATO_COLORES.size(), "manga_larga": randi() % 3 == 0}


static func _cargar(ruta: String) -> Node3D:
	if not ResourceLoader.exists(ruta):
		return null
	var ps := load(ruta) as PackedScene
	if ps == null:
		return null
	return ps.instantiate() as Node3D


static func _idx(cfg: Dictionary, clave: String, tam: int) -> int:
	return clampi(int(cfg.get(clave, 0)), 0, tam - 1)


## Crea el avatar mirando hacia -Z, con los pies en y = 0 y unos 1.8 m de alto.
static func crear(cfg: Dictionary) -> Node3D:
	var mujer: bool = bool(cfg.get("mujer", false))
	var esc: Node3D = _cargar(RUTA + ("Superhero_Female_FullBody.gltf" if mujer else "Superhero_Male_FullBody.gltf"))
	var skel: Skeleton3D = null
	if esc != null:
		skel = esc.find_child("Skeleton3D", true, false) as Skeleton3D
	if esc == null or skel == null:
		if esc != null:
			esc.queue_free()
		return _respaldo(cfg)

	var raiz := Node3D.new()
	esc.rotation.y = PI
	raiz.add_child(esc)

	var textura: Texture2D = null
	var ruta_piel := RUTA + "Piel_%s_Clara.png" % ("Mujer" if mujer else "Hombre")
	if ResourceLoader.exists(ruta_piel):
		textura = load(ruta_piel) as Texture2D
	var manga: float = 0.62 if bool(cfg.get("manga_larga", false)) else 0.34
	var ropa: ShaderMaterial = Sombreadores.ropa(
		ROPA_COLORES[_idx(cfg, "camisa", ROPA_COLORES.size())],
		PANTALON_COLORES[_idx(cfg, "pantalon", PANTALON_COLORES.size())],
		ZAPATO_COLORES[_idx(cfg, "zapatos", ZAPATO_COLORES.size())],
		textura, PIELES[_idx(cfg, "piel", PIELES.size())], manga)
	for mi in esc.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		# Cejas y ojos son piezas pequeñas: se dejan con su material.
		if m.mesh == null or m.get_aabb().size.y < 0.4:
			continue
		m.material_override = ropa

	var ap: AnimationPlayer = _animar(esc, skel)
	if ap != null:
		ap.active = true
		raiz.set_meta("anim", ap)
		ap.tree_entered.connect(func(): _al_entrar(raiz, ap))

	var color_pelo: Color = PELO_COLORES[_idx(cfg, "pelo_color", PELO_COLORES.size())]
	var estilo: int = _idx(cfg, "pelo", PELO_ARCHIVOS.size())
	if PELO_ARCHIVOS[estilo] != "":
		_peinar(skel, PELO_ARCHIVOS[estilo], color_pelo)
	if bool(cfg.get("barba", false)) and not mujer:
		_peinar(skel, "Hair_Beard", color_pelo)
	return raiz


static func _peinar(skel: Skeleton3D, nombre: String, color: Color) -> void:
	var h: Node3D = _cargar(RUTA + nombre + ".gltf")
	if h == null:
		return
	for m in h.find_children("*", "MeshInstance3D", true, false):
		var orig := m as MeshInstance3D
		var mi := MeshInstance3D.new()
		mi.mesh = orig.mesh
		var base: Material = orig.mesh.surface_get_material(0) if orig.mesh != null else null
		if base is BaseMaterial3D:
			var mat := (base as BaseMaterial3D).duplicate() as BaseMaterial3D
			mat.albedo_color = color
			mi.material_override = mat
		_adjuntar(skel, "Head", mi)
	h.free()


static func _adjuntar(skel: Skeleton3D, hueso: String, nodo: Node3D) -> void:
	var idx: int = skel.find_bone(hueso)
	if idx < 0:
		nodo.queue_free()
		return
	var ba := BoneAttachment3D.new()
	ba.bone_name = hueso
	skel.add_child(ba)
	ba.add_child(nodo)
	nodo.transform = skel.get_bone_global_rest(idx).affine_inverse()


## Copia las animaciones del maniquí al esqueleto del personaje (mismos huesos), ajustando las rutas.
static func _biblioteca(ruta: String) -> AnimationLibrary:
	if _biblio != null:
		return _biblio
	var man: Node3D = _cargar(MANIQUI)
	if man == null:
		return null
	var ap_m := man.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var sk_m := man.find_child("Skeleton3D", true, false) as Skeleton3D
	if ap_m == null or sk_m == null:
		man.free()
		return null
	var pref: String = str(ap_m.get_node(ap_m.root_node).get_path_to(sk_m))
	var lib := AnimationLibrary.new()
	for nombre in ap_m.get_animation_list():
		var a: Animation = ap_m.get_animation(nombre).duplicate()
		for t in a.get_track_count():
			var tp: String = str(a.track_get_path(t))
			if tp.begins_with(pref):
				a.track_set_path(t, NodePath(ruta + tp.substr(pref.length())))
		if str(nombre).ends_with("_Loop"):
			a.loop_mode = Animation.LOOP_LINEAR
		lib.add_animation(nombre, a)
	man.free()
	_biblio = lib
	return lib


static func _animar(esc: Node3D, skel: Skeleton3D) -> AnimationPlayer:
	var lib: AnimationLibrary = _biblioteca(str(esc.get_path_to(skel)))
	if lib == null:
		return null
	var ap := AnimationPlayer.new()
	esc.add_child(ap)
	ap.add_animation_library("", lib)
	return ap


static func _al_entrar(raiz: Node, ap: AnimationPlayer) -> void:
	if not is_instance_valid(raiz) or not is_instance_valid(ap):
		return
	var n: String = str(raiz.get_meta("pedida", ""))
	if n != "" and ap.has_animation(n):
		ap.play(n, 0.0)
		raiz.set_meta("activa", n)


## Pide una animación (Idle_Loop, Walk_Loop, Jog_Fwd_Loop, Idle_Talking_Loop, Sitting_Idle_Loop...).
static func animar(raiz: Node, nombre: String, mezcla: float = 0.2) -> void:
	if raiz == null or not raiz.has_meta("anim"):
		return
	var ap := raiz.get_meta("anim") as AnimationPlayer
	if ap == null or not ap.has_animation(nombre):
		return
	raiz.set_meta("pedida", nombre)
	if not ap.is_inside_tree():
		return
	if str(raiz.get_meta("activa", "")) != nombre or not ap.is_playing():
		ap.play(nombre, mezcla)
		raiz.set_meta("activa", nombre)


## Si no se pueden cargar los modelos, un muñeco hecho con cápsulas para que el juego no se caiga.
static func _respaldo(cfg: Dictionary) -> Node3D:
	var raiz := Node3D.new()
	var cuerpo := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.28
	cap.height = 1.5
	cuerpo.mesh = cap
	cuerpo.position.y = 0.85
	var mat := StandardMaterial3D.new()
	mat.albedo_color = ROPA_COLORES[_idx(cfg, "camisa", ROPA_COLORES.size())]
	cuerpo.material_override = mat
	raiz.add_child(cuerpo)
	var cabeza := MeshInstance3D.new()
	var esf := SphereMesh.new()
	esf.radius = 0.16
	esf.height = 0.32
	cabeza.mesh = esf
	cabeza.position.y = 1.68
	var mp := StandardMaterial3D.new()
	mp.albedo_color = Color(0.8, 0.62, 0.48) * PIELES[_idx(cfg, "piel", PIELES.size())]
	cabeza.material_override = mp
	raiz.add_child(cabeza)
	return raiz
