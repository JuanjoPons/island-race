class_name Avatar
extends Node3D
## Los ocho pilotos. Al volante, el origen es el del chasis; de pie, el suelo. Miran hacia -Z.

const IDS := ["nora", "laia", "julia", "martina", "marc", "dani", "eric", "alex"]
## Nombre, equipo y apodo
const FICHAS := {
	"nora": ["Nora", "Halcón Racing", "El Halcón"],
	"laia": ["Laia", "Talaiòtics Racing", ""],
	"julia": ["Júlia", "Tortuga Racing", "Tortuga"],
	"martina": ["Martina", "Sargantana Racing", "La Lagartija"],
	"marc": ["Marc", "Menorca Cowboys", ""],
	"dani": ["Dani", "Piratas de Menorca", "El Pirata"],
	"eric": ["Eric", "Culebra Veloz", "La Serp"],
	"alex": ["Alex", "Mustang Speed", ""],
}
## Las carreras guardadas con los pilotos anteriores siguen sirviendo
const ANTERIORES := {"cavall": "alex", "sargantana": "martina", "tortuga": "julia", "milana": "nora", "vaca": "marc", "caixer": "dani", "pagesa": "laia", "foner": "eric"}
## Por vehículo: cadera, centro del volante y su radio, tobillos
const PUESTOS := {
	"buggy": [Vector3(0, 0.375, 0.35), Vector3(0, 0.70, -0.10), 0.165, Vector3(0, 0.06, -0.38)],
	"4x4": [Vector3(-0.34, 0.535, 0.30), Vector3(-0.34, 0.85, -0.12), 0.172, Vector3(-0.34, 0.29, -0.40)],
	"pickup": [Vector3(-0.34, 0.615, 0.28), Vector3(-0.34, 0.93, -0.17), 0.165, Vector3(-0.34, 0.32, -0.44)],
}
const UNA_VEZ := ["saludar", "pulgar_arriba", "decepcion", "victoria"]

var id := "nora"
var _puesto := ""
var _fantasma: Material
var _m: Node3D
var _esq: Skeleton3D
var _ap: AnimationPlayer
var _cara: MeshInstance3D
var _gesto := ""
var _parpadeo := 2.0
var _base := {}                    # Postura al volante de los huesos que se mueven
var _s := Basis()                  # Del esqueleto al avatar

static func actual(a: String) -> String:
	a = ANTERIORES.get(a, a)
	return a if a in IDS else "nora"

func _init(quien := "nora", fantasma: Material = null, puesto := "") -> void:
	id = actual(quien)
	_fantasma = fantasma
	_puesto = puesto
	_m = Detalle.piloto(id)
	_m.rotation.y = PI
	add_child(_m)
	_esq = _m.find_children("*", "Skeleton3D", true, false)[0]
	_ap = _m.find_child("AnimationPlayer", true, false)
	for n in _ap.get_animation_list():
		_ap.get_animation(n).loop_mode = Animation.LOOP_NONE if str(n) in UNA_VEZ else Animation.LOOP_LINEAR
	for mi in _m.find_children("*", "MeshInstance3D", true, false):
		var n := str(mi.name)
		if n.begins_with("Cara"):
			_cara = mi
		mi.visible = not n.begins_with("Casco") if puesto == "" else not n.begins_with("Pelo")
		mi.material_override = fantasma
		if fantasma:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _ready() -> void:
	if _puesto == "":
		_ap.animation_finished.connect(func(_n): animar("reposo", "sonrisa" if _gesto == "alegria" else _gesto))
		# Luz de relleno que solo alcanza al piloto: el sol le queda detrás
		for mi in _m.find_children("*", "MeshInstance3D", true, false):
			mi.layers = 3
		var luz := OmniLight3D.new()
		luz.position = Vector3(0.9, 1.9, -2.4)
		luz.omni_range = 6.0
		luz.light_color = Color("fff1dc")
		luz.light_energy = 2.6 if Detalle.activo else 0.6
		luz.light_cull_mask = 2
		add_child(luz)
		animar("reposo")
	else:
		_sentar()
		set_process(false)

# --- De pie ----------------------------------------------------------------

func animar(cual: String, gesto := "") -> void:
	_gesto = gesto
	_ap.play(cual, 0.3)

func _process(dt: float) -> void:
	_parpadeo -= dt
	if _parpadeo < -0.16:
		_parpadeo = randf_range(1.8, 5.0)
	_forma("parpadeo", sin(clampf(-_parpadeo / 0.16, 0.0, 1.0) * PI) if _parpadeo < 0.0 else 0.0)
	for g in ["sonrisa", "alegria", "tristeza"]:
		var i := _cara.find_blend_shape_by_name(g)
		_cara.set_blend_shape_value(i, move_toward(_cara.get_blend_shape_value(i), 0.9 if g == _gesto else 0.0, dt * 4.0))

func _forma(n: String, v: float) -> void:
	_cara.set_blend_shape_value(_cara.find_blend_shape_by_name(n), v)

# --- Al volante ------------------------------------------------------------

