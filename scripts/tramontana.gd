class_name Tramontana
extends Circuito
## Costa norte: acantilados de pizarra, vuelta al faro, cala de arena y regreso por el interior.
## Las ráfagas soplan siempre en los mismos tramos y con la misma fuerza, para que los tiempos sean comparables.

## Zonas de viento: [inicio, fin, fuerza en m/s²]
const RAFAGAS := [[0.262, 0.303, 9.0], [0.325, 0.362, 8.0], [0.402, 0.432, 8.0], [0.462, 0.492, 7.0], [0.612, 0.657, 9.0]]
const RUMBO_VIENTO := Vector2(0.30, 0.954)      # Del norte, un poco del oeste
## Rejilla de 6 m calculada aparte: distancia a la costa (positiva en tierra) y altura del terreno, en centímetros
const REJILLA := "res://datos/tramontana.costa"
const GX := 121
const GZ := 101

var _costas := PackedFloat32Array()
var _cotas := PackedFloat32Array()
var _mangas: Array[Node3D] = []
var _rachas: ShaderMaterial
var _linterna: Node3D
var _soplo := 0.0

func _init() -> void:
	puntos = [
		Vector2(-70, 150), Vector2(20, 158), Vector2(110, 170), Vector2(190, 150), Vector2(228, 85), Vector2(196, 15), Vector2(222, -58),
		Vector2(180, -122), Vector2(104, -128), Vector2(66, -176), Vector2(40, -236), Vector2(-14, -250), Vector2(-50, -206), Vector2(-46, -148),
		Vector2(-92, -112), Vector2(-160, -124), Vector2(-222, -92), Vector2(-224, -26), Vector2(-158, -2), Vector2(-96, -34), Vector2(-22, -60),
		Vector2(58, -52), Vector2(112, -8), Vector2(104, 56), Vector2(34, 84), Vector2(-40, 60), Vector2(-116, 62), Vector2(-196, 56),
		Vector2(-226, 112), Vector2(-164, 152)]
	# El mar queda a la derecha. Entre pared y pared, el acantilado está abierto.
	muros = [
		[-1, 0.0, 0.05], [1, 0.0, 0.04], [-1, 0.10, 0.135], [1, 0.155, 0.20], [1, 0.222, 0.262], [-1, 0.225, 0.25], [1, 0.292, 0.325],
		[1, 0.355, 0.405], [1, 0.428, 0.462], [-1, 0.56, 0.60], [1, 0.585, 0.612], [-1, 0.67, 0.70], [1, 0.69, 0.745], [-1, 0.76, 0.80],
		[1, 0.80, 0.83], [-1, 0.885, 0.91], [1, 0.90, 0.945], [1, 0.96, 1.0], [-1, 0.97, 1.0]]
	obstaculos = [
		[0.045, -3.0, true], [0.10, 3.0, false], [0.145, -2.8, true], [0.205, -3.0, false], [0.245, -2.8, true], [0.315, -3.0, true],
		[0.375, -3.0, false], [0.45, -2.6, true], [0.515, 2.8, true], [0.565, -3.0, false], [0.60, 3.0, true], [0.69, -2.8, true],
		[0.745, 2.8, false], [0.80, -3.0, true], [0.88, 3.0, false], [0.95, -2.8, true]]
	aros = [[0.125, -2.0], [0.282, -2.0], [0.54, 2.5], [0.715, -2.2], [0.835, 2.0]]
	saltos = [[0.07, 2.2], [0.645, 2.4], [0.86, 2.2]]
	barreras = [[0.135, -1.0], [0.80, -1.0]]
	escala_mapa = 540.0
	con_mar = true
	ventoso = true
	n_hierba = 15000
	tinte_hierba = Vector3(0.86, 0.90, 0.74)
	luz = {"shader": "costa_cielo", "cielo": "cielo_tramontana", "giro": 0.0, "fuerza": 1.0, "ambiente": 0.95, "exposicion": 1.12, "niebla": Color("a9c3d6"), "densidad": 0.0006,
		"sol": Vector3(-36, 60, 0), "color": Color("fff1dc"), "energia": 2.5, "sol_ligero": Vector3(-40, 60, 0), "color_ligero": Color("fff6e6")}
	var b := FileAccess.get_file_as_bytes(REJILLA)
	var m := GX * GZ
	_costas.resize(m)
	_cotas.resize(m)
	for i in m:
		_costas[i] = b.decode_s16(i * 2) * 0.01
		_cotas[i] = b.decode_s16((m + i) * 2) * 0.01

