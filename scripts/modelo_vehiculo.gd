class_name ModeloVehiculo
extends Node3D
## Los tres vehículos, de diseño propio, con su piloto. Miran hacia -Z.

const GRAFITO := Color("24292d")
const NARANJA := Color("ff7a1a")
const LUZ := Color("fff4d8")
const PILOTO_ROJO := Color("ff2a1a")
const IDS := ["buggy", "4x4", "pickup"]
## via: semiancho; ejes: posición de los ejes; asiento: posición del piloto; llanta: color
const TIPOS := {
	"buggy": {"radio": 0.52, "via": 0.98, "ejes": [-1.28, 1.22], "asiento": Vector3(0, 0.2, 0.3), "color": Color("d8281c"), "llanta": Color("d8281c")},
	"4x4": {"radio": 0.54, "via": 0.94, "ejes": [-1.34, 1.24], "asiento": Vector3(0, 0.3, 0.28), "color": Color("7d8f62"), "llanta": Color("59626a")},
	"pickup": {"radio": 0.56, "via": 0.98, "ejes": [-1.5, 1.42], "asiento": Vector3(0, 0.32, 0.1), "color": Color("f0a818"), "llanta": Color("3c444b")},
}

var ruedas: Array[Node3D] = []
var ejes: Array[Vector3] = []
var radio := 0.52
var chasis := Node3D.new()
var piloto: Avatar
var _d: Dictionary

func _init(tipo := "buggy", avatar := "nora", fantasma: Material = null, color := Color.TRANSPARENT) -> void:
	if tipo == "":
		return
	_d = TIPOS[tipo]
	if color.a > 0.0:
		_d = _d.duplicate()
		_d.color = color
	radio = _d.radio
	add_child(chasis)
	if Detalle.activo:
		_detallado(tipo, avatar, fantasma, color)
		return
	var pintura := ConstructorMalla.new()
	var mate := ConstructorMalla.new()
	var luces := ConstructorMalla.new()
	match tipo:
		"buggy": _buggy(pintura, mate, luces)
		"4x4": _todoterreno(pintura, mate, luces)
		"pickup": _pickup(pintura, mate, luces)
	var m_pint := ConstructorMalla.material(0.32, 0.1)
	var m_mate := ConstructorMalla.material(0.75, 0.1)
	var m_luz := ConstructorMalla.material(0.4)
	m_luz.emission_enabled = true
	m_luz.emission = Color.WHITE
	m_luz.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	for par in [[pintura, m_pint], [mate, m_mate], [luces, m_luz]]:
		_nodo(chasis, par[0].malla(fantasma if fantasma else par[1]), fantasma != null)
	if avatar != "":
		piloto = Avatar.new(avatar, fantasma, tipo)
		chasis.add_child(piloto)
	else:
		# Piloto esquemático, para los rivales en el móvil
		var b := ConstructorMalla.new()
		_monigote(b, color.darkened(0.3))
		_nodo(chasis, b.malla(m_mate), false)
	var rueda := _rueda(fantasma if fantasma else m_mate)
	var rep := _nodo(chasis, rueda, fantasma != null)
	match tipo:
		"buggy": rep.transform = Transform3D(Basis(Vector3.FORWARD, PI / 2).scaled(Vector3.ONE * 0.78), Vector3(0, 0.84, 1.36))
		"4x4": rep.transform = Transform3D(Basis(Vector3.UP, PI / 2).scaled(Vector3.ONE * 0.8), Vector3(0, 0.62, 2.02))
		"pickup": rep.transform = Transform3D(Basis(Vector3.FORWARD, PI / 2).scaled(Vector3.ONE * 0.8), Vector3(0, 0.86, 1.62))
	for z in _d.ejes:
		for x in [-_d.via, _d.via]:
			var eje := Node3D.new()
			eje.position = Vector3(x, 0, z)
			ejes.append(eje.position)
			add_child(eje)
			_nodo(eje, rueda, fantasma != null)
			ruedas.append(eje)

