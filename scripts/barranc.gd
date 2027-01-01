class_name Barranc
extends Circuito
## Barranc d'Algendar: Camí Reial, Pas d'en Revull, Es Canaló, torrente, Cala Galdana y regreso por el mirador.

## Cuatro rejillas de 3 m, en centímetros: metros hasta el borde del barranco (positivo dentro), suelo del fondo,
## altura del campo y distancia al torrente.
const REJILLA := "res://datos/barranc.costa"
const ABAJO := Vector2(0.142, 0.6485)           # Parte de la vuelta que va por el barranco
const VADOS := [0.302, 0.428]
## Diez sitios para patrocinios: [lugar, fracción de vuelta, lado]. Mientras no se usen, llevan rótulos del propio juego.
const ESPACIOS := [["arco", 0.0, 0], ["casa del Camí Reial", 0.05, 1], ["entrada del Pas", 0.137, -1], ["casa des Canaló", 0.256, -1],
	["huertos", 0.27, 1], ["Molí de Baix", 0.41, -1], ["caseta de la playa", 0.484, -1], ["barca fondeada", 0.50, 1],
	["mirador", 0.79, -1], ["casa de lloc", 0.90, 1]]
## Rincones para objetos escondidos: [fracción, lateral]
const RINCONES := [[0.175, 8.5], [0.24, 14.0], [0.335, -17.0], [0.415, 17.0], [0.49, 17.0], [0.60, 8.0], [0.80, -14.0], [0.93, 15.0]]

var _borde := PackedFloat32Array()
var _suelo := PackedFloat32Array()
var _campo := PackedFloat32Array()
var _rio := PackedFloat32Array()
var _topes := PackedFloat32Array()

func _init() -> void:
	puntos = [
		Vector2(110, -246), Vector2(20, -252), Vector2(-75, -240), Vector2(-150, -208), Vector2(-188, -150), Vector2(-152, -104), Vector2(-95, -98),
		Vector2(-52, -66), Vector2(-55, -12), Vector2(-102, 24), Vector2(-168, 42), Vector2(-200, 92), Vector2(-166, 142), Vector2(-98, 138),
		Vector2(-45, 170), Vector2(-8, 214), Vector2(52, 226), Vector2(106, 204), Vector2(138, 156), Vector2(112, 106), Vector2(140, 56),
		Vector2(200, 38), Vector2(248, -8), Vector2(222, -62), Vector2(140, -46), Vector2(58, -50), Vector2(-10, -56), Vector2(4, -118),
		Vector2(72, -144), Vector2(150, -150), Vector2(222, -190), Vector2(190, -240)]
	muros = [[-1, 0.0, 0.055], [1, 0.0, 0.035], [1, 0.065, 0.118], [-1, 0.085, 0.128], [-1, 0.245, 0.285], [1, 0.672, 0.70], [-1, 0.70, 0.735],
		[1, 0.74, 0.775], [-1, 0.772, 0.812], [1, 0.835, 0.875], [-1, 0.87, 0.92], [1, 0.915, 0.95], [1, 0.965, 1.0], [-1, 0.975, 1.0]]
	obstaculos = [
		[0.04, 3.0, true], [0.072, -3.0, false], [0.285, -3.0, false], [0.335, 3.0, false], [0.365, -2.8, true],
		[0.405, 3.0, false], [0.455, -3.0, true], [0.515, 3.0, true], [0.655, -2.8, true], [0.715, 3.0, false], [0.752, -2.8, true],
		[0.845, 3.0, true], [0.905, -3.2, false], [0.95, 2.8, true]]
	aros = [[0.06, -2.2], [0.262, 13.0], [0.39, 2.4], [0.535, -2.0], [0.735, -2.2], [0.91, 2.2]]
	saltos = [[0.10, 2.2], [0.445, 2.0], [0.765, 2.4], [0.865, 2.2]]
	barreras = [[0.128, -1.0], [0.70, 1.0], [0.875, 1.0]]
	atajos = [[0.230, 0.292, 13.0]]
	escala_mapa = 540.0
	con_mar = true
	con_rocas = true
	con_rio = true
	n_hierba = 21000
	tinte_hierba = Vector3(0.80, 0.98, 0.62)
	luz = {"shader": "costa_cielo", "cielo": "cielo_barranc", "giro": 0.0, "fuerza": 1.0, "ambiente": 1.05, "exposicion": 1.18, "niebla": Color("b9cdd2"), "densidad": 0.0008,
		"sol": Vector3(-50, 25, 0), "color": Color("fff0d6"), "energia": 2.5, "sol_ligero": Vector3(-50, 25, 0), "color_ligero": Color("fff6e2")}
	var b := FileAccess.get_file_as_bytes(REJILLA)
	var m := NX * NZ
	for k in 4:
		var r: PackedFloat32Array = [_borde, _suelo, _campo, _rio][k]
		r.resize(m)
		for i in m:
			r[i] = b.decode_s16((k * m + i) * 2) * 0.01