func _en_rejilla(r: PackedFloat32Array, x: float, z: float) -> float:
	var fx := clampf((x + 360.0) / 6.0, 0.0, GX - 1.001)
	var fz := clampf((z + 300.0) / 6.0, 0.0, GZ - 1.001)
	var i := int(fx)
	var j := int(fz)
	fx -= i
	fz -= j
	var c := j * GX + i
	return lerpf(lerpf(r[c], r[c + 1], fx), lerpf(r[c + GX], r[c + GX + 1], fx), fz)

func _base(x: float, z: float) -> float:
	return _en_rejilla(_cotas, x, z) + 3.2 * _ruido.get_noise_2d(x * 1.6, z * 1.6)

## Metros hasta el borde, con entrantes y salientes.
func _al_borde(x: float, z: float) -> float:
	return _en_rejilla(_costas, x, z) + 3.4 * _ruido.get_noise_2d(x * 7.0 + 300.0, z * 7.0) + 1.0

func _costa(x: float, z: float, h: float) -> float:
	# La pista y sus paredes siempre tienen suelo firme
	var d := maxf(_al_borde(x, z), 1.5 + (12.0 - _lat_en(x, z)) * 1.4)
	if d > 26.0:
		return h
	# Donde el terreno es bajo la caída es una playa; donde es alto, una pared
	var playa := 1.0 - smoothstep(6.0, 10.0, _en_rejilla(_cotas, x, z))
	# Pared en dos escalones irregulares
	var repisa := 0.42 + 0.30 * _ruido.get_noise_2d(x * 2.4 + 50.0, z * 2.4)
	var pared := lerpf(lerpf(-9.0, h * repisa, smoothstep(-9.5, -4.0, d)), h, smoothstep(-3.0, 1.5, d))
	var rampa := lerpf(-5.0, h, smoothstep(-30.0, 9.0, d))
	return lerpf(pared, rampa, playa)

func _vale(x: float, z: float) -> bool:
	return _al_borde(x, z) > 3.0

func _frac(i: int) -> float:
	return float(posmod(i, n)) / n

func viento(i: int) -> Vector2:
	var f := _frac(i)
	for r in RAFAGAS:
		if f > r[0] and f < r[1]:
			return RUMBO_VIENTO * r[2] * smoothstep(r[0], r[0] + 0.006, f) * smoothstep(r[1], r[1] - 0.006, f)
	return Vector2.ZERO

func mar_cerca(i: int) -> float:
	var f := _frac(i)
	return lerpf(0.35, 1.0, smoothstep(0.12, 0.18, f) * smoothstep(0.62, 0.55, f))

func animar(dt: float, camara: Camera3D, i: int) -> void:
	var t := Time.get_ticks_msec() * 0.001
	for k in _mangas.size():
		_mangas[k].rotation = Vector3(0.10 + 0.07 * sin(t * 7.0 + k), atan2(RUMBO_VIENTO.x, RUMBO_VIENTO.y) + 0.12 * sin(t * 2.3 + k * 2.0), 0)
	_soplo = move_toward(_soplo, viento(i).length() / 9.0, dt * 1.6)
	_rachas.set_shader_parameter("fuerza", _soplo)
	_rachas.set_shader_parameter("ojo", camara.global_position)
	_linterna.rotation.y = t * 0.8

# --- Mar y horizonte -------------------------------------------------------

func _shader_terreno() -> Shader:
	return load("res://shaders/d_costa_terreno.gdshader") if Detalle.activo else load("res://shaders/costa_terreno.gdshader")

func _mar() -> void:
	var pl := PlaneMesh.new()
	pl.size = Vector2(6000, 6000)
	var im := Image.create_from_data(NX, NZ, false, Image.FORMAT_RF, alt.to_byte_array())
	im.convert(Image.FORMAT_RH)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/costa_mar.gdshader")
	mat.set_shader_parameter("ruido", _tex_ruido)
	mat.set_shader_parameter("fondo", ImageTexture.create_from_image(im))
	mat.set_shader_parameter("tam_mundo", TAM + Vector2(CELDA, CELDA))
	_pon(pl, mat, false)
	_lejanias()