func _monigote(b: ConstructorMalla, traje: Color) -> void:
	var a: Vector3 = _d.asiento
	b.bola(a + Vector3(0, 0.45, 0.1), Vector3(0.25, 0.34, 0.18), traje, 3, 0.0, 4, 6)
	b.bola(a + Vector3(0, 0.95, 0.05), Vector3(0.17, 0.19, 0.19), traje.lightened(0.15), 4, 0.0, 5, 8)

## Coche de una sola pieza, con un piloto esquemático, para verlo de lejos.
static func silueta(tipo: String, color: Color, traje: Color) -> Mesh:
	var m := ModeloVehiculo.new("", "")
	m._d = TIPOS[tipo].duplicate()
	m._d.color = color
	m.radio = m._d.radio
	var b := ConstructorMalla.new()
	match tipo:
		"buggy": m._buggy(b, b, b)
		"4x4": m._todoterreno(b, b, b)
		"pickup": m._pickup(b, b, b)
	m._monigote(b, traje)
	for z in m._d.ejes:
		for x in [-m._d.via, m._d.via]:
			b.tubo(Vector3(x - 0.19, 0, z), Vector3(x + 0.19, 0, z), m.radio, m.radio, Color("2b2421"), 12)
			b.tubo(Vector3(x - 0.2, 0, z), Vector3(x + 0.2, 0, z), 0.27, 0.27, Color("6a6f73"), 8)
	m.free()
	return b.malla(ConstructorMalla.material(0.6, 0.05))

func _detallado(tipo: String, avatar: String, fantasma: Material, color: Color) -> void:
	var m := Detalle.coche(tipo)
	var c := _nodo(chasis, m.cuerpo, fantasma != null)
	c.material_override = fantasma
	if color.a > 0.0:
		Detalle.pintar(c, tipo, color)
	piloto = Avatar.new(avatar, fantasma, tipo)
	chasis.add_child(piloto)
	for z in _d.ejes:
		for x in [-_d.via, _d.via]:
			var eje := Node3D.new()
			eje.position = Vector3(x, 0, z)
			ejes.append(eje.position)
			add_child(eje)
			var giro := Node3D.new()
			eje.add_child(giro)
			var r := _nodo(giro, m.rueda, fantasma != null)
			r.material_override = fantasma
			if x < 0.0:
				r.rotation.y = PI
			ruedas.append(eje)

func _asiento(mate: ConstructorMalla) -> void:
	var a: Vector3 = _d.asiento
	mate.caja(a + Vector3(0, 0.02, 0.02), Vector3(0.52, 0.12, 0.46), GRAFITO.lightened(0.08))
	mate.caja(a + Vector3(0, 0.36, 0.29), Vector3(0.52, 0.72, 0.1), GRAFITO.lightened(0.08))
	mate.tubo(a + Vector3(0, 0.44, -0.43), a + Vector3(0, 0.47, -0.4), 0.17, 0.17, GRAFITO, 10)