func _de(r: PackedFloat32Array, x: float, z: float) -> float:
	var fx := clampf((x + 360.0) / CELDA, 0.0, NX - 1.001)
	var fz := clampf((z + 300.0) / CELDA, 0.0, NZ - 1.001)
	var i := int(fx)
	var j := int(fz)
	fx -= i
	fz -= j
	var c := j * NX + i
	return lerpf(lerpf(r[c], r[c + 1], fx), lerpf(r[c + NX], r[c + NX + 1], fx), fz)

func _frac(i: int) -> float:
	return float(posmod(i, n)) / n

func _abajo(i: int) -> bool:
	var f := _frac(i)
	return f > ABAJO.x and f < ABAJO.y

## Perfil de la pared: dos escalones irregulares y un pie de derrubios donde hay sitio.
func _cortado(x: float, z: float, d: float, bajo: float, alto: float, pie: float) -> float:
	var salto := alto - bajo
	if salto <= 0.0:
		return lerpf(alto, bajo, smoothstep(-4.0, 2.0, d))
	var repisa := 0.50 + 0.34 * _ruido.get_noise_2d(x * 2.8 + 50.0, z * 2.8)
	var h := lerpf(lerpf(alto, bajo + salto * repisa, smoothstep(-5.6, -2.9, d)), bajo, smoothstep(-1.3, 1.5, d))
	return h + pie * minf(salto * 0.09, 2.6) * smoothstep(7.0, 1.5, d) * smoothstep(-1.0, 1.0, d)

func _base(x: float, z: float) -> float:
	var d := _quebrado(x, z)
	return _cortado(x, z, d, _fondo(x, z), _arriba(x, z), 1.0)

## Distancia al borde, con entrantes y salientes
func _quebrado(x: float, z: float) -> float:
	return _de(_borde, x, z) + 5.0 * _ruido.get_noise_2d(x * 6.0 + 300.0, z * 6.0) + 7.0 * _ruido.get_noise_2d(x * 2.7, z * 2.7 + 90.0)

func _fondo(x: float, z: float) -> float:
	return _de(_suelo, x, z) + 0.9 * _ruido.get_noise_2d(x * 3.0, z * 3.0) * smoothstep(0.0, 3.0, _de(_suelo, x, z))

func _arriba(x: float, z: float) -> float:
	return _de(_campo, x, z) + 3.4 * _ruido.get_noise_2d(x * 1.5, z * 1.5) + 2.6 * _ruido.get_noise_2d(x * 7.0, z * 7.0 + 40.0) * smoothstep(-22.0, -4.0, _de(_borde, x, z))

func _mezcla(x: float, z: float, _h: float, h_pista: float, l: float, i: int) -> float:
	var d := _quebrado(x, z)
	var bajo := _fondo(x, z)
	var alto := _arriba(x, z)
	if _abajo(i):
		d = maxf(d, (11.4 - l) * 1.5)
		bajo = lerpf(h_pista, bajo + 0.3, smoothstep(9.0, 24.0, l))
		bajo -= smoothstep(5.4, 2.2, _de(_rio, x, z)) * lerpf(0.38, 1.0, smoothstep(5.5, 10.0, l))
	else:
		d = minf(d, -(12.0 - l) * 1.5)
		alto = lerpf(h_pista, alto + 0.8, smoothstep(10.0, 34.0, l))
	return _cortado(x, z, d, bajo, alto, smoothstep(13.0, 19.0, l))

func _costa(_x: float, _z: float, h: float) -> float:
	return h

func _vale(x: float, z: float) -> bool:
	return absf(_de(_borde, x, z) + 1.0) > 4.5 and _de(_rio, x, z) > 4.6 and not (z > 188.0 and altura(x, z) < 5.0)

func agua(x: float, z: float) -> float:
	return smoothstep(4.0, 2.4, _de(_rio, x, z))

func tope(i: int, lado: int) -> float:
	return _topes[posmod(i, n) * 2 + (1 if lado > 0 else 0)]

func mar_cerca(i: int) -> float:
	var f := _frac(i)
	var mar := smoothstep(0.425, 0.475, f) * smoothstep(0.56, 0.52, f)
	return maxf(mar * 0.85, 0.20 * smoothstep(0.27, 0.30, f) * smoothstep(0.50, 0.44, f))