## Resto de la isla al fondo, con una montaña que recuerda al Toro. El norte queda abierto.
func _lejanias() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var m := 110
	for k in m + 1:
		var u := float(k) / m
		var az := lerpf(0.36, 1.70, u) * PI      # Desde el este, por el sur, hasta el oeste
		var d := Vector2(sin(az), -cos(az))
		var borde := smoothstep(0.0, 0.12, u) * smoothstep(1.0, 0.86, u)
		var alto := (26.0 + 46.0 * (0.5 + _ruido.get_noise_2d(k * 14.0, 40.0)) + 14.0 * _ruido.get_noise_2d(k * 60.0, 90.0)) * borde
		alto += 95.0 * exp(-pow((u - 0.60) / 0.055, 2.0)) + 30.0 * exp(-pow((u - 0.52) / 0.05, 2.0))
		var r := 760.0 + 90.0 * _ruido.get_noise_2d(k * 22.0, 700.0)
		for q in 5:
			var e: float = [0.0, 40.0, 130.0, 240.0, 420.0][q]
			var y: float = [-3.0, 0.16, 0.52, 1.0, 0.2][q]
			# Luz y bruma pintadas: a esa distancia no compensa calcularlas
			var tono := clampf(0.5 + 1.1 * _ruido.get_noise_2d(k * 55.0 + q * 130.0, q * 170.0), 0.0, 1.0)
			var c := Color("56603f").lerp(Color("8a7a58"), tono)
			st.set_color(c.lerp(Color("8fb0cc"), 0.50 + 0.09 * q))
			st.set_smooth_group(0)
			st.add_vertex(Vector3(d.x * (r + e), y if q == 0 else y * alto + 2.0 * (1.0 if q == 1 else 0.0), d.y * (r + e)))
	for k in m:
		for q in 4:
			var a := k * 5 + q
			for i in [a, a + 1, a + 5, a + 1, a + 6, a + 5]:
				st.add_index(i)
	st.generate_normals()
	var mat := ConstructorMalla.material(1.0)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.disable_fog = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_pon(st.commit(), mat, false)

# --- Decorado --------------------------------------------------------------

## Superficie de revolución lisa: perfil de [radio, altura]. «color» recibe (vuelta 0-1, altura).
static func _torno(b: ConstructorMalla, eje: Vector3, perfil: Array, lados: int, color: Callable) -> void:
	for k in perfil.size() - 1:
		var p: Vector2 = perfil[k]
		var q: Vector2 = perfil[k + 1]
		var nr := Vector2(q.y - p.y, p.x - q.x).normalized()
		for i in lados:
			var g0 := TAU * i / lados
			var g1 := TAU * (i + 1) / lados
			var d0 := Vector3(cos(g0), 0, sin(g0))
			var d1 := Vector3(cos(g1), 0, sin(g1))
			var v := [d0 * p.x + Vector3(0, p.y, 0), d1 * p.x + Vector3(0, p.y, 0), d1 * q.x + Vector3(0, q.y, 0), d0 * q.x + Vector3(0, q.y, 0)]
			var no := [d0 * nr.x + Vector3(0, nr.y, 0), d1 * nr.x + Vector3(0, nr.y, 0), d1 * nr.x + Vector3(0, nr.y, 0), d0 * nr.x + Vector3(0, nr.y, 0)]
			var col: Color = color.call((i + 0.5) / lados, (p.y + q.y) * 0.5)
			for j in [0, 1, 2, 0, 2, 3]:
				b.v.append(eje + v[j])
				b.n.append(no[j])
				b.c.append(col)

func _oscuro(m: Mesh, tono: Color) -> Mesh:
	var c: Mesh = m.duplicate()
	for i in c.get_surface_count():
		var ma: StandardMaterial3D = c.surface_get_material(i).duplicate()
		ma.albedo_color = tono
		c.surface_set_material(i, ma)
	return c

func _decorado() -> void:
	var mat: Material = Detalle.pieza(_tex_ruido) if Detalle.activo else ConstructorMalla.material(0.95)
	_vegetacion(mat)
	_rocas(mat)
	_faro(mat)
	_torre(mat)
	_cala(mat)
	_senales_viento(mat)
	_aves()
	_hilos()
	# Casas blancas del interior
	var casa: Mesh = Detalle.decorado("casa") if Detalle.activo else _casa_simple(mat)
	for d in [[Vector2(-96, 14), 0.2], [Vector2(-20, 112), 2.9], [Vector2(150, 95), 1.3]]:
		_colocar_en(casa, d[0], d[1], 0.1)

func _colocar_en(m: Mesh, p: Vector2, giro: float, sube := 0.0, escala := 1.0) -> MeshInstance3D:
	var mi := _pon(m, null)
	mi.material_override = null
	mi.position = Vector3(p.x, altura(p.x, p.y) + sube, p.y)
	mi.rotation.y = giro
	mi.scale = Vector3.ONE * escala
	return mi