func _buggy(pintura: ConstructorMalla, mate: ConstructorMalla, luces: ConstructorMalla) -> void:
	var color: Color = _d.color
	var S := ConstructorMalla.sec
	_asiento(mate)
	# Bañera y bajos
	mate.loft([S.call(-1.7, 0.02, 0.2, 0.28, 0.4), S.call(-1.1, -0.14, 0.22, 0.5, 0.58), S.call(1.0, -0.14, 0.24, 0.62, 0.7), S.call(1.6, 0.08, 0.26, 0.42, 0.5)], GRAFITO)
	# Capó en cuña con nervio central
	pintura.loft([S.call(-1.82, 0.14, 0.26, 0.3, 0.24), S.call(-1.2, 0.18, 0.5, 0.52, 0.4), S.call(-0.55, 0.2, 0.66, 0.66, 0.52)], color)
	mate.loft([S.call(-1.45, 0.36, 0.435, 0.12, 0.09), S.call(-0.6, 0.6, 0.71, 0.22, 0.17)], GRAFITO)
	# Costados y aletas traseras
	for x in [-1.0, 1.0]:
		pintura.loft([S.call(-0.55, 0.2, 0.62, 0.05, 0.04, x * 0.66), S.call(0.25, 0.16, 0.44, 0.07, 0.05, x * 0.74), S.call(0.75, 0.22, 0.72, 0.09, 0.07, x * 0.7)], color)
		pintura.loft([S.call(0.72, 0.4, 0.74, 0.12, 0.08, x * 0.62), S.call(1.3, 0.58, 0.86, 0.16, 0.1, x * 0.6), S.call(1.82, 0.6, 0.74, 0.1, 0.06, x * 0.52)], color)
		# Aletas delanteras
		mate.loft([S.call(-1.78, 0.6, 0.64, 0.17, 0.15, x * 0.98), S.call(-1.3, 0.68, 0.74, 0.21, 0.19, x * 0.98), S.call(-0.82, 0.6, 0.64, 0.17, 0.15, x * 0.98)], GRAFITO)
		# Brazos y amortiguadores
		for z in [-1.28, 1.22]:
			mate.tubo(Vector3(x * 0.4, -0.02, z), Vector3(x * 0.84, 0.0, z), 0.05, 0.04, GRAFITO)
			mate.tubo(Vector3(x * 0.76, 0.03, z + 0.1), Vector3(x * 0.5, 0.58, z + 0.12), 0.075, 0.075, NARANJA)
		# Jaula
		var a := Vector3(x * 0.56, 0.6, -0.6)
		var b := Vector3(x * 0.5, 1.62, -0.02)
		var d := Vector3(x * 0.5, 1.58, 0.72)
		var e := Vector3(x * 0.52, 0.72, 1.45)
		for par in [[a, b], [b, d], [d, e], [d, Vector3(x * 0.64, 0.5, 0.62)], [b, Vector3(x * 0.68, 0.5, 0.2)]]:
			mate.tubo(par[0], par[1], 0.035, 0.035, GRAFITO)
		luces.caja(Vector3(x * 0.3, 0.3, -1.68), Vector3(0.2, 0.07, 0.12), LUZ)
		luces.caja(Vector3(x * 0.52, 0.68, 1.84), Vector3(0.12, 0.08, 0.04), PILOTO_ROJO)
	# Travesaños, techo, barra de luces y defensas
	for q in [Vector3(0.5, 1.62, -0.02), Vector3(0.5, 1.58, 0.72), Vector3(0.52, 0.72, 1.45)]:
		mate.tubo(Vector3(-q.x, q.y, q.z), q, 0.035, 0.035, GRAFITO)
	mate.caja(Vector3(0, 1.70, -0.02), Vector3(0.86, 0.09, 0.08), GRAFITO)
	luces.caja(Vector3(0, 1.70, -0.065), Vector3(0.8, 0.05, 0.02), LUZ)
	mate.tubo(Vector3(-0.42, 0.1, -1.92), Vector3(0.42, 0.1, -1.92), 0.045, 0.045, GRAFITO)
	mate.tubo(Vector3(-0.3, 0.34, -1.9), Vector3(0.3, 0.34, -1.9), 0.035, 0.035, GRAFITO)
	for x in [-0.3, 0.3]:
		mate.tubo(Vector3(x, 0.1, -1.92), Vector3(x, 0.34, -1.9), 0.035, 0.035, GRAFITO)
		mate.tubo(Vector3(x, 0.12, -1.92), Vector3(x, 0.14, -1.6), 0.035, 0.035, GRAFITO)
	mate.caja(Vector3(0, 0.45, 1.25), Vector3(0.62, 0.42, 0.6), GRAFITO.lightened(0.05))
	pintura.loft([S.call(1.0, 0.62, 0.7, 0.36, 0.32), S.call(1.72, 0.5, 0.58, 0.34, 0.3)], color)
	pintura.loft([S.call(1.72, 0.3, 0.58, 0.38, 0.34), S.call(1.78, 0.32, 0.54, 0.36, 0.32)], color)

