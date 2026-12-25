class_name Jugador
extends CharacterBody3D
## Tu avatar: se mueve con el joystick y la cámara va detrás (tercera persona).

const CAMINAR := 3.0
const CORRER := 5.0

var modelo: Node3D
var pivote: Node3D
var camara: Camera3D
var yaw: float = 0.0
var pitch: float = -0.28
var distancia: float = 3.8
var entrada: Vector2 = Vector2.ZERO
var bloqueado: bool = false
var carrito: Node3D = null


func _ready() -> void:
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.7
	cs.shape = cap
	cs.position.y = 0.85
	add_child(cs)

	modelo = Avatar.crear(Estado.avatar)
	add_child(modelo)
	Avatar.animar(modelo, "Idle_Loop")

	var nombre := Label3D.new()
	nombre.text = str(Estado.avatar.get("nombre", ""))
	nombre.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	nombre.font_size = 48
	nombre.pixel_size = 0.0045
	nombre.outline_size = 10
	nombre.position = Vector3(0, 2.05, 0)
	nombre.no_depth_test = true
	add_child(nombre)

	pivote = Node3D.new()
	pivote.position = Vector3(0, 1.5, 0)
	add_child(pivote)
	camara = Camera3D.new()
	camara.fov = 70.0
	camara.position = Vector3(0, 0, distancia)
	pivote.add_child(camara)
	camara.current = true


func mirar(rel: Vector2) -> void:
	yaw -= rel.x * 0.006
	pitch = clampf(pitch - rel.y * 0.004, -0.8, 0.15)


func tiene_carrito() -> bool:
	return carrito != null


func tomar_carrito() -> void:
	if carrito != null:
		return
	carrito = Node3D.new()
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.75, 0.77, 0.8)
	metal.metallic = 0.5
	metal.roughness = 0.45
	var cesta := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.6, 0.32, 0.85)
	cesta.mesh = bm
	cesta.material_override = metal
	cesta.position = Vector3(0, 0.62, 0)
	carrito.add_child(cesta)
	var base := MeshInstance3D.new()
	var bb := BoxMesh.new()
	bb.size = Vector3(0.5, 0.05, 0.7)
	base.mesh = bb
	base.material_override = metal
	base.position = Vector3(0, 0.15, 0)
	carrito.add_child(base)
	var mango := MeshInstance3D.new()
	var bh := BoxMesh.new()
	bh.size = Vector3(0.6, 0.05, 0.05)
	mango.mesh = bh
	mango.material_override = metal
	mango.position = Vector3(0, 0.95, 0.42)
	carrito.add_child(mango)
	carrito.position = Vector3(0, 0, -0.95)
	modelo.add_child(carrito)


func soltar_carrito() -> void:
	if carrito != null:
		carrito.queue_free()
		carrito = null


func _physics_process(delta: float) -> void:
	var v: Vector2 = entrada
	var k: Vector2 = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if k.length() > v.length():
		v = k
	if bloqueado:
		v = Vector2.ZERO
	var dir: Vector3 = Vector3(v.x, 0.0, v.y).rotated(Vector3.UP, yaw)
	var correr: bool = v.length() > 0.92
	var rapidez: float = CORRER if correr else CAMINAR
	velocity.x = dir.x * rapidez
	velocity.z = dir.z * rapidez
	if is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= 18.0 * delta
	move_and_slide()

	if dir.length() > 0.1:
		var objetivo: float = atan2(-dir.x, -dir.z)
		modelo.rotation.y = lerp_angle(modelo.rotation.y, objetivo, clampf(delta * 10.0, 0.0, 1.0))
		Avatar.animar(modelo, "Jog_Fwd_Loop" if correr else "Walk_Loop")
	else:
		Avatar.animar(modelo, "Idle_Loop")

	pivote.rotation = Vector3(pitch, yaw, 0.0)
	var desde: Vector3 = pivote.global_position
	var hacia: Vector3 = pivote.global_transform * Vector3(0, 0, distancia)
	var q := PhysicsRayQueryParameters3D.create(desde, hacia, 1, [get_rid()])
	var r: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
	var d: float = distancia
	if not r.is_empty():
		d = maxf(0.6, desde.distance_to(r["position"]) - 0.25)
	camara.position.z = lerpf(camara.position.z, d, clampf(delta * 12.0, 0.0, 1.0))