## Con el terreno hecho: dónde empieza la roca a cada lado y dónde se pinta el atajo.
func _texturas() -> void:
	super()
	var bruto := PackedFloat32Array()
	bruto.resize(n * 2)
	for i in n:
		for k in 2:
			var s := -1.0 if k == 0 else 1.0
			bruto[i * 2 + k] = 1e6
			if not _abajo(i):
				continue
			var l := 7.0
			while l < 25.0:
				if punto(i, s * (l + 1.2)).y - punto(i, s * l).y > 1.25:
					bruto[i * 2 + k] = l + 0.3
					break
				l += 0.5
	_topes.resize(n * 2)
	for i in n:
		for k in 2:
			var t := 1e6
			for q in range(-2, 3):
				t = minf(t, bruto[posmod(i + q, n) * 2 + k])
			_topes[i * 2 + k] = t
	for a in atajos:
		for i in range(int(a[0] * n), int(a[1] * n) + 1):
			var l := atajo(i)
			if l == INF:
				continue
			var x := pts[i].x + der[i].x * l
			var z := pts[i].z + der[i].y * l
			var cx := int((x + TAM.x * 0.5) / CELDA)
			var cz := int((z + TAM.y * 0.5) / CELDA)
			for gz in range(cz - 3, cz + 5):
				for gx in range(cx - 3, cx + 5):
					var d := Vector2(gx * CELDA - TAM.x * 0.5 - x, gz * CELDA - TAM.y * 0.5 - z).length() * 1.75
					var c := gz * NX + gx
					if d < absf(lat[c]):
						lat[c] = d

# --- Terreno, mar y horizonte ----------------------------------------------

func _shader_terreno() -> Shader:
	return load("res://shaders/d_barranc_terreno.gdshader") if Detalle.activo else load("res://shaders/barranc_terreno.gdshader")

func _mar() -> void:
	var im := Image.create_from_data(NX, NZ, false, Image.FORMAT_RF, _rio.to_byte_array())
	im.convert(Image.FORMAT_RH)
	_mat_terreno.set_shader_parameter("rio", ImageTexture.create_from_image(im))
	var pl := PlaneMesh.new()
	pl.size = Vector2(6000, 6000)
	im = Image.create_from_data(NX, NZ, false, Image.FORMAT_RF, alt.to_byte_array())
	im.convert(Image.FORMAT_RH)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/costa_mar.gdshader")
	mat.set_shader_parameter("ruido", _tex_ruido)
	mat.set_shader_parameter("fondo", ImageTexture.create_from_image(im))
	mat.set_shader_parameter("tam_mundo", TAM + Vector2(CELDA, CELDA))
	mat.set_shader_parameter("hondura", Vector3(0.006, 0.105, 0.20))
	mat.set_shader_parameter("orilla", Vector3(0.10, 0.60, 0.58))
	mat.set_shader_parameter("bravo", 0.25)
	_pon(pl, mat, false)
	_alrededores()
	_torrente()

## El campo sigue más allá de la rejilla por el norte, el este y el oeste. El sur queda abierto al mar.
func _alrededores() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cerco := []                  # [punto del borde, hacia fuera]
	for k in 20:
		cerco.append([Vector2(360, lerpf(285, -300, k / 19.0)), Vector2(1, 0)])
	for k in 5:
		cerco.append([Vector2(360, -300), Vector2(1, 0).rotated(-PI * 0.5 * (k + 1) / 6.0)])
	for k in 25:
		cerco.append([Vector2(lerpf(360, -360, k / 24.0), -300), Vector2(0, -1)])
	for k in 5:
		cerco.append([Vector2(-360, -300), Vector2(0, -1).rotated(-PI * 0.5 * (k + 1) / 6.0)])
	for k in 20:
		cerco.append([Vector2(-360, lerpf(-300, 285, k / 19.0)), Vector2(-1, 0)])
	var lejos := [0.0, 40.0, 110.0, 230.0, 420.0, 700.0, 1150.0]
	for q in cerco:
		for d: float in lejos:
			var p: Vector2 = q[0] + q[1] * d
			var h := altura(q[0].x, q[0].y) if d == 0.0 else lerpf(altura(q[0].x, q[0].y), 36.0 + 16.0 * _ruido.get_noise_2d(p.x * 0.6, p.y * 0.6) + 8.0 * _ruido.get_noise_2d(p.x * 1.7, p.y * 1.7), smoothstep(0.0, 200.0, d))
			# El Toro, al noreste
			h += 150.0 * exp(-(p - Vector2(1150, -900)).length_squared() / 52000.0) + 60.0 * exp(-(p - Vector2(900, -1050)).length_squared() / 90000.0)
			st.add_vertex(Vector3(p.x, h, p.y))
	var w := lejos.size()
	for i in cerco.size() - 1:
		for k in w - 1:
			var a := i * w + k
			for q in [a, a + w, a + 1, a + 1, a + w, a + w + 1]:
				st.add_index(q)
	st.generate_normals()
	var malla := st.commit()
	var mi := _pon(malla, _mat_terreno, false)
	mi.extra_cull_margin = 100.0

func _lado_rio(i: int) -> float:
	var f := _frac(i)
	return 15.0 * tanh((f - VADOS[0]) / 0.0055) * tanh((f - VADOS[1]) / 0.0055)