func _casa_simple(mat: Material) -> Mesh:
	var b := ConstructorMalla.new()
	b.caja(Vector3(0, 2.6, 0), Vector3(13, 6.2, 8), Color("f4f0e6"))
	b.caja(Vector3(9, 1.6, 0.8), Vector3(6, 4.2, 6), Color("f4f0e6"))
	b.loft([[Vector3(-6.8, 5.7, -4.4), Vector3(6.8, 5.7, -4.4), Vector3(6.8, 5.85, -4.4), Vector3(-6.8, 5.85, -4.4)],
		[Vector3(-6.8, 5.7, 0), Vector3(6.8, 5.7, 0), Vector3(6.8, 7.7, 0), Vector3(-6.8, 7.7, 0)],
		[Vector3(-6.8, 5.7, 4.4), Vector3(6.8, 5.7, 4.4), Vector3(6.8, 5.85, 4.4), Vector3(-6.8, 5.85, 4.4)]], Color("b5603a"))
	for lado in [-1.0, 1.0]:
		for x in [-4.4, 0.0, 4.4]:
			b.caja(Vector3(x, 4.1, lado * 4.0), Vector3(1.0, 1.4, 0.12), Color("2f6b4f"))
		b.caja(Vector3(0, 0.9, lado * 4.0), Vector3(1.5, 2.6, 0.12), Color("5a3f2b"))
	return b.malla(mat)

## Matas bajas en todas partes; acebuches tumbados por el viento solo a resguardo, en el interior.
func _vegetacion(mat: Material) -> void:
	var ma := ConstructorMalla.new()
	ma.bola(Vector3(0, 0.22, 0), Vector3(1.0, 0.5, 0.9), Color("515c30"), 9, 0.2, 4, 7)
	var sm: Array[Transform3D] = []
	for i in 900:
		var t := _sitio(8.4, 45.0, 0.5, 1.35, 0.12)
		t.basis = t.basis.scaled(Vector3(1.15, 0.72, 1.15))
		sm.append(t)
	if Detalle.activo:
		Detalle.repartir(self, Detalle.malla("mata"), Detalle.malla("mata_lejos"), sm, 50.0, 320.0)
	else:
		_repartir(ma.malla(mat), sm, false, 260.0)
	var ac := ConstructorMalla.new()
	ac.tubo(Vector3(0, -0.4, 0), Vector3(0.5, 1.3, 0), 0.2, 0.12, Color("7b6b58"))
	ac.bola(Vector3(0.9, 1.9, 0), Vector3(1.6, 0.8, 1.1), Color("5d6b3c"), 5)
	var sa: Array[Transform3D] = []
	for i in 190:
		var t := _sitio(12.5, 45.0, 0.8, 1.3, 0.0)
		if _al_borde(t.origin.x, t.origin.z) < 38.0:
			continue
		# La copa cae a favor del viento
		t.basis = Basis(Vector3.UP, -PI * 0.5 + 0.3 + _rng.randf_range(-0.25, 0.25)).scaled(Vector3.ONE * _rng.randf_range(0.8, 1.45))
		sa.append(t)
		if _lat_en(t.origin.x, t.origin.z) < 24.0:
			choques.append(Vector3(t.origin.x, t.origin.z, 0.4))
	if Detalle.activo:
		Detalle.repartir(self, Detalle.malla("acebuche"), Detalle.malla("acebuche_lejos"), sa, 80.0, 600.0)
		_hierba_detalle()
	else:
		_repartir(ac.malla(mat), sa)