## Los vehículos sencillos llevan el asiento en el centro.
func _sitio() -> Array:
	if Detalle.activo:
		return PUESTOS[_puesto]
	var a: Vector3 = ModeloVehiculo.TIPOS[_puesto].asiento
	return [a + Vector3(0, 0.18, 0.08), a + Vector3(0, 0.455, -0.415), 0.17, a + Vector3(0, -0.12, -0.66)]

func _g(h: String) -> Transform3D:
	return _esq.get_bone_global_pose(_esq.find_bone(h))

func _pon(h: String, padre: Basis, mundo: Basis) -> void:
	_esq.set_bone_pose_rotation(_esq.find_bone(h), (padre.inverse() * mundo).get_rotation_quaternion())

func _sentar() -> void:
	_ap.play("conducir")
	_ap.seek(1.0, true)
	_ap.stop(true)
	_ap.active = false
	var p := _sitio()
	var a_mi := _m.transform * _hasta(_esq)
	_s = a_mi.basis.orthonormalized()
	_m.position += p[0] - a_mi * _g("pelvis").origin
	a_mi = _m.transform * _hasta(_esq)
	var mio := a_mi.affine_inverse()
	# Piernas: del asiento a los pedales
	for l in ["l", "r"]:
		var x := -0.11 if l == "l" else 0.11
		var pie := _g("foot_" + l).basis
		_doblar("pelvis", "thigh_" + l, "calf_" + l, "foot_" + l, mio * (p[3] + Vector3(x, 0, 0)), pie, mio.basis * Vector3(x * 0.6, 1, 0))
	for h in ["clavicle_l", "upperarm_l", "lowerarm_l", "hand_l", "clavicle_r", "upperarm_r", "lowerarm_r", "hand_r", "neck_01", "head"]:
		_base[h] = _g(h)
	# Centro y plano del volante que se imagina la animación
	var a := _g("middle_01_l").origin
	var b := _g("middle_01_r").origin
	_base.centro = (a + b) * 0.5
	for l in ["l", "r"]:
		_base["palma_" + l] = _base["hand_" + l].basis.inverse() * (_g("middle_01_" + l).origin - _base["hand_" + l].origin)
	_base.mio = mio
	girar(0.0)

func _hasta(n: Node3D) -> Transform3D:
	var t := n.transform
	var q := n.get_parent()
	while q != _m:
		t = q.transform * t
		q = q.get_parent()
	return t

## Cadena de dos huesos hasta el destino, con el codo o la rodilla hacia el lado indicado.
func _doblar(padre: String, h1: String, h2: String, h3: String, destino: Vector3, mano: Basis, polo: Vector3) -> void:
	var g0: Transform3D = _base.get(padre, _g(padre))
	var g1: Transform3D = _base.get(h1, _g(h1))
	var g2: Transform3D = _base.get(h2, _g(h2))
	var g3: Transform3D = _base.get(h3, _g(h3))
	var a := g1.origin
	var l1 := a.distance_to(g2.origin)
	var l2 := g2.origin.distance_to(g3.origin)
	var d := destino - a
	var largo := clampf(d.length(), 0.05, (l1 + l2) * 0.995)
	d = d.normalized()
	var lado := (polo - d * polo.dot(d)).normalized()
	var c := clampf((l1 * l1 + largo * largo - l2 * l2) / (2.0 * l1 * largo), -1.0, 1.0)
	var codo := a + d * l1 * c + lado * l1 * sqrt(1.0 - c * c)
	var b1 := Basis(Quaternion((g2.origin - a).normalized(), (codo - a).normalized())) * g1.basis.orthonormalized()
	var b2 := Basis(Quaternion((g3.origin - g2.origin).normalized(), (a + d * largo - codo).normalized())) * g2.basis.orthonormalized()
	_pon(h1, g0.basis.orthonormalized(), b1)
	_pon(h2, b1, b2)
	_pon(h3, b2, mano.orthonormalized())

## Gira el volante con las dos manos y mira hacia la curva. g va de -1 (izquierda) a 1.
func girar(g: float) -> void:
	if _base.is_empty():
		return
	var p := _sitio()
	var mio: Transform3D = _base.mio
	var incl := deg_to_rad(22.0 if Detalle.activo else 45.0)
	var normal := Vector3(0, sin(incl), cos(incl))
	var arriba := Vector3(0, cos(incl), -sin(incl))
	var vuelta := Basis(normal, -g * 0.75)
	for l in ["l", "r"]:
		var s := -1.0 if l == "l" else 1.0
		var agarre: Vector3 = p[1] + vuelta * ((Vector3.RIGHT * s * 0.985 + arriba * 0.17) * p[2])
		var mano: Basis = mio.basis.orthonormalized() * vuelta * _s * _base["hand_" + l].basis.orthonormalized()
		_doblar("clavicle_" + l, "upperarm_" + l, "lowerarm_" + l, "hand_" + l, mio * agarre - mano * _base["palma_" + l], mano, mio.basis * Vector3(s * 0.7, -1.0, 0.25))
	var mira := Basis.from_euler(Vector3(0, -g * 0.45, g * 0.08))
	_pon("head", _base.neck_01.basis.orthonormalized(), mio.basis.orthonormalized() * mira * _s * _base.head.basis.orthonormalized())