func _bajos(mate: ConstructorMalla, z0: float, z1: float) -> void:
	mate.caja(Vector3(0, 0.12, (z0 + z1) * 0.5), Vector3(1.0, 0.24, z1 - z0), GRAFITO)
	for z in _d.ejes:
		mate.tubo(Vector3(-_d.via, 0.0, z), Vector3(_d.via, 0.0, z), 0.07, 0.07, GRAFITO)
		for x in [-1.0, 1.0]:
			mate.tubo(Vector3(x * 0.7, 0.02, z + 0.12), Vector3(x * 0.52, 0.5, z + 0.12), 0.075, 0.075, NARANJA)

func _aleta(mate: ConstructorMalla, x: float, z: float, alto: float) -> void:
	# Paso de rueda en cinco tramos
	var puntos := [Vector2(-0.68, alto - 0.36), Vector2(-0.48, alto), Vector2(0.48, alto), Vector2(0.68, alto - 0.36)]
	for k in 3:
		var a: Vector2 = puntos[k]
		var b: Vector2 = puntos[k + 1]
		var d := (b - a).normalized()
		var nor := Vector2(-d.y, d.x) * 0.07
		var s0 := []
		var s1 := []
		for q in [a, b, b + nor, a + nor]:
			s0.append(Vector3(x - 0.24, q.y, z + q.x))
			s1.append(Vector3(x + 0.24, q.y, z + q.x))
		mate.loft([s0, s1], GRAFITO)

func _todoterreno(pintura: ConstructorMalla, mate: ConstructorMalla, luces: ConstructorMalla) -> void:
	var color: Color = _d.color
	var S := ConstructorMalla.sec
	_bajos(mate, -1.8, 1.75)
	_asiento(mate)
	# Morro recto y capó con toma central
	pintura.loft([S.call(-1.86, 0.24, 0.72, 0.66, 0.62), S.call(-0.5, 0.24, 0.82, 0.72, 0.68)], color)
	pintura.loft([S.call(-1.6, 0.74, 0.8, 0.3, 0.24), S.call(-0.7, 0.8, 0.89, 0.34, 0.28)], color.lightened(0.08))
	mate.caja(Vector3(0, 0.5, -1.88), Vector3(1.16, 0.32, 0.06), GRAFITO)
	for k in 5:
		mate.caja(Vector3(-0.3 + k * 0.15, 0.5, -1.92), Vector3(0.05, 0.24, 0.04), Color("5b646b"))
	for x in [-1.0, 1.0]:
		luces.tubo(Vector3(x * 0.5, 0.52, -1.95), Vector3(x * 0.5, 0.52, -1.9), 0.11, 0.11, LUZ, 12)
		luces.caja(Vector3(x * 0.64, 0.62, 1.76), Vector3(0.1, 0.2, 0.05), PILOTO_ROJO)
		# Costados bajos y caja trasera
		pintura.loft([S.call(-0.5, 0.24, 0.62, 0.05, 0.05, x * 0.68), S.call(0.5, 0.24, 0.62, 0.05, 0.05, x * 0.68), S.call(0.75, 0.24, 0.84, 0.05, 0.05, x * 0.68), S.call(1.72, 0.3, 0.84, 0.05, 0.05, x * 0.68)], color)
		mate.tubo(Vector3(x * 0.8, 0.14, -0.62), Vector3(x * 0.8, 0.14, 0.56), 0.06, 0.06, GRAFITO)
		for z in _d.ejes:
			_aleta(mate, x * 0.88, z, 0.66)
		# Arco y parabrisas
		for par in [[Vector3(x * 0.64, 0.8, -0.5), Vector3(x * 0.58, 1.72, -0.18)], [Vector3(x * 0.58, 1.72, -0.18), Vector3(x * 0.58, 1.72, 0.78)], [Vector3(x * 0.58, 1.72, 0.78), Vector3(x * 0.66, 0.8, 0.82)], [Vector3(x * 0.58, 1.72, 0.78), Vector3(x * 0.64, 0.82, 1.6)]]:
			mate.tubo(par[0], par[1], 0.045, 0.045, GRAFITO)
		mate.caja(Vector3(x * 0.92, 0.98, -0.42), Vector3(0.2, 0.16, 0.06), GRAFITO)
	for q in [Vector3(0.58, 1.72, -0.18), Vector3(0.58, 1.72, 0.78), Vector3(0.64, 0.82, -0.5)]:
		mate.tubo(Vector3(-q.x, q.y, q.z), q, 0.045, 0.045, GRAFITO)
	pintura.caja(Vector3(0, 0.56, 1.72), Vector3(1.36, 0.5, 0.06), color)
	mate.caja(Vector3(0, 0.36, 1.2), Vector3(1.28, 0.06, 1.0), GRAFITO)
	# Equipaje: nevera y bolsa
	mate.caja(Vector3(-0.3, 0.58, 1.3), Vector3(0.5, 0.36, 0.4), NARANJA.darkened(0.1))
	mate.caja(Vector3(0.32, 0.55, 1.3), Vector3(0.46, 0.3, 0.5), Color("e9d8b4"))
	luces.caja(Vector3(0, 1.82, -0.24), Vector3(0.96, 0.08, 0.05), LUZ)
	mate.caja(Vector3(0, 1.82, -0.18), Vector3(1.02, 0.12, 0.08), GRAFITO)
	# Paragolpes y tubo de admisión
	mate.caja(Vector3(0, 0.2, -2.0), Vector3(1.5, 0.2, 0.2), GRAFITO)
	mate.tubo(Vector3(-0.3, 0.28, -2.04), Vector3(-0.3, 0.62, -2.0), 0.035, 0.035, GRAFITO)
	mate.tubo(Vector3(0.3, 0.28, -2.04), Vector3(0.3, 0.62, -2.0), 0.035, 0.035, GRAFITO)
	mate.tubo(Vector3(-0.32, 0.62, -2.0), Vector3(0.32, 0.62, -2.0), 0.035, 0.035, GRAFITO)
	mate.tubo(Vector3(0.74, 0.7, -0.8), Vector3(0.7, 1.7, -0.3), 0.05, 0.05, GRAFITO)
	mate.caja(Vector3(0.7, 1.74, -0.34), Vector3(0.13, 0.13, 0.2), GRAFITO)