## Bloques de pizarra en el borde, al pie de la pared y saliendo del agua.
func _rocas(mat: Material) -> void:
	var pizarra := Color("4a464d")
	var ro := ConstructorMalla.new()
	ro.bola(Vector3(0, 0.15, 0), Vector3(0.7, 0.55, 0.6), pizarra, 4, 0.3, 4, 6)
	var pie: Array[Transform3D] = []
	var suelta: Array[Transform3D] = []
	for i in range(int(0.15 * n), int(0.50 * n)):
		if _rng.randf() < 0.75:
			var l := _rng.randf_range(15.5, 40.0)
			var p := punto(i, l)
			if p.y < 1.5:
				var e := _rng.randf_range(2.0, 5.5) * (1.5 if _rng.randf() < 0.12 else 1.0)
				var b := Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.RIGHT, _rng.randf_range(-0.4, 0.4))
				pie.append(Transform3D(b.scaled_local(Vector3(e, e * _rng.randf_range(0.7, 1.5), e)), Vector3(p.x, maxf(p.y, -1.6), p.z)))
	for i in 340:
		suelta.append(_sitio(10.8, 45.0, 0.4, 1.5, 0.12))
	# Islotes
	for q in [[0.235, 62.0, 15.0], [0.30, 58.0, 12.0], [0.345, 66.0, 17.0], [0.40, 50.0, 11.0], [0.44, 46.0, 9.0], [0.50, 95.0, 13.0]]:
		var i := int(q[0] * n)
		var x: float = pts[i].x + der[i].x * q[1]
		var z: float = pts[i].z + der[i].y * q[1]
		for k in 4:
			var e: float = q[2] * [1.0, 0.7, 0.55, 0.4][k]
			var g := _rng.randf() * TAU
			var o: float = 0.0 if k == 0 else q[2] * 0.75
			pie.append(Transform3D(Basis(Vector3.UP, g).scaled_local(Vector3(e, e * _rng.randf_range(0.8, 1.3), e)), Vector3(x + cos(g) * o, -0.8, z + sin(g) * o)))
	if Detalle.activo:
		var tono := Color(0.62, 0.58, 0.64)
		for k in 3:
			var parte: Array[Transform3D] = []
			for i in range(k, pie.size(), 3):
				parte.append(pie[i])
			var m := _oscuro(Detalle.malla("piedra_%d" % (k + 1)), tono)
			_repartir(m, parte, false)
		Detalle.repartir(self, _oscuro(Detalle.malla("piedra_1"), Color(0.80, 0.74, 0.78)), null, suelta, 220.0, 0.0)
	else:
		_repartir(ro.malla(mat), pie, false)
		_repartir(ro.malla(mat), suelta)