func _torrente() -> void:
	var c := PackedVector3Array()
	for i in range(int(0.285 * n), int(0.459 * n)):
		c.append(punto(i, _lado_rio(i)))
	var fin := c[-1]
	for k in range(1, 20):
		var q := fin.lerp(Vector3(-28, 0, 262), k / 19.0)
		c.append(Vector3(q.x, altura(q.x, q.z), q.z))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var largo_r := 0.0
	for i in c.size():
		var y := 0.0
		for k in range(-4, 5):
			y += c[clampi(i + k, 0, c.size() - 1)].y
		y = maxf(y / 9.0 + 0.30, 0.06)
		var t := (c[mini(i + 1, c.size() - 1)] - c[maxi(i - 1, 0)])
		t.y = 0.0
		t = t.normalized()
		var d := Vector3(-t.z, 0, t.x) * 4.6
		if i > 0:
			largo_r += c[i].distance_to(c[i - 1])
		for l in [-1.0, 1.0]:
			st.set_uv(Vector2(l, largo_r))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(c[i].x, y, c[i].z) + d * l)
		if i > 0:
			var a := i * 2
			for q in [a - 2, a - 1, a, a - 1, a + 1, a]:
				st.add_index(q)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/torrente.gdshader")
	mat.set_shader_parameter("ruido", _tex_ruido)
	_pon(st.commit(), mat, false)

# --- Decorado --------------------------------------------------------------

func _decorado() -> void:
	var mat: Material = Detalle.pieza(_tex_ruido) if Detalle.activo else ConstructorMalla.material(0.95)
	_arbolado(mat)
	_canalo(mat)
	_piedras(mat)
	_cuevas()
	_moli(mat)
	_cala(mat)
	_mirador(mat)
	_campo_de_arriba(mat)
	_rotulos(mat)

func _copas(mat: Material, color: Color, r: Vector3, alto: float) -> Mesh:
	var b := ConstructorMalla.new()
	b.tubo(Vector3(0, -0.5, 0), Vector3(0.1, alto, 0), 0.2, 0.12, Color("5e4b3b"))
	b.bola(Vector3(0.1, alto + r.y * 0.6, 0), r, color, 7)
	b.bola(Vector3(-r.x * 0.5, alto + r.y * 0.2, r.z * 0.4), r * 0.6, color.darkened(0.1), 17, 0.18, 4, 6)
	return b.malla(mat)

func _choca_en(t: Transform3D, radio: float) -> void:
	if _lat_en(t.origin.x, t.origin.z) < 24.0:
		choques.append(Vector3(t.origin.x, t.origin.z, radio))

func _arbolado(mat: Material) -> void:
	# Pinos, más densos en la cala y en el borde
	for tipo in 2:
		var s: Array[Transform3D] = []
		for i in 120:
			s.append(_sitio(12.5, 45.0, 0.85, 1.55, 0.0))
		for t in s:
			_choca_en(t, 0.45)
		if Detalle.activo:
			var nom: String = ["pino_a", "pino_b"][tipo]
			Detalle.repartir(self, Detalle.malla(nom), Detalle.malla(nom + "_lejos"), s, 90.0, 700.0)
		else:
			_repartir(_copas(mat, Color("4d6a2f"), Vector3(2.5, 1.3, 2.3), 4.6), s)
	# Encinas y acebuches, sobre todo en el fondo del barranco
	var sa: Array[Transform3D] = []
	for i in 520:
		var t := _sitio(11.5, 45.0, 1.0, 1.9, 0.0)
		if _de(_borde, t.origin.x, t.origin.z) < 0.0 and i % 4 != 0:
			continue
		if t.origin.z > 185.0 and _de(_borde, t.origin.x, t.origin.z) > 0.0:
			continue
		sa.append(t)
		_choca_en(t, 0.45)
	var sm: Array[Transform3D] = []
	for i in 950:
		var t := _sitio(8.2, 45.0, 0.7, 1.6, 0.12)
		if t.origin.z < 190.0 or t.origin.y > 7.0:
			sm.append(t)
	_bosque(sa, sm)
	# Matas colgadas en las repisas de la roca
	for i in range(int(ABAJO.x * n), int(ABAJO.y * n)):
		for k in 2:
			if _topes[i * 2 + k] > 100.0 or _rng.randf() > 0.62:
				continue
			var p := punto(i, (_topes[i * 2 + k] + _rng.randf_range(0.8, 5.5)) * (-1.0 if k == 0 else 1.0))
			var e := _rng.randf_range(0.6, 1.5)
			sm.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(e, e * 1.25, e)), p - Vector3(0, 0.25, 0)))
	if Detalle.activo:
		Detalle.repartir(self, Detalle.malla("acebuche"), Detalle.malla("acebuche_lejos"), sa, 70.0, 500.0)
		Detalle.repartir(self, Detalle.malla("mata"), Detalle.malla("mata_lejos"), sm, 50.0, 330.0)
		_hierba_detalle()
	else:
		_repartir(_copas(mat, Color("56703a"), Vector3(1.9, 1.2, 1.7), 1.6), sa)
		var ma := ConstructorMalla.new()
		ma.bola(Vector3(0, 0.3, 0), Vector3(0.95, 0.6, 0.85), Color("4f6c30"), 9, 0.25, 4, 6)
		_repartir(ma.malla(mat), sm, false, 260.0)
	_canas(mat)