func _pickup(pintura: ConstructorMalla, mate: ConstructorMalla, luces: ConstructorMalla) -> void:
	var color: Color = _d.color
	var S := ConstructorMalla.sec
	_bajos(mate, -2.0, 2.1)
	_asiento(mate)
	pintura.loft([S.call(-2.08, 0.28, 0.76, 0.6, 0.56), S.call(-1.9, 0.26, 0.86, 0.72, 0.64), S.call(-0.72, 0.26, 0.98, 0.76, 0.7)], color)
	mate.caja(Vector3(0, 0.56, -2.1), Vector3(0.9, 0.3, 0.08), GRAFITO)
	for x in [-1.0, 1.0]:
		luces.caja(Vector3(x * 0.56, 0.66, -2.02), Vector3(0.2, 0.12, 0.12), LUZ)
		luces.tubo(Vector3(x * 0.24, 0.62, -2.3), Vector3(x * 0.24, 0.62, -2.22), 0.12, 0.12, LUZ, 12)
		luces.caja(Vector3(x * 0.66, 0.62, 2.13), Vector3(0.1, 0.24, 0.05), PILOTO_ROJO)
		# Puerta abierta por arriba y cajón de carga
		pintura.loft([S.call(-0.72, 0.26, 0.94, 0.05, 0.05, x * 0.72), S.call(0.62, 0.26, 0.98, 0.05, 0.05, x * 0.72)], color)
		mate.caja(Vector3(x * 0.745, 0.34, -0.05), Vector3(0.06, 0.16, 1.3), GRAFITO)
		pintura.loft([S.call(0.62, 0.3, 0.98, 0.05, 0.05, x * 0.72), S.call(2.08, 0.34, 0.88, 0.05, 0.05, x * 0.72)], color)
		mate.tubo(Vector3(x * 0.86, 0.12, -0.8), Vector3(x * 0.86, 0.12, 0.7), 0.06, 0.06, GRAFITO)
		for z in _d.ejes:
			_aleta(mate, x * 0.9, z, 0.7)
		# Montantes de la cabina, sin cristales para que se vea al piloto
		for par in [[Vector3(x * 0.68, 0.96, -0.74), Vector3(x * 0.6, 1.76, -0.32)], [Vector3(x * 0.6, 1.76, 0.56), Vector3(x * 0.68, 0.96, 0.62)]]:
			mate.tubo(par[0], par[1], 0.055, 0.055, GRAFITO)
		mate.tubo(Vector3(x * 0.6, 0.94, 0.72), Vector3(x * 0.6, 1.5, 0.9), 0.045, 0.045, GRAFITO)
		mate.caja(Vector3(x * 0.92, 1.1, -0.5), Vector3(0.22, 0.17, 0.07), GRAFITO)
	mate.tubo(Vector3(-0.6, 1.5, 0.9), Vector3(0.6, 1.5, 0.9), 0.045, 0.045, GRAFITO)
	pintura.loft([S.call(-0.36, 1.74, 1.8, 0.64, 0.58), S.call(0.6, 1.74, 1.82, 0.64, 0.58)], color)
	pintura.caja(Vector3(0, 0.6, 2.1), Vector3(1.44, 0.52, 0.06), color)
	mate.caja(Vector3(0, 0.42, 1.36), Vector3(1.36, 0.06, 1.44), GRAFITO)
	mate.caja(Vector3(0, 0.94, -0.72), Vector3(1.36, 0.05, 0.08), GRAFITO)
	mate.caja(Vector3(0, 1.88, -0.3), Vector3(1.1, 0.12, 0.1), GRAFITO)
	luces.caja(Vector3(0, 1.88, -0.36), Vector3(1.02, 0.07, 0.03), LUZ)
	# Defensa delantera
	mate.caja(Vector3(0, 0.24, -2.2), Vector3(1.6, 0.24, 0.2), GRAFITO)
	for x in [-0.62, -0.4, 0.4, 0.62]:
		mate.tubo(Vector3(x, 0.3, -2.24), Vector3(x, 0.8, -2.2), 0.035, 0.035, GRAFITO)
	mate.tubo(Vector3(-0.64, 0.8, -2.2), Vector3(0.64, 0.8, -2.2), 0.04, 0.04, GRAFITO)