## Faro blanco con la banda negra en espiral, como los de la costa norte.
func _faro(mat: Material) -> void:
	var blanco := Color("f6f4ee")
	var negro := Color("23262a")
	var b := ConstructorMalla.new()
	b.caja(Vector3(0, 2.2, 0), Vector3(17, 5.6, 11), blanco)
	b.caja(Vector3(0, 5.15, 0), Vector3(17.7, 0.35, 11.7), Color("d9d6cc"))
	b.caja(Vector3(0, 0.0, 0), Vector3(17.3, 1.2, 11.3), Color("8d8a86"))
	for lado in [-1.0, 1.0]:
		for x in [-6.2, -3.4, 3.4, 6.2]:
			b.caja(Vector3(x, 2.7, lado * 5.5), Vector3(1.1, 1.9, 0.14), Color("2d5f86"))
		b.caja(Vector3(0, 1.8, lado * 5.5), Vector3(1.7, 3.0, 0.14), Color("2d5f86"))
	for z in [-3.0, 0.0, 3.0]:
		for lado in [-1.0, 1.0]:
			b.caja(Vector3(lado * 8.5, 2.7, z), Vector3(0.14, 1.9, 1.1), Color("2d5f86"))
	# Torre: la malla gira con la altura para que la espiral quede limpia
	var alto := 27.0
	var base := 5.0
	var lados := 40
	var pisos := 54
	for k in pisos:
		for i in lados:
			var esq := []
			var nor := []
			for q in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k + 1]]:
				var f := float(q[1]) / pisos
				var g: float = TAU * (float(q[0]) / lados + f * 2.6)
				var r := lerpf(3.1, 2.25, f)
				esq.append(Vector3(cos(g) * r, base + alto * f, sin(g) * r))
				nor.append(Vector3(cos(g), 0.03, sin(g)))
			for j in [0, 1, 2, 0, 2, 3]:
				b.v.append(esq[j])
				b.n.append(nor[j])
				b.c.append(negro if i < lados * 0.42 else blanco)
	var arriba := base + alto
	_torno(b, Vector3.ZERO, [Vector2(2.25, arriba - 0.6), Vector2(3.5, arriba + 0.1), Vector2(3.5, arriba + 0.45), Vector2(0.1, arriba + 0.45)], 32, func(_u, _y): return blanco)
	for i in 20:
		var g := TAU * i / 20.0
		b.tubo(Vector3(cos(g) * 3.35, arriba + 0.4, sin(g) * 3.35), Vector3(cos(g) * 3.35, arriba + 1.5, sin(g) * 3.35), 0.04, 0.04, negro, 4)
	_torno(b, Vector3.ZERO, [Vector2(3.40, arriba + 1.45), Vector2(3.40, arriba + 1.55)], 32, func(_u, _y): return negro)
	_torno(b, Vector3.ZERO, [Vector2(1.75, arriba + 0.4), Vector2(1.75, arriba + 1.2)], 24, func(_u, _y): return blanco)
	for i in 8:
		var g := TAU * i / 8.0
		b.tubo(Vector3(cos(g) * 1.65, arriba + 1.1, sin(g) * 1.65), Vector3(cos(g) * 1.65, arriba + 3.5, sin(g) * 1.65), 0.07, 0.07, negro, 4)
	_torno(b, Vector3.ZERO, [Vector2(2.0, arriba + 3.45), Vector2(1.7, arriba + 3.9), Vector2(1.0, arriba + 4.6), Vector2(0.25, arriba + 4.95), Vector2(0.08, arriba + 6.2), Vector2(0.0, arriba + 6.2)], 24, func(_u, _y): return Color("4a5157"))
	var sitio := Vector2(-4, -200)
	var pieza: Material = Detalle.pieza(_tex_ruido, "tierra_alb", 0.35, 0.10, 0.8) if Detalle.activo else mat
	var faro := _colocar_en(b.malla(pieza), sitio, 0.5, -0.3)
	# Óptica
	_linterna = Node3D.new()
	_linterna.position = Vector3(0, arriba + 2.3, 0)
	faro.add_child(_linterna)
	var o := ConstructorMalla.new()
	_torno(o, Vector3.ZERO, [Vector2(0.0, -1.0), Vector2(0.75, -0.7), Vector2(0.95, 0.0), Vector2(0.75, 0.7), Vector2(0.0, 1.0)], 8, func(u, _y): return Color("fff3c4") if fmod(u * 4.0, 1.0) < 0.5 else Color("c9b98a"))
	var mo := ConstructorMalla.material(0.2)
	mo.emission_enabled = true
	mo.emission = Color("ffe9a8")
	mo.emission_energy_multiplier = 0.9
	var lu := MeshInstance3D.new()
	lu.mesh = o.malla(mo)
	_linterna.add_child(lu)
	# Muro bajo del recinto
	var re := ConstructorMalla.new()
	for i in 22:
		if i == 4 or i == 5:
			continue
		var g := TAU * (i + 0.5) / 22.0
		var p := Vector3(cos(g) * 19.0, 0, sin(g) * 15.0)
		var w := Basis(Vector3.UP, 0.5) * p
		p.y = altura(sitio.x + w.x, sitio.y + w.z) - faro.position.y + 0.35
		re.caja(p, Vector3(5.3, 1.5, 0.45), blanco.darkened(0.03), Basis(Vector3.UP, -atan2(cos(g) * 15.0, -sin(g) * 19.0)))
	var rm := _pon(re.malla(pieza), null)
	rm.material_override = null
	rm.position = faro.position
	rm.rotation.y = 0.5

## Torre de defensa de piedra junto a la cala
func _torre(mat: Material) -> void:
	var b := ConstructorMalla.new()
	var piedra := Color("b9a07c")
	_torno(b, Vector3.ZERO, [Vector2(7.6, -2.0), Vector2(6.3, 7.4), Vector2(6.75, 7.6), Vector2(6.75, 8.0), Vector2(6.3, 8.2), Vector2(6.2, 9.8), Vector2(5.0, 9.8), Vector2(5.0, 8.6), Vector2(0.0, 8.6)], 36, func(_u, y): return piedra if y < 7.4 else piedra.lightened(0.12))
	b.caja(Vector3(0, 4.6, 6.75), Vector3(1.3, 2.2, 0.6), Color("40342a"))
	for g in [0.9, 2.4, 4.0]:
		b.caja(Vector3(sin(g) * 6.6, 5.4, cos(g) * 6.6), Vector3(0.35, 1.3, 0.35), Color("2b2622"), Basis(Vector3.UP, g))
	var m: Material = Detalle.pieza(_tex_ruido, "piedras_alb", 0.30, 0.9, 0.95) if Detalle.activo else mat
	_colocar_en(b.malla(m), Vector2(-168, -62), 2.7)