## Arboleda al pie de las paredes y una hilera asomada al borde.
func _bosque(sa: Array[Transform3D], sm: Array[Transform3D]) -> void:
	var pinos: Array[Transform3D] = []
	for i in range(int(ABAJO.x * n), int(0.60 * n)):
		for k in 2:
			var s := -1.0 if k == 0 else 1.0
			var t := _topes[i * 2 + k]
			if t > 100.0:
				continue
			if t > 15.0:
				for v in 2:
					var l := _rng.randf_range(maxf(11.5, t - 9.0), t + 1.0)
					var p := punto(i, l * s)
					if _rng.randf() > 0.62 or not _vale_fondo(p):
						continue
					var e := _rng.randf_range(1.0, 2.3)
					if v == 0:
						var tr := Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(e, e * 1.15, e)), p - Vector3(0, 0.1, 0))
						sa.append(tr)
						_choca_en(tr, 0.5)
					else:
						sm.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * e), p - Vector3(0, 0.15, 0)))
			# Borde de arriba
			if _rng.randf() < 0.42:
				var l := t + 3.0
				while l < 38.0 and punto(i, (l + 1.5) * s).y - punto(i, l * s).y > 0.9:
					l += 1.0
				var p := punto(i, (l + _rng.randf_range(1.0, 7.0)) * s)
				var e := _rng.randf_range(0.8, 1.6)
				var tr := Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(e, e, e)), p - Vector3(0, 0.3, 0))
				if p.y > 14.0 and _lat_en(p.x, p.z) > 13.0:
					(pinos if _rng.randf() < 0.45 else sa).append(tr)
	if Detalle.activo:
		Detalle.repartir(self, Detalle.malla("pino_b"), Detalle.malla("pino_b_lejos"), pinos, 70.0, 600.0)
	else:
		sa.append_array(pinos)

func _vale_fondo(p: Vector3) -> bool:
	if p.z > 186.0 and p.y < 6.0:
		return false
	for a in atajos:
		if absf(_lat_en(p.x, p.z)) < 8.5:
			return false
	return _de(_rio, p.x, p.z) > 4.4

## Cañas a los dos lados del torrente, menos en los vados.
func _canas(mat: Material) -> void:
	var b := ConstructorMalla.new()
	var azar := RandomNumberGenerator.new()
	azar.seed = 9
	for k in 15:
		var p := Vector3(azar.randf_range(-0.7, 0.7), 0, azar.randf_range(-0.7, 0.7))
		var h := azar.randf_range(2.2, 3.9)
		var punta := p + Vector3(azar.randf_range(-0.5, 0.5), h, azar.randf_range(-0.5, 0.5))
		b.tubo(p - Vector3(0, 0.4, 0), punta, 0.024, 0.012, Color("c3cf74"), 3)
		for j in 6:
			var q := p.lerp(punta, 0.30 + j * 0.13)
			var g := azar.randf() * TAU
			var d := Vector3(cos(g), 0, sin(g))
			var v := Vector3(-d.z, 0, d.x) * 0.10
			var c := Color("a9cf5a").lerp(Color("d6e07c"), azar.randf())
			b.tri(q - v, q + v, q + d * 0.75 + Vector3(0, 0.15, 0), c, q - Vector3(0, 3, 0))
			b.tri(q + v, q - v, q + d * 0.75 + Vector3(0, 0.15, 0), c, q + Vector3(0, 3, 0))
		b.tubo(punta, punta + Vector3(0.12, 0.5, 0), 0.06, 0.01, Color("c9b98a"), 4)
	var malla := b.malla(mat)
	var s: Array[Transform3D] = []
	for i in range(int(0.286 * n), int(0.457 * n)):
		var l := _lado_rio(i)
		for k in [-1.0, 1.0]:
			var q: float = l + k * _rng.randf_range(3.9, 6.0)
			if absf(q) < 9.0 or _rng.randf() > 0.72 or absf(q) > tope(i, int(signf(q))) - 0.5:
				continue
			var e := _rng.randf_range(0.8, 1.25)
			s.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(e, e, e)), punto(i, q)))
	Detalle.repartir(self, malla, null, s, 190.0, 0.0)