func _nodo(padre: Node3D, m: Mesh, fantasma: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	if fantasma:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(mi)
	return mi

func _rueda(mat: Material) -> ArrayMesh:
	var b := ConstructorMalla.new()
	var goma := Color("1b1d1f")
	b.tubo(Vector3(-0.19, 0, 0), Vector3(0.19, 0, 0), radio - 0.035, radio - 0.035, goma, 16)
	for i in 16:
		var g := TAU * i / 16.0
		var giro := Basis(Vector3.RIGHT, g)
		for x in [-0.11, 0.11]:
			var g2 := Basis(Vector3.RIGHT, g + (0.19 if x > 0 else 0.0))
			b.caja(g2 * Vector3(x, radio - 0.03, 0), Vector3(0.19, 0.06, 0.12), goma.lightened(0.05), g2)
		if i % 2 == 0:
			for x in [-0.2, 0.2]:
				b.caja(giro * Vector3(x, 0.16, 0), Vector3(0.03, 0.2, 0.05), Color("4a5157"), giro)
	for x in [-1.0, 1.0]:
		b.tubo(Vector3(x * 0.185, 0, 0), Vector3(x * 0.2, 0, 0), 0.31, 0.31, _d.llanta, 16)
		b.tubo(Vector3(x * 0.19, 0, 0), Vector3(x * 0.206, 0, 0), 0.27, 0.27, Color("15181a"), 16)
		b.tubo(Vector3(x * 0.19, 0, 0), Vector3(x * 0.235, 0, 0), 0.08, 0.06, Color("6a7278"), 8)
	return b.malla(mat)