func _llaut(mat: Material, casco: Color, franja: Color) -> Mesh:
	var b := ConstructorMalla.new()
	var antes := []
	var sup := []
	var secs := []
	for k in 9:
		var u := k / 8.0
		var w := 1.05 * pow(sin(PI * clampf(0.06 + u * 0.88, 0.0, 1.0)), 0.6)
		var z := lerpf(-3.0, 3.0, u)
		var y := 0.95 + 0.42 * pow(absf(u - 0.5) * 2.0, 2.2)
		secs.append([w, z, y])
	for lado in [-1.0, 1.0]:
		for k in 8:
			var p: Array = secs[k]
			var q: Array = secs[k + 1]
			var alturas := [0.0, 0.45, 0.80, 1.0]
			var ancho := [0.10, 0.80, 0.97, 1.0]
			for j in 3:
				var e := []
				for r in [[p, j], [q, j], [q, j + 1], [p, j + 1]]:
					e.append(Vector3(lado * r[0][0] * ancho[r[1]], r[0][2] * alturas[r[1]], r[0][1]))
				var c: Color = [franja, casco, franja.lightened(0.1)][j]
				b.tri(e[0], e[1], e[2], c, Vector3(0, 0.7, (p[1] + q[1]) * 0.5))
				b.tri(e[0], e[2], e[3], c, Vector3(0, 0.7, (p[1] + q[1]) * 0.5))
	for k in 8:
		var p: Array = secs[k]
		var q: Array = secs[k + 1]
		for t in [[Vector3(-p[0] * 0.95, 0.72 * p[2], p[1]), Vector3(p[0] * 0.95, 0.72 * p[2], p[1]), Vector3(q[0] * 0.95, 0.72 * q[2], q[1])], [Vector3(-p[0] * 0.95, 0.72 * p[2], p[1]), Vector3(q[0] * 0.95, 0.72 * q[2], q[1]), Vector3(-q[0] * 0.95, 0.72 * q[2], q[1])]]:
			b.tri(t[0], t[1], t[2], Color("a9814f"), Vector3(0, -5, 0))
	for z in [-1.3, 0.2, 1.5]:
		b.caja(Vector3(0, 0.92, z), Vector3(1.7, 0.07, 0.35), Color("8a6238"))
	b.caja(Vector3(0, 1.05, 0.95), Vector3(0.8, 0.55, 0.9), casco)
	b.tubo(Vector3(0, 0.7, -0.9), Vector3(0, 4.4, -0.9), 0.06, 0.04, Color("8a6238"))
	return b.malla(mat)

## Cala: caseta de pescadores, llaüts en la arena y fondeados, y redes.
func _cala(mat: Material) -> void:
	var m1 := _llaut(mat, Color("f4f1e8"), Color("2467a0"))
	var m2 := _llaut(mat, Color("f4f1e8"), Color("a5372b"))
	var m3 := _llaut(mat, Color("e9e2cf"), Color("2f6b4f"))
	for q in [[0.497, 14.5, m1, 0.4, 0.22], [0.503, 14.0, m2, 0.1, 0.22], [0.532, 14.5, m3, -0.3, 0.2]]:
		var i := int(q[0] * n)
		var p := punto(i, q[1])
		var mi := _colocar_en(q[2], Vector2(p.x, p.z), rumbo(i) + PI * 0.5 + q[3], -0.1)
		mi.rotation.z = q[4]
	for q in [[0.49, 46.0, m2, 0.0], [0.515, 40.0, m1, 0.5], [0.535, 52.0, m3, 0.2]]:
		var i := int(q[0] * n)
		var mi := _pon(q[2], null)
		mi.material_override = null
		mi.position = Vector3(pts[i].x + der[i].x * q[1], -0.32, pts[i].z + der[i].y * q[1])
		mi.rotation.y = q[3]
	# Caseta con puerta verde
	var b := ConstructorMalla.new()
	b.caja(Vector3(0, 1.3, 0), Vector3(5.2, 3.6, 6.4), Color("f3efe4"))
	b.loft([[Vector3(-2.9, 3.05, -3.5), Vector3(0, 4.35, -3.5), Vector3(2.9, 3.05, -3.5), Vector3(0, 3.2, -3.5)], [Vector3(-2.9, 3.05, 3.5), Vector3(0, 4.35, 3.5), Vector3(2.9, 3.05, 3.5), Vector3(0, 3.2, 3.5)]], Color("b5603a"))
	b.caja(Vector3(0, 1.1, 3.2), Vector3(3.0, 2.5, 0.12), Color("2f6b4f"))
	var cas := b.malla(mat)
	for q in [[0.508, -15.5], [0.513, -15.5], [0.524, -16.5]]:
		var i := int(q[0] * n)
		var p := punto(i, q[1])
		_colocar_en(cas, Vector2(p.x, p.z), rumbo(i) + PI * 0.5, 0.0)
		for z: float in [-1.6, 1.6]:
			var c := p + Basis(Vector3.UP, rumbo(i) + PI * 0.5) * Vector3(0, 0, z)
			choques.append(Vector3(c.x, c.z, 2.6))