## Ensanche con huertos: naranjos en hilera, bancales y dos casas.
func _canalo(mat: Material) -> void:
	var b := ConstructorMalla.new()
	b.tubo(Vector3(0, -0.4, 0), Vector3(0, 1.1, 0), 0.14, 0.10, Color("6d5442"))
	if not Detalle.activo:
		b.bola(Vector3(0, 1.95, 0), Vector3(1.25, 1.1, 1.25), Color("3f7a2c"), 5, 0.14, 6, 9)
	var azar := RandomNumberGenerator.new()
	azar.seed = 31
	for k in 26:
		var g := azar.randf() * TAU
		var y := azar.randf_range(-0.55, 0.75)
		var r := sqrt(maxf(1.0 - y * y, 0.0)) * 1.24
		b.bola(Vector3(cos(g) * r, 1.95 + y * 1.06, sin(g) * r), Vector3.ONE * 0.12, Color("ffa01e"), k, 0.0, 3, 5)
	var s: Array[Transform3D] = []
	for i in range(int(0.240 * n), int(0.284 * n), 3):
		for l in [8.4, 18.2, 22.4]:
			if l > tope(i, 1) - 2.5 or (l < 10.0 and absf(atajo(i) - l) < 4.2):
				continue
			s.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.9, 1.1)), punto(i, l)))
			choques.append(Vector3(s[-1].origin.x, s[-1].origin.z, 0.4))
	Detalle.repartir(self, b.malla(mat), null, s, 150.0, 0.0)
	if Detalle.activo:
		var copa: Array[Transform3D] = []
		for t in s:
			for g in [0.0, 2.1, 4.2]:
				copa.append(Transform3D(t.basis * Basis(Vector3.UP, g).scaled(Vector3(1.25, 1.55, 1.25)), t.origin + Vector3(cos(g) * 0.35, 1.45, sin(g) * 0.35)))
		Detalle.repartir(self, Detalle.malla("mata"), Detalle.malla("mata_lejos"), copa, 60.0, 260.0)
	for q in [[0.252, -21.0, 0.0], [0.272, -20.0, PI]]:
		var i := int(q[0] * n)
		var p := punto(i, q[1])
		_casa(mat, Vector2(p.x, p.z), rumbo(i) + PI * 0.5 + q[2])

func _casa(mat: Material, p: Vector2, giro: float) -> void:
	_colocar_en(Detalle.decorado("casa") if Detalle.activo else _casa_simple(mat), p, giro, 0.1)
	if _lat_en(p.x, p.y) < 27.0:
		for x in [-4.5, 0.0, 4.5, 9.0]:
			var c := Basis(Vector3.UP, giro) * Vector3(x, 0, 0)
			choques.append(Vector3(p.x + c.x, p.y + c.z, 4.0 if x < 6.0 else 3.2))

func _piedras(mat: Material) -> void:
	var caliza := Color(1.10, 1.06, 0.98)
	var s: Array[Transform3D] = []
	for i in 260:
		s.append(_sitio(10.8, 45.0, 0.4, 1.5, 0.12))
	# Bloques desprendidos al pie de la pared y cantos del torrente
	for i in range(int(0.24 * n), int(0.46 * n)):
		for k in 2:
			if _topes[i * 2 + k] < 100.0 and _rng.randf() < 0.20:
				var e := _rng.randf_range(0.9, 2.4)
				var p := punto(i, (_topes[i * 2 + k] - 0.2) * (-1.0 if k == 0 else 1.0))
				s.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(e, e, e)), p))
		if _frac(i) > 0.286 and _rng.randf() < 0.75:
			var l := _lado_rio(i) + _rng.randf_range(-3.6, 3.6)
			var e := _rng.randf_range(0.18, 0.5)
			if absf(l) > 7.0:
				s.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(e, e, e)), punto(i, l)))
	if Detalle.activo:
		var partes: Array = [[], [], []]
		for i in s.size():
			partes[i % 3].append(s[i])
		for k in 3:
			var q: Array[Transform3D] = []
			q.assign(partes[k])
			Detalle.repartir(self, _oscuro(Detalle.malla("piedra_%d" % (k + 1)), caliza), null, q, 200.0, 0.0)
	else:
		var ro := ConstructorMalla.new()
		ro.bola(Vector3(0, 0.15, 0), Vector3(0.7, 0.55, 0.6), Color("b9ad96"), 4, 0.28, 4, 6)
		_repartir(ro.malla(mat), s)

## Punto de la pared a esa altura sobre el camino, y hacia dónde mira.
func _en_pared(i: int, lado: int, sube: float) -> Transform3D:
	var l := tope(i, lado)
	if l > 100.0:
		return Transform3D(Basis.IDENTITY, Vector3(0, -50, 0))
	l -= 1.0
	var y := pts[i].y + sube
	while l < 42.0 and punto(i, l * lado).y < y:
		l += 0.25
	var d := Vector3(-der[i].x * lado, 0, -der[i].y * lado)
	var p := punto(i, l * lado)
	return Transform3D(Basis(Vector3.UP.cross(d), Vector3.UP, d), Vector3(p.x, y, p.z))

## Cuevas: el terreno las pinta en la pared. [fracción, lado, altura, ancho]
const CUEVAS := [[0.172, 1, 5.0, 2.6], [0.218, -1, 6.0, 3.0], [0.262, 1, 9.0, 5.0], [0.298, -1, 12.0, 4.2], [0.325, 1, 7.0, 5.6], [0.342, 1, 16.0, 3.4],
	[0.358, -1, 10.0, 4.4], [0.372, 1, 13.0, 6.2], [0.390, 1, 6.0, 4.0], [0.398, 1, 16.0, 3.6], [0.432, 1, 9.0, 5.0], [0.448, -1, 12.0, 4.0], [0.53, -1, 8.0, 4.6], [0.395, -1, 14.0, 3.6]]
func _cuevas() -> void:
	var c := PackedVector4Array()
	for q in CUEVAS:
		var t := _en_pared(int(q[0] * n), q[1], q[2])
		c.append(Vector4(t.origin.x, t.origin.y, t.origin.z, q[3]))
	_mat_terreno.set_shader_parameter("cuevas", c)

## Casas encajadas en la pared, como las del Molí de Baix.
func _moli(mat: Material) -> void:
	var cal := Color("f3eee2")
	for q in [[0.406, 9.5, 7.0, 4.6], [0.4125, 11.0, 5.0, 3.6], [0.418, 8.0, 6.0, 4.4]]:
		var t := _en_pared(int(q[0] * n), -1, q[1])
		if t.origin.y < -20.0:
			continue
		var w: float = q[2]
		var h: float = q[3]
		var b := ConstructorMalla.new()
		b.caja(Vector3(0, h * 0.5, -0.9), Vector3(w, h, 5.0), cal)
		b.caja(Vector3(0, -0.7, -0.9), Vector3(w + 0.5, 1.5, 5.3), Color("cbbb9c"))
		b.loft([[Vector3(-w * 0.55, h, -3.4), Vector3(w * 0.55, h, -3.4), Vector3(w * 0.55, h + 1.2, -3.4), Vector3(-w * 0.55, h + 1.2, -3.4)],
			[Vector3(-w * 0.55, h - 0.1, 2.1), Vector3(w * 0.55, h - 0.1, 2.1), Vector3(w * 0.55, h + 0.12, 2.1), Vector3(-w * 0.55, h + 0.12, 2.1)]], Color("b5653f"))
		for x in [-0.28, 0.28]:
			b.caja(Vector3(x * w, h * 0.62, 1.62), Vector3(0.85, 1.15, 0.1), Color("2f6b4f"))
		b.caja(Vector3(0, 1.05, 1.62), Vector3(1.05, 2.1, 0.1), Color("5a3f2b"))
		var mi := _pon(b.malla(mat), null)
		mi.material_override = null
		mi.transform = t

## Cala Galdana: sombrillas de brezo, caseta, llaüts y el islote con pinos.
func _cala(mat: Material) -> void:
	var b := ConstructorMalla.new()
	b.tubo(Vector3(0, -0.5, 0), Vector3(0, 2.5, 0), 0.06, 0.05, Color("8a6238"), 6)
	_torno(b, Vector3.ZERO, [Vector2(1.75, 2.15), Vector2(1.0, 2.6), Vector2(0.05, 3.05)], 12, func(u, _y): return Color("b99a5e") if int(u * 12.0) % 2 == 0 else Color("a5854b"))
	_torno(b, Vector3.ZERO, [Vector2(0.05, 2.75), Vector2(1.7, 2.1)], 12, func(_u, _y): return Color("7d6238"))
	for l in [-1.0, 1.0]:
		b.caja(Vector3(l * 1.05, 0.32, 0.5), Vector3(0.66, 0.10, 1.9), Color("f4f1e8"))
		b.caja(Vector3(l * 1.05, 0.52, -0.62), Vector3(0.66, 0.10, 0.75), Color("2f86b5"), Basis(Vector3.RIGHT, 0.7))
		for z in [-0.3, 1.3]:
			b.caja(Vector3(l * 1.05, 0.12, z), Vector3(0.6, 0.35, 0.06), Color("d9d4c6"))
	var s: Array[Transform3D] = []
	for i in range(int(0.476 * n), int(0.517 * n), 3):
		for l in [11.5, 16.0]:
			var p := punto(i, l)
			if p.y > 0.7:
				s.append(Transform3D(Basis(Vector3.UP, rumbo(i) + PI * 0.5), p))
				choques.append(Vector3(p.x, p.z, 0.5))
	Detalle.repartir(self, b.malla(mat), null, s, 320.0, 0.0)
	# Caseta de la playa, del lado de tierra
	var ca := ConstructorMalla.new()
	ca.caja(Vector3(0, 1.5, 0), Vector3(7.0, 3.2, 4.0), Color("efe7d3"))
	ca.caja(Vector3(0, 3.25, 0.5), Vector3(8.0, 0.25, 6.0), Color("8a6238"))
	ca.caja(Vector3(0, 1.75, 2.02), Vector3(4.6, 1.3, 0.1), Color("3b2c20"))
	ca.caja(Vector3(0, 1.05, 2.3), Vector3(5.0, 0.12, 0.7), Color("a9814f"))
	for x in [-3.7, 3.7]:
		ca.tubo(Vector3(x, 0, 3.2), Vector3(x, 3.2, 3.2), 0.08, 0.08, Color("8a6238"))
	var i0 := int(0.484 * n)
	var p0 := punto(i0, -14.0)
	_colocar_en(ca.malla(mat), Vector2(p0.x, p0.z), rumbo(i0) - PI * 0.5, 0.0)
	for x in [-2.4, 0.0, 2.4]:
		var c := p0 + Basis(Vector3.UP, rumbo(i0) - PI * 0.5) * Vector3(x, 0, 0)
		choques.append(Vector3(c.x, c.z, 2.1))
	for q in [[Vector2(8, 268), 0.6, Color("2467a0")], [Vector2(38, 276), 1.2, Color("a5372b")], [Vector2(62, 264), 0.2, Color("2f6b4f")], [Vector2(22, 288), 2.0, Color("2467a0")]]:
		var mi := _pon(_llaut(mat, Color("f4f1e8"), q[2]), null)
		mi.material_override = null
		mi.position = Vector3(q[0].x, -0.32, q[0].y)
		mi.rotation.y = q[1]
	var pi: Array[Transform3D] = []
	for q in [Vector2(90, 276), Vector2(95, 279), Vector2(88, 280)]:
		pi.append(Transform3D(Basis(Vector3.UP, q.x).scaled(Vector3.ONE * 0.9), Vector3(q.x, altura(q.x, q.y) - 0.2, q.y)))
	if Detalle.activo:
		Detalle.repartir(self, Detalle.malla("pino_a"), Detalle.malla("pino_a_lejos"), pi, 90.0, 700.0)
	else:
		_repartir(_copas(mat, Color("4d6a2f"), Vector3(2.5, 1.3, 2.3), 4.6), pi)