func _senales_viento(mat: Material) -> void:
	for r in RAFAGAS:
		var i := int(r[0] * n)
		var p := punto(i, -8.6)
		var b := ConstructorMalla.new()
		b.tubo(Vector3(0, -0.5, 0), Vector3(0, 5.6, 0), 0.07, 0.05, Color("e9e6dd"))
		_colocar_en(b.malla(mat), Vector2(p.x, p.z), 0.0)
		var m := ConstructorMalla.new()
		for k in 5:
			var c := Color("e23b22") if k % 2 == 0 else Color("fbf7ee")
			_torno(m, Vector3.ZERO, [Vector2(0.44 - k * 0.05, k * 0.52), Vector2(0.39 - k * 0.05, (k + 1) * 0.52)], 12, func(_u, _y): return c)
		var ma := ConstructorMalla.material(0.9)
		ma.cull_mode = BaseMaterial3D.CULL_DISABLED
		var eje := Node3D.new()
		eje.position = p + Vector3(0, 5.4, 0)
		add_child(eje)
		var mi := MeshInstance3D.new()
		mi.mesh = m.malla(ma)
		mi.rotation.x = PI * 0.5       # El cono se tumba a favor del viento
		eje.add_child(mi)
		_mangas.append(eje)

func _aves() -> void:
	var b := ConstructorMalla.new()
	var bl := Color("f7f7f4")
	b.loft([[Vector3(0, 0.0, -0.42), Vector3(0.02, 0.02, -0.42), Vector3(0, 0.04, -0.42)], [Vector3(-0.10, 0, 0), Vector3(0.10, 0, 0), Vector3(0, 0.13, 0)], [Vector3(-0.08, 0.02, 0.45), Vector3(0.08, 0.02, 0.45), Vector3(0, 0.05, 0.45)]], bl)
	for l in [-1.0, 1.0]:
		var ce := Vector3(0, -3, 0)
		b.tri(Vector3(0, 0.05, -0.18), Vector3(l * 0.62, 0.05, -0.26), Vector3(l * 0.62, 0.05, 0.04), bl, ce)
		b.tri(Vector3(0, 0.05, -0.18), Vector3(l * 0.62, 0.05, 0.04), Vector3(0, 0.05, 0.14), Color("c3cad0"), ce)
		b.tri(Vector3(l * 0.62, 0.05, -0.26), Vector3(l * 1.25, 0.05, 0.02), Vector3(l * 0.62, 0.05, 0.04), Color("8d969d"), ce)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/gaviota.gdshader")
	var s: Array[Transform3D] = []
	for q in [[0.19, 34.0, 26.0, 4], [0.27, 30.0, 32.0, 5], [0.37, 26.0, 38.0, 6], [0.43, 30.0, 26.0, 4], [0.51, 34.0, 14.0, 6]]:
		var i := int(q[0] * n)
		for k in q[3]:
			s.append(Transform3D(Basis.IDENTITY, Vector3(pts[i].x + der[i].x * q[1], q[2] + k * 1.3, pts[i].z + der[i].y * q[1])))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = b.malla(mat)
	mm.instance_count = s.size()
	for i in s.size():
		mm.set_instance_transform(i, s[i])
	mm.custom_aabb = AABB(Vector3(-400, 0, -400), Vector3(800, 80, 800))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _hilos() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 8:
		for q in [[0, -1], [1, -1], [1, 1], [0, -1], [1, 1], [0, 1]]:
			var x: float = (k + q[0]) / 8.0
			st.set_uv(Vector2(x, 0))
			st.add_vertex(Vector3(x, q[1], 0))
	_rachas = ShaderMaterial.new()
	_rachas.shader = load("res://shaders/rachas.gdshader")
	_rachas.set_shader_parameter("rumbo", Vector3(RUMBO_VIENTO.x, 0, RUMBO_VIENTO.y).normalized())
	var malla := st.commit()
	malla.surface_set_material(0, _rachas)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = malla
	mm.instance_count = 130
	for i in 130:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
	mm.custom_aabb = AABB(Vector3(-500, -50, -500), Vector3(1000, 200, 1000))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