## Torre de piedra y pretil asomados al barranco.
func _mirador(mat: Material) -> void:
	var b := ConstructorMalla.new()
	var piedra := Color("c4b08a")
	_torno(b, Vector3.ZERO, [Vector2(3.6, -2.0), Vector2(3.1, 5.4), Vector2(3.35, 5.5), Vector2(3.35, 6.5), Vector2(2.7, 6.5), Vector2(2.7, 5.6), Vector2(0.0, 5.6)], 24, func(_u, y): return piedra if y < 5.4 else piedra.lightened(0.12))
	b.caja(Vector3(0, 1.1, 3.25), Vector3(1.1, 2.2, 0.5), Color("40342a"))
	var m: Material = Detalle.pieza(_tex_ruido, "piedras_alb", 0.35, 0.9, 0.95) if Detalle.activo else mat
	var i := int(0.806 * n)
	var p := punto(i, -14.5)
	_colocar_en(b.malla(m), Vector2(p.x, p.z), rumbo(i) + PI * 0.5)
	choques.append(Vector3(p.x, p.z, 3.4))

func _campo_de_arriba(mat: Material) -> void:
	for q in [[0.05, 22.0, 0.3], [0.90, 24.0, 2.8], [0.72, 26.0, 0.9]]:
		var i := int(q[0] * n)
		var p := punto(i, q[1])
		_casa(mat, Vector2(p.x, p.z), rumbo(i) + q[2])
	if Detalle.activo:
		for k in 2:
			var s: Array[Transform3D] = []
			for i in 40:
				var t := _sitio(16.0, 40.0, 0.95, 1.1, 0.0)
				if t.origin.y > 33.0 and s.size() < 9:
					s.append(t)
			var nom: String = ["vaca_a", "vaca_b"][k]
			Detalle.repartir(self, Detalle.decorado(nom), Detalle.decorado(nom + "_lejos"), s, 70.0, 420.0)

## Tablillas de madera con el nombre de cada lugar
func _rotulos(mat: Material) -> void:
	for q in [["CAMÍ REIAL", 0.022, 8.2], ["PAS D'EN REVULL", 0.134, 8.0], ["ES CANALÓ", 0.233, -8.4], ["TORRENT D'ALGENDAR", 0.293, -8.4], ["MOLÍ DE BAIX", 0.392, 8.4],
		["CALA GALDANA", 0.468, -8.6], ["MIRADOR DES TORRETÓ", 0.765, 8.2]]:
		var i := int(q[1] * n)
		var b := ConstructorMalla.new()
		var w: float = 0.30 * str(q[0]).length() + 0.7
		for x in [-0.32, 0.32]:
			b.tubo(Vector3(x * w, -0.5, 0), Vector3(x * w, 2.15, 0), 0.07, 0.06, Color("6d5442"))
		var ta := ConstructorMalla.new()
		ta.caja(Vector3(0, 1.75, 0.07), Vector3(w, 0.78, 0.09), Color("c79a63"))
		var p := punto(i, q[2])
		var mi := _colocar_en(b.malla(mat), Vector2(p.x, p.z), rumbo(i) - 0.25 * signf(q[2]))
		# La tabla se lee también a la sombra
		var ma := ConstructorMalla.material(0.9)
		ma.emission_enabled = true
		ma.emission = Color(0.30, 0.21, 0.12)
		var ti := MeshInstance3D.new()
		ti.mesh = ta.malla(ma)
		mi.add_child(ti)
		var t := Label3D.new()
		t.text = q[0]
		t.font = preload("res://fuentes/barlow-condensed-latin-700-italic.woff2")
		t.font_size = 110
		t.outline_size = 0
		t.pixel_size = 0.0056
		t.modulate = Color("3a2412")
		t.position = Vector3(0, 1.75, 0.13)
		mi.add_child(t)
