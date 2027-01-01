class_name Circuito
extends Node3D
## Trazado, terreno y decorado de Es Pla. Todo se genera al arrancar a partir de PUNTOS.

## Puntos de paso del camino (x, z) en metros. -Z es el norte. La salida está en el primero.
const PUNTOS: Array[Vector2] = [
	Vector2(-60, 158), Vector2(40, 150), Vector2(125, 168), Vector2(205, 138), Vector2(222, 70),
	Vector2(165, 28), Vector2(90, 48), Vector2(18, 66), Vector2(-32, 22), Vector2(8, -36),
	Vector2(90, -38), Vector2(182, -50), Vector2(222, -118), Vector2(160, -172), Vector2(62, -142),
	Vector2(-30, -168), Vector2(-118, -138), Vector2(-138, -66), Vector2(-104, -12), Vector2(-165, 32),
	Vector2(-222, 92), Vector2(-155, 152)]
const PASO := 2.0
const CELDA := 3.0
const NX := 241
const NZ := 201
const TAM := Vector2((NX - 1) * CELDA, (NZ - 1) * CELDA)

## Tramos con pared seca: [lado (-1 izquierda, 1 derecha), inicio, fin] en fracción de vuelta.
const MUROS := [
	[-1, 0.0, 0.115], [1, 0.015, 0.13], [1, 0.20, 0.27], [-1, 0.285, 0.36], [1, 0.30, 0.345],
	[-1, 0.42, 0.50], [1, 0.455, 0.54], [-1, 0.585, 0.64], [1, 0.655, 0.74], [-1, 0.67, 0.73],
	[1, 0.80, 0.85], [-1, 0.86, 0.90], [-1, 0.945, 1.0], [1, 0.95, 1.0]]
## Rocas y balas de paja en la pista: [fracción de vuelta, desplazamiento lateral, es_bala]
const OBSTACULOS := [
	[0.085, 3.0, true], [0.155, -3.4, false], [0.235, 2.6, true], [0.325, -2.8, true], [0.405, 3.2, false],
	[0.475, -2.4, true], [0.53, 3.0, true], [0.615, -3.2, false], [0.695, 2.4, true], [0.765, -3.0, false],
	[0.835, 2.8, true], [0.915, -2.6, true]]
## Barreras de acebuche al final de algunos tramos de pared: [fracción de vuelta, lado]
const BARRERAS := [[0.115, -1.0], [0.345, 1.0], [0.64, -1.0], [0.85, 1.0]]
const VIOLETA := Color("a92bff")
## Aros de turbo: [fracción de vuelta, desplazamiento lateral]
const BIDONES := [[0.12, -2.0], [0.37, 2.0], [0.57, -2.5], [0.79, 2.5]]
const SALTOS := [[0.265, 2.1], [0.505, 2.5], [0.725, 2.2]]

# Lo que cambia de un circuito a otro. Cada circuito nuevo es una clase que hereda de esta.
var puntos: Array[Vector2] = PUNTOS
var muros := MUROS
var obstaculos := OBSTACULOS
var aros := BIDONES
var saltos := SALTOS
var barreras := BARRERAS
var atajos := []                    # Caminos alternativos: [inicio, fin, desplazamiento lateral]
var con_rocas := false              # Paredes de roca contra las que se choca
var con_rio := false
var escala_mapa := 480.0
var con_mar := false               # El coche puede caer al agua
var ventoso := false
var n_hierba := 24000
var tinte_hierba := Vector3(0.95, 0.92, 0.78)
var luz := {"cielo": "cielo", "giro": 0.2826, "fuerza": 1.25, "ambiente": 1.15, "exposicion": 1.25, "niebla": Color("a9b4bb"), "densidad": 0.0015,
	"sol": Vector3(-24, -128, 0), "color": Color("ffdfb4"), "energia": 2.3, "sol_ligero": Vector3(-42, -128, 0), "color_ligero": Color("fff0d2")}

## Circuitos disponibles, en el orden del menú. El identificador también separa marcas, fantasmas y clasificaciones.
const IDS := ["es_pla_1", "tramontana_1", "barranc_1"]

var pts := PackedVector3Array()
var tan := PackedVector2Array()
var der := PackedVector2Array()
var curva := PackedFloat32Array()
var n := 0
var largo := 0.0
var alt := PackedFloat32Array()
var lat := PackedFloat32Array()
## Obstáculos con los que se choca: x, z, radio
var choques: Array[Vector3] = []
var bidones: Array[Node3D] = []
var _por_celda := {}               # Obstáculos por celdas de 8 m, para los rivales

var _ruido := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()
var _tex_ruido: ImageTexture
var _mat_terreno: ShaderMaterial

func generar() -> void:
	_rng.seed = 1948
	_ruido.seed = 7
	_ruido.frequency = 0.0065
	_ruido.fractal_octaves = 3
	_trazar()
	_relieve()
	_texturas()
	_malla_terreno()
	_mar()
	_muros()
	_decorado()
	_elementos_pista()

# --- Trazado ---------------------------------------------------------------

func _trazar() -> void:
	var fino := PackedVector2Array()
	var m := puntos.size()
	for i in m:
		for k in 60:
			fino.append(puntos[i].cubic_interpolate(puntos[(i + 1) % m], puntos[(i - 1 + m) % m], puntos[(i + 2) % m], k / 60.0))
	var total := 0.0
	for i in fino.size():
		total += fino[i].distance_to(fino[(i + 1) % fino.size()])
	n = int(total / PASO)
	var paso := total / n
	largo = total
	var acum := 0.0
	var j := 0
	for i in n:
		var meta := i * paso
		while true:
			var d := fino[j].distance_to(fino[(j + 1) % fino.size()])
			if acum + d >= meta or j >= fino.size() - 1:
				var q := fino[j].lerp(fino[(j + 1) % fino.size()], (meta - acum) / maxf(d, 1e-5))
				pts.append(Vector3(q.x, 0, q.y))
				break
			acum += d
			j += 1
	for i in n:
		var a := pts[(i - 1 + n) % n]
		var b := pts[(i + 1) % n]
		var t := Vector2(b.x - a.x, b.z - a.z).normalized()
		tan.append(t)
		der.append(Vector2(-t.y, t.x))
	for i in n:
		curva.append(tan[(i - 2 + n) % n].angle_to(tan[(i + 2) % n]) / (4.0 * paso))
	# Perfil longitudinal suavizado, con saltos
	var bruto := PackedFloat32Array()
	for i in n:
		bruto.append(_base(pts[i].x, pts[i].z))
	for i in n:
		var s := 0.0
		for k in range(-12, 13):
			s += bruto[(i + k + n) % n]
		pts[i].y = s / 25.0
	for salto in saltos:
		var c := int(salto[0] * n)
		for k in range(-9, 4):
			# Rampa larga de subida y caída corta
			var f := pow((k + 9) / 9.0, 1.7) if k <= 0 else 1.0 - k / 4.0
			pts[(c + k + n) % n].y += salto[1] * f

func _base(x: float, z: float) -> float:
	return 11.0 + 11.0 * _ruido.get_noise_2d(x, z)

func _relieve() -> void:
	alt.resize(NX * NZ)
	lat.resize(NX * NZ)
	var mejor := PackedFloat32Array()
	var cual := PackedInt32Array()
	mejor.resize(NX * NZ)
	mejor.fill(1e9)
	cual.resize(NX * NZ)
	cual.fill(-1)
	var radio := 13
	for i in range(0, n, 2):
		var p := pts[i]
		var cx := int((p.x + TAM.x * 0.5) / CELDA)
		var cz := int((p.z + TAM.y * 0.5) / CELDA)
		for gz in range(maxi(cz - radio, 0), mini(cz + radio + 1, NZ)):
			var dz := gz * CELDA - TAM.y * 0.5 - p.z
			for gx in range(maxi(cx - radio, 0), mini(cx + radio + 1, NX)):
				var dx := gx * CELDA - TAM.x * 0.5 - p.x
				var d := dx * dx + dz * dz
				var c := gz * NX + gx
				if d < mejor[c]:
					mejor[c] = d
					cual[c] = i
	for gz in NZ:
		for gx in NX:
			var c := gz * NX + gx
			var x := gx * CELDA - TAM.x * 0.5
			var z := gz * CELDA - TAM.y * 0.5
			var h := _base(x, z)
			lat[c] = 40.0
			if cual[c] >= 0:
				var i := cual[c]
				var dv := Vector2(x - pts[i].x, z - pts[i].z)
				var l := dv.dot(der[i])
				var a := clampf(dv.dot(tan[i]) / PASO, -2.0, 2.0)
				var h_pista := lerpf(pts[i].y, pts[(i + int(signf(a)) * 2 + n) % n].y, absf(a) * 0.5)
				lat[c] = signf(l) * sqrt(mejor[c]) if absf(l) < 0.01 else signf(l) * maxf(absf(l), sqrt(mejor[c]) * 0.98 if absf(a) >= 2.0 else 0.0)
				h_pista += 0.35 * smoothstep(5.5, 8.0, absf(lat[c]))
				h = _mezcla(x, z, h, h_pista, absf(lat[c]), i)
			alt[c] = _costa(x, z, h)

## Del camino al campo: a partir de 10 m manda el relieve natural.
func _mezcla(_x: float, _z: float, h: float, h_pista: float, l: float, _i: int) -> float:
	return lerpf(h_pista, h + 1.0, smoothstep(10.0, 34.0, l))

## Metros desde el centro hasta una pared de roca; INF si no hay.
func tope(_i: int, _lado: int) -> float:
	return INF

## Cuánta agua hay bajo las ruedas, de 0 a 1.
func agua(_x: float, _z: float) -> float:
	return 0.0

## Centro del camino alternativo en ese punto; INF si no hay.
func atajo(i: int) -> float:
	for a in atajos:
		var f := float(posmod(i, n)) / n
		if f > a[0] and f < a[1]:
			return a[2] * smoothstep(a[0], a[0] + 0.016, f) * smoothstep(a[1], a[1] - 0.016, f)
	return INF

## Baja el terreno hasta el mar en la orilla.
func _costa(x: float, z: float, h: float) -> float:
	var borde := Vector2(x / 350.0, z / 290.0).length()
	borde += 0.05 * _ruido.get_noise_2d(x * 3.0 + 900.0, z * 3.0)
	return lerpf(h, -7.0, smoothstep(0.84, 1.02, borde))

## Empuje del viento en m/s² (x, z) en ese punto de la pista.
func viento(_i: int) -> Vector2:
	return Vector2.ZERO

## Movimiento del decorado en cada fotograma.
func animar(_dt: float, _camara: Camera3D, _i: int) -> void:
	pass

## Cuánto se oye el mar, de 0 a 1.
func mar_cerca(_i: int) -> float:
	return 0.0

## Si se puede plantar algo ahí.
func _vale(_x: float, _z: float) -> bool:
	return true

func altura(x: float, z: float) -> float:
	var fx := clampf((x + TAM.x * 0.5) / CELDA, 0.0, NX - 1.001)
	var fz := clampf((z + TAM.y * 0.5) / CELDA, 0.0, NZ - 1.001)
	var i := int(fx)
	var j := int(fz)
	fx -= i
	fz -= j
	var c := j * NX + i
	# Mismos dos triángulos que la malla visible
	if fx + fz <= 1.0:
		return alt[c] + fx * (alt[c + 1] - alt[c]) + fz * (alt[c + NX] - alt[c])
	return alt[c + NX + 1] + (1.0 - fx) * (alt[c + NX] - alt[c + NX + 1]) + (1.0 - fz) * (alt[c + 1] - alt[c + NX + 1])

func choques_cerca(x: float, z: float) -> Array:
	if _por_celda.is_empty():
		for c in choques:
			for a in [-1, 0, 1]:
				for b in [-1, 0, 1]:
					_por_celda.get_or_add(Vector2i(floori(c.x / 8.0) + a, floori(c.y / 8.0) + b), []).append(c)
	return _por_celda.get(Vector2i(floori(x / 8.0), floori(z / 8.0)), [])

## Punto de la pista más cercano, buscando alrededor del último conocido.
func cercano(x: float, z: float, desde: int, margen := 10) -> int:
	var mejor := 1e18
	var r := desde
	for k in range(-margen, margen + 1):
		var i := posmod(desde + k, n)
		var dx := pts[i].x - x
		var dz := pts[i].z - z
		var d := dx * dx + dz * dz
		if d < mejor:
			mejor = d
			r = i
	return r

func punto(i: int, l: float) -> Vector3:
	i = posmod(i, n)
	var x := pts[i].x + der[i].x * l
	var z := pts[i].z + der[i].y * l
	return Vector3(x, altura(x, z), z)

func rumbo(i: int) -> float:
	var t := tan[posmod(i, n)]
	return atan2(-t.x, -t.y)

func hay_muro(i: int, lado: int) -> bool:
	var f := float(posmod(i, n)) / n
	for m in muros:
		if m[0] == lado and f >= m[1] and f <= m[2]:
			return true
	return false

# --- Mallas ----------------------------------------------------------------

func _texturas() -> void:
	var r := FastNoiseLite.new()
	r.seed = 3
	r.frequency = 0.02
	r.fractal_octaves = 4
	var im := r.get_seamless_image(256, 256)
	im.generate_mipmaps()
	_tex_ruido = ImageTexture.create_from_image(im)

func _malla_terreno() -> void:
	var v := PackedVector3Array()
	var no := PackedVector3Array()
	var ix := PackedInt32Array()
	v.resize(NX * NZ)
	no.resize(NX * NZ)
	for j in NZ:
		for i in NX:
			var c := j * NX + i
			v[c] = Vector3(i * CELDA - TAM.x * 0.5, alt[c], j * CELDA - TAM.y * 0.5)
			var hx := alt[c + (1 if i < NX - 1 else 0)] - alt[c - (1 if i > 0 else 0)]
			var hz := alt[c + (NX if j < NZ - 1 else 0)] - alt[c - (NX if j > 0 else 0)]
			no[c] = Vector3(-hx, 2.0 * CELDA, -hz).normalized()
	for j in NZ - 1:
		for i in NX - 1:
			var c := j * NX + i
			ix.append_array([c, c + 1, c + NX, c + 1, c + NX + 1, c + NX])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = no
	arr[Mesh.ARRAY_INDEX] = ix
	var im := Image.create_from_data(NX, NZ, false, Image.FORMAT_RF, lat.to_byte_array())
	im.convert(Image.FORMAT_RH)
	var mat := ShaderMaterial.new()
	mat.shader = _shader_terreno()
	if Detalle.activo:
		for par in [["tierra", "tierra_alb"], ["tierra_n", "tierra_nrm"], ["hierbas", "hierbas_alb"], ["piedras", "piedras_alb"], ["piedras_n", "piedras_nrm"]]:
			mat.set_shader_parameter(par[0], Detalle.tex(par[1]))
	mat.set_shader_parameter("distancia", ImageTexture.create_from_image(im))
	mat.set_shader_parameter("ruido", _tex_ruido)
	mat.set_shader_parameter("tam_mundo", TAM + Vector2(CELDA, CELDA))
	_mat_terreno = mat
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_pon(m, mat, false)

func _shader_terreno() -> Shader:
	return load("res://shaders/d_terreno.gdshader") if Detalle.activo else preload("res://shaders/terreno.gdshader")

func _pon(m: Mesh, mat: Material, sombra := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	if not sombra:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

func _mar() -> void:
	var pl := PlaneMesh.new()
	pl.size = Vector2(5000, 5000)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/d_mar.gdshader") if Detalle.activo else preload("res://shaders/mar.gdshader")
	mat.set_shader_parameter("ruido", _tex_ruido)
	_pon(pl, mat, false)

## Pared seca con volumen irregular y piedras sueltas de coronación.
func _muros_detalle() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var azar := RandomNumberGenerator.new()
	azar.seed = 5
	var piedras: Array = [[], [], [], []]
	var perfil := [Vector2(-0.46, -0.7), Vector2(-0.44, 0.05), Vector2(-0.35, 0.62), Vector2(-0.29, 1.06), Vector2(0.29, 1.06), Vector2(0.35, 0.62), Vector2(0.44, 0.05), Vector2(0.46, -0.7)]
	var largo_v := [0.0]
	for k in range(1, 8):
		largo_v.append(largo_v[-1] + perfil[k - 1].distance_to(perfil[k]))
	var nv := 0
	for m in muros:
		var i0 := int(m[1] * n)
		var i1 := int(m[2] * n)
		for i in range(i0, i1 + 1):
			var d := der[posmod(i, n)]
			var base := punto(i, m[0] * Ajustes.DIST_MURO)
			var alto := 0.10 * sin(i * 1.7) * cos(i * 0.6) - 0.05
			for k in 8:
				var q: Vector2 = perfil[k]
				var bulto := 0.05 * sin(i * 2.3 + k * 1.9) if k > 0 and k < 7 else 0.0
				var x := q.x + signf(q.x) * bulto
				var y := q.y + (alto * q.y if q.y > 0.0 else 0.0)
				st.set_color(Color(clampf(q.y * 1.4, 0.0, 1.0), 0, 0))
				st.set_uv(Vector2(i * PASO, 3.9 - largo_v[k]))
				st.add_vertex(base + Vector3(d.x * x, y, d.y * x))
			if i > i0:
				for k in 7:
					var a := nv + k
					for idx in [a - 8, a - 7, a + 1, a - 8, a + 1, a]:
						st.add_index(idx)
			nv += 8
			if i < i1:
				var sig := punto(i + 1, m[0] * Ajustes.DIST_MURO)
				var f := azar.randf_range(0.0, 0.2)
				while f < 1.0:
					var p := base.lerp(sig, f) + Vector3(0, 1.10 + alto + azar.randf_range(-0.03, 0.05), 0)
					var e := azar.randf_range(0.48, 0.78)
					var giro := rumbo(i) + PI / 2.0 + azar.randf_range(-0.35, 0.35)
					var b := Basis(Vector3.UP, giro) * Basis(Vector3.RIGHT, azar.randf_range(-0.2, 0.2)) * Basis(Vector3.BACK, azar.randf_range(-0.22, 0.22))
					piedras[azar.randi_range(0, 3)].append(Transform3D(b.scaled_local(Vector3(e, e * azar.randf_range(0.7, 1.2), e)), p))
					f += e * azar.randf_range(0.50, 0.62)
	st.generate_normals()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/d_muro.gdshader")
	mat.set_shader_parameter("alb", Detalle.tex("muro_alb"))
	mat.set_shader_parameter("nrm", Detalle.tex("muro_nrm"))
	mat.set_shader_parameter("ruido", _tex_ruido)
	_pon(st.commit(), mat)
	for k in 4:
		var s: Array[Transform3D] = []
		s.assign(piedras[k])
		Detalle.repartir(self, Detalle.malla("piedra_%d" % k), null, s, 130.0, 0.0)

## Hierba densa en los márgenes, solo decorativa.
func _hierba_detalle() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 77
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 3:
		var g := PI * k / 3.0 + 0.2
		var d := Vector3(cos(g), 0, sin(g)) * 0.55
		var v := [[-d, 0.0, 1.0], [d, 1.0, 1.0], [d + Vector3(0, 1.0, 0), 1.0, 0.0], [-d + Vector3(0, 1.0, 0), 0.0, 0.0]]
		for q in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3(0, 1, 0))
			st.set_uv(Vector2(v[q][1], v[q][2]))
			var a: float = 1.0 - v[q][2]
			st.set_color(Color(0.50 + 0.5 * a, 0.50 + 0.5 * a, 0.50 + 0.5 * a, a))
			st.add_vertex(v[q][0])
	var malla := st.commit()
	malla.surface_set_material(0, Detalle.hoja("hierba", tinte_hierba, 0.16 if ventoso else 0.05))
	var s: Array[Transform3D] = []
	for i in n_hierba:
		var k := azar.randi_range(0, n - 1)
		var lado := 1.0 if azar.randf() < 0.5 else -1.0
		var l := lado * (6.3 + 15.0 * pow(azar.randf(), 1.35))
		if absf(absf(l) - Ajustes.DIST_MURO) < 0.55 and hay_muro(k, int(lado)):
			continue
		var p := punto(k, l)
		if _ruido.get_noise_2d(p.x * 9.0, p.z * 9.0) < -0.34 or p.y < 2.6 or not _vale(p.x, p.z):
			continue
		var e := azar.randf_range(0.35, 0.80) * (0.75 if absf(l) < 7.2 else 1.0)
		s.append(Transform3D(Basis(Vector3.UP, azar.randf() * TAU).scaled(Vector3(e * 1.25, e, e * 1.25)), p - Vector3(0, 0.06, 0)))
	Detalle.repartir(self, malla, null, s, 85.0, 0.0, false)
	# Matorral y arbustos lejanos, fuera del alcance del coche
	var q: Array[Transform3D] = []
	for i in 2600:
		var x := azar.randf_range(-330, 330)
		var z := azar.randf_range(-275, 275)
		var y := altura(x, z)
		if _lat_en(x, z) < 23.0 or y < 3.0 or _ruido.get_noise_2d(x * 2.5, z * 2.5) < -0.05 or not _vale(x, z):
			continue
		var e := azar.randf_range(0.7, 2.3)
		q.append(Transform3D(Basis(Vector3.UP, azar.randf() * TAU).scaled(Vector3(e, e * azar.randf_range(0.7, 1.0), e)), Vector3(x, y - 0.1, z)))
	Detalle.repartir(self, Detalle.malla("mata"), Detalle.malla("mata_lejos"), q, 50.0, 420.0, false)

func _muros() -> void:
	if Detalle.activo:
		_muros_detalle()
		return
	var v := PackedVector3Array()
	var no := PackedVector3Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	# Perfil: base ancha y coronación estrecha
	var perfil := [Vector2(-0.42, -0.6), Vector2(-0.3, 1.12), Vector2(0.3, 1.12), Vector2(0.42, -0.6)]
	for m in muros:
		var i0 := int(m[1] * n)
		var i1 := int(m[2] * n)
		for i in range(i0, i1 + 1):
			var base := punto(i, m[0] * Ajustes.DIST_MURO)
			var d := der[posmod(i, n)]
			var alto := 0.12 * sin(i * 1.7) * cos(i * 0.6)
			for k in 3:
				var nor2 := [Vector2(-1, 0.1), Vector2(0, 1), Vector2(1, 0.1)][k] as Vector2
				for e in 2:
					var q := perfil[k + e] as Vector2
					v.append(base + Vector3(d.x * q.x, q.y + (alto if q.y > 0 else 0.0), d.y * q.x))
					no.append(Vector3(d.x * nor2.x, nor2.y, d.y * nor2.x).normalized())
					uv.append(Vector2(i * PASO, k * 1.7 + e * (0.6 if k == 1 else 1.7)))
			if i > i0:
				var c := v.size() - 12
				for k in 3:
					var a := c + k * 2
					ix.append_array([a, a + 1, a + 7, a, a + 7, a + 6])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = no
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = ix
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var r := FastNoiseLite.new()
	r.noise_type = FastNoiseLite.TYPE_CELLULAR
	r.frequency = 0.035
	r.fractal_type = FastNoiseLite.FRACTAL_NONE
	r.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	var im := r.get_seamless_image(256, 256)
	im.generate_mipmaps()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/muro.gdshader")
	mat.set_shader_parameter("piedra", ImageTexture.create_from_image(im))
	mat.set_shader_parameter("ruido", _tex_ruido)
	_pon(am, mat)

func _repartir(malla: Mesh, sitios: Array[Transform3D], sombra := true, alcance := 0.0) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = malla
	mm.instance_count = sitios.size()
	for i in sitios.size():
		mm.set_instance_transform(i, sitios[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	if not sombra:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if alcance > 0.0:
		mi.visibility_range_end = alcance
	add_child(mi)

func _lat_en(x: float, z: float) -> float:
	var i := clampi(roundi((x + TAM.x * 0.5) / CELDA), 0, NX - 1)
	var j := clampi(roundi((z + TAM.y * 0.5) / CELDA), 0, NZ - 1)
	return absf(lat[j * NX + i])

func _sitio(minimo: float, maximo: float, e0: float, e1: float, hundir: float) -> Transform3D:
	for intento in 60:
		var x := _rng.randf_range(-320, 320)
		var z := _rng.randf_range(-265, 265)
		var l := _lat_en(x, z)
		var y := altura(x, z)
		if l >= minimo and l <= maximo and y > 3.2 and _vale(x, z):
			var e := _rng.randf_range(e0, e1)
			var b := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(e, e * _rng.randf_range(0.88, 1.15), e))
			return Transform3D(b, Vector3(x, y - hundir * e, z))
	return Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.001), Vector3(0, -50, 0))

func _decorado() -> void:
	var mat: Material = Detalle.pieza(_tex_ruido) if Detalle.activo else ConstructorMalla.material(0.95)
	# Pinos
	for tipo in 2:
		var b := ConstructorMalla.new()
		var tronco := Color("6d5442")
		b.tubo(Vector3(0, -0.5, 0), Vector3(0.25, 3.0, 0.1), 0.24, 0.17, tronco)
		b.tubo(Vector3(0.25, 3.0, 0.1), Vector3(0.05, 5.2, 0.0), 0.17, 0.08, tronco)
		var verde := Color("4d6a2f") if tipo == 0 else Color("5b7534")
		b.bola(Vector3(0.1, 5.3, 0), Vector3(2.5, 1.3, 2.3), verde, 11 + tipo)
		b.bola(Vector3(-1.1, 4.4, 0.6), Vector3(1.4, 0.8, 1.3), verde.darkened(0.08), 21 + tipo, 0.18, 4, 6)
		b.bola(Vector3(1.3, 4.6, -0.5), Vector3(1.3, 0.8, 1.4), verde, 31 + tipo, 0.18, 4, 6)
		var s: Array[Transform3D] = []
		for i in 95:
			s.append(_sitio(13.0, 45.0, 0.85, 1.5, 0.0))
		if Detalle.activo:
			var nom: String = ["pino_a", "pino_b"][tipo]
			Detalle.repartir(self, Detalle.malla(nom), Detalle.malla(nom + "_lejos"), s, 95.0, 700.0)
		else:
			_repartir(b.malla(mat), s)
		for q in s:
			if _lat_en(q.origin.x, q.origin.z) < 24.0:
				choques.append(Vector3(q.origin.x, q.origin.z, 0.45))
	# Acebuches inclinados por la tramontana
	var ac := ConstructorMalla.new()
	ac.tubo(Vector3(0, -0.4, 0), Vector3(0.5, 1.3, 0), 0.2, 0.12, Color("7b6b58"))
	ac.bola(Vector3(0.9, 1.9, 0), Vector3(1.6, 0.8, 1.1), Color("76854f"), 5)
	var sa: Array[Transform3D] = []
	for i in 110:
		var t := _sitio(12.5, 45.0, 0.8, 1.4, 0.0)
		t.basis = Basis(Vector3.UP, _rng.randf_range(-0.3, 0.3)).scaled(Vector3.ONE * _rng.randf_range(0.8, 1.4))
		sa.append(t)
		if _lat_en(t.origin.x, t.origin.z) < 24.0:
			choques.append(Vector3(t.origin.x, t.origin.z, 0.4))
	if Detalle.activo:
		Detalle.repartir(self, Detalle.malla("acebuche"), Detalle.malla("acebuche_lejos"), sa, 80.0, 600.0)
	else:
		_repartir(ac.malla(mat), sa)
	# Matorral, hierba y piedras
	var ma := ConstructorMalla.new()
	ma.bola(Vector3(0, 0.3, 0), Vector3(0.9, 0.6, 0.8), Color("5f7038"), 9, 0.25, 4, 6)
	var sm: Array[Transform3D] = []
	for i in 420:
		sm.append(_sitio(10.8, 45.0, 0.6, 1.5, 0.1))
	if Detalle.activo:
		Detalle.repartir(self, Detalle.malla("mata"), Detalle.malla("mata_lejos"), sm, 55.0, 350.0)
	else:
		_repartir(ma.malla(mat), sm)
	var hi := ConstructorMalla.new()
	for i in 6:
		var g := TAU * i / 6.0
		var d := Vector3(cos(g), 0, sin(g))
		hi.tubo(d * 0.08, d * 0.3 + Vector3(0, 0.5 + 0.12 * (i % 3), 0), 0.05, 0.005, Color("a89a52") if i % 2 else Color("8b8c45"), 3)
	var sh: Array[Transform3D] = []
	for i in 1100:
		var k := _rng.randi_range(0, n - 1)
		var l := _rng.randf_range(6.6, 15.0) * (1.0 if _rng.randf() < 0.5 else -1.0)
		var e := _rng.randf_range(0.7, 1.5)
		sh.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * e), punto(k, l) - Vector3(0, 0.05, 0)))
	if Detalle.activo:
		_hierba_detalle()
	else:
		_repartir(hi.malla(mat), sh, false)
	var ro := ConstructorMalla.new()
	ro.bola(Vector3(0, 0.15, 0), Vector3(0.7, 0.5, 0.6), Color("a39883"), 4, 0.28, 4, 6)
	var sr: Array[Transform3D] = []
	for i in 240:
		sr.append(_sitio(11.0, 45.0, 0.4, 1.8, 0.1))
	if Detalle.activo:
		Detalle.repartir(self, Detalle.malla("piedra_1"), null, sr, 220.0, 0.0)
	else:
		_repartir(ro.malla(mat), sr)
	# Vacas frisonas
	var va := ConstructorMalla.new()
	var bl := Color("f0ece2")
	var ne := Color("26221f")
	va.caja(Vector3(0, 1.05, 0), Vector3(0.62, 0.7, 1.6), bl)
	va.caja(Vector3(0.02, 1.2, 0.35), Vector3(0.66, 0.44, 0.5), ne)
	va.caja(Vector3(-0.02, 1.12, -0.45), Vector3(0.67, 0.5, 0.36), ne)
	va.caja(Vector3(0, 1.42, -1.05), Vector3(0.32, 0.36, 0.6), ne)
	va.caja(Vector3(0, 1.34, -1.36), Vector3(0.24, 0.22, 0.1), Color("d9a79a"))
	for x in [-0.22, 0.22]:
		for z in [-0.62, 0.62]:
			va.tubo(Vector3(x, -0.1, z), Vector3(x, 0.8, z), 0.08, 0.1, bl, 5)
	var sv: Array[Transform3D] = []
	for i in 26:
		sv.append(_sitio(17.0, 36.0, 0.95, 1.1, 0.0))
	if Detalle.activo:
		for k in 2:
			var nom: String = ["vaca_a", "vaca_b"][k]
			var parte: Array[Transform3D] = []
			for i in range(k, sv.size(), 2):
				parte.append(sv[i])
			Detalle.repartir(self, Detalle.decorado(nom), Detalle.decorado(nom + "_lejos"), parte, 70.0, 420.0)
	else:
		_repartir(va.malla(mat), sv)
	_casas(mat)

func _casas(mat: Material) -> void:
	var b := ConstructorMalla.new()
	var cal := Color("f4f0e6")
	var teja := Color("b5603a")
	b.caja(Vector3(0, 2.6, 0), Vector3(13, 6.2, 8), cal)
	b.caja(Vector3(9, 1.6, 0.8), Vector3(6, 4.2, 6), cal)
	for q in [[Vector3(0, 5.7, 0), 13.6, 4.4, 2.0], [Vector3(9, 3.7, 0.8), 6.4, 3.4, 1.4]]:
		var o: Vector3 = q[0]
		var w: float = q[1] * 0.5
		var pr: float = q[2]
		b.loft([[o + Vector3(-w, 0, -pr), o + Vector3(w, 0, -pr), o + Vector3(w, 0.15, -pr), o + Vector3(-w, 0.15, -pr)], [o + Vector3(-w, 0, 0), o + Vector3(w, 0, 0), o + Vector3(w, q[3], 0), o + Vector3(-w, q[3], 0)], [o + Vector3(-w, 0, pr), o + Vector3(w, 0, pr), o + Vector3(w, 0.15, pr), o + Vector3(-w, 0.15, pr)]], teja)
	for lado in [-1.0, 1.0]:
		for x in [-4.4, 0.0, 4.4]:
			b.caja(Vector3(x, 4.1, lado * 4.0), Vector3(1.0, 1.4, 0.12), Color("2f6b4f"))
			if x != 0.0:
				b.caja(Vector3(x, 1.4, lado * 4.0), Vector3(1.0, 1.4, 0.12), Color("2f6b4f"))
		b.caja(Vector3(0, 0.9, lado * 4.0), Vector3(1.5, 2.6, 0.12), Color("5a3f2b"))
	var casa: Mesh = Detalle.decorado("casa") if Detalle.activo else b.malla(mat)
	for d in [[Vector2(-18, 205), 0.1], [Vector2(120, 100), 2.8], [Vector2(-60, -80), 1.2], [Vector2(120, -105), 0.4]]:
		var mi := _pon(casa, null)
		mi.material_override = null
		mi.position = Vector3(d[0].x, altura(d[0].x, d[0].y) + 0.1, d[0].y)
		mi.rotation.y = d[1]
	# Talayot
	var t := ConstructorMalla.new()
	for k in 5:
		var r := 6.4 - k * 0.55
		t.tubo(Vector3(0, k * 1.2 - 0.6, 0), Vector3(0, k * 1.2 + 0.62, 0), r, r - 0.35, Color("a99d86").darkened(0.06 * (k % 2)), 13)
	var tl := _pon(Detalle.decorado("talayot") if Detalle.activo else t.malla(mat), null)
	tl.material_override = null
	tl.position = Vector3(-170, altura(-170, -10), -10)

func _elementos_pista() -> void:
	var mat: Material = Detalle.pieza(_tex_ruido, "tierra_alb", 0.6, 0.35) if Detalle.activo else ConstructorMalla.material(0.85)
	var paja := ConstructorMalla.new()
	paja.tubo(Vector3(-0.6, 0.62, 0), Vector3(0.6, 0.62, 0), 0.68, 0.68, Color("d9b252"), 12)
	paja.tubo(Vector3(-0.62, 0.62, 0), Vector3(0.62, 0.62, 0), 0.45, 0.45, Color("c19a3f"), 10)
	var roca := ConstructorMalla.new()
	roca.bola(Vector3(0, 0.35, 0), Vector3(1.0, 0.8, 0.9), Color("b3a78f"), 14, 0.2, 5, 7)
	var m_paja: Mesh = Detalle.decorado("bala") if Detalle.activo else paja.malla(mat)
	var m_roca: Mesh = Detalle.malla("piedra_2") if Detalle.activo else roca.malla(mat)
	for o in obstaculos:
		var i := int(o[0] * n)
		var mi := MeshInstance3D.new()
		mi.mesh = m_paja if o[2] else m_roca
		mi.position = punto(i, o[1])
		mi.rotation.y = rumbo(i)
		if Detalle.activo and not o[2]:
			mi.scale = Vector3(1.75, 2.6, 2.2)
			mi.position.y += 0.3
		add_child(mi)
		choques.append(Vector3(mi.position.x, mi.position.z, 0.75 if o[2] else 0.95))
	for q in aros:
		_aro_turbo(int(q[0] * n), q[1])
	# Banderas de los puntos de control
	for k in range(1, Ajustes.CONTROLES_POR_VUELTA):
		var i := int(float(k) / Ajustes.CONTROLES_POR_VUELTA * n)
		if Detalle.activo:
			for l in [-1.0, 1.0]:
				var v := _pon(Detalle.decorado("bandera"), null)
				v.material_override = null
				v.position = punto(i, l * 7.4)
				v.rotation.y = rumbo(i) + (0.0 if l > 0.0 else PI)
			continue
		var ba := ConstructorMalla.new()
		for l in [-1.0, 1.0]:
			ba.tubo(Vector3(l * 7.2, -0.3, 0), Vector3(l * 7.2, 4.4, 0), 0.07, 0.05, Color("eeeae0"))
			ba.loft([ConstructorMalla.sec(-0.02, 2.2, 4.3, 0.5, 0.32, l * 7.75), ConstructorMalla.sec(0.02, 2.2, 4.3, 0.5, 0.32, l * 7.75)], Color("ff7a1a"))
		var mi := _pon(ba.malla(mat), null)
		mi.material_override = null
		mi.position = punto(i, 0)
		mi.rotation.y = rumbo(i)
	_salida(mat)
	_paneles(mat)
	if Detalle.activo:
		_barreras()

## Aro de turbo: se atraviesa. El violeta no se usa en nada más del circuito.
func _aro_turbo(i: int, l: float) -> void:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var claro := Color("f6e6ff")
	var aro := Node3D.new()
	aro.position = punto(i, l)
	aro.rotation.y = rumbo(i)
	add_child(aro)
	var b := ConstructorMalla.new()
	var centro := Vector3(0, 2.0, 0)
	for k in 28:
		var g0 := TAU * k / 28.0
		var g1 := TAU * (k + 1.06) / 28.0
		var p0 := Vector3(cos(g0), sin(g0), 0)
		var p1 := Vector3(cos(g1), sin(g1), 0)
		b.tubo(centro + p0 * 2.25, centro + p1 * 2.25, 0.17, 0.17, VIOLETA, 6)
		b.tubo(centro + p0 * 2.02, centro + p1 * 2.02, 0.05, 0.05, claro, 4)
	# Flechas en el suelo que llevan hasta el aro
	var inversa := aro.transform.affine_inverse()
	for k in 4:
		for lado in [-1.0, 1.0]:
			var esq := []
			for q in [Vector2(0, 0), Vector2(1.5, 1.1), Vector2(1.5, 2.0), Vector2(0, 0.9)]:
				var w: Vector3 = aro.transform * Vector3(q.x * lado, 0, q.y + 1.2 + k * 2.4)
				w.y = altura(w.x, w.z) + 0.07
				esq.append(inversa * w)
			var debajo := (esq[0] + esq[2]) * 0.5 - Vector3(0, 5, 0) as Vector3
			var col := VIOLETA.lerp(claro, 0.15)
			b.tri(esq[0], esq[1], esq[2], col, debajo)
			b.tri(esq[0], esq[2], esq[3], col, debajo)
	var mi := MeshInstance3D.new()
	mi.mesh = b.malla(mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	aro.add_child(mi)
	# Rayo giratorio en el centro
	var r := ConstructorMalla.new()
	var z := 0.13
	for pieza in [[Vector2(-0.05, 1.0), Vector2(0.45, 1.0), Vector2(0.2, 0.0), Vector2(-0.45, -0.12)], [Vector2(-0.2, 0.12), Vector2(0.5, 0.2), Vector2(-0.3, -1.05), Vector2(-0.12, -0.12)]]:
		var s0 := []
		var s1 := []
		for q in pieza:
			s0.append(Vector3(q.x, q.y, -z))
			s1.append(Vector3(q.x, q.y, z))
		r.loft([s0, s1], Color("fff2a8"))
	var rayo := MeshInstance3D.new()
	rayo.name = "Rayo"
	rayo.mesh = r.malla(mat)
	rayo.position = centro
	rayo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	aro.add_child(rayo)
	var t := Label3D.new()
	t.text = "TURBO"
	t.font = preload("res://fuentes/barlow-condensed-latin-700-italic.woff2")
	t.font_size = 160
	t.pixel_size = 0.0085
	t.outline_size = 36
	t.outline_modulate = VIOLETA.darkened(0.55)
	t.shaded = false
	t.position = Vector3(0, 5.1, 0)
	aro.add_child(t)
	bidones.append(aro)

## Barreras de acebuche al final de algunos tramos de pared
func _barreras() -> void:
	for q in barreras:
		var i := int(q[0] * n) + 1
		var b := _pon(Detalle.decorado("barrera"), null)
		b.material_override = null
		b.position = punto(i, q[1] * Ajustes.DIST_MURO)
		b.rotation.y = rumbo(i) + PI * 0.5
		for d: float in [-1.8, -0.9, 0.0, 0.9, 1.8]:
			var c := b.position + b.basis.x * d
			choques.append(Vector3(c.x, c.z, 0.3))

func _salida(mat: Material) -> void:
	var a := ConstructorMalla.new()
	var graf := Color("24292d")
	for l in [-1.0, 1.0]:
		a.caja(Vector3(l * 7.6, 2.6, 0), Vector3(0.7, 6.0, 0.7), graf)
		a.caja(Vector3(l * 7.6, 1.2, 0), Vector3(0.74, 0.5, 0.74), Color("ff7a1a"))
	a.caja(Vector3(0, 6.1, 0), Vector3(16.2, 1.7, 0.6), Color("0d5f8a"))
	a.caja(Vector3(0, 5.18, 0), Vector3(16.2, 0.16, 0.66), Color("ff7a1a"))
	for i in 12:
		for j in 2:
			a.caja(Vector3(-5.5 + i, 0.03, -0.5 + j), Vector3(1, 0.06, 1), Color("f3efe6") if (i + j) % 2 else graf)
	var mi := _pon(Detalle.decorado("arco") if Detalle.activo else a.malla(mat), null)
	if Detalle.activo:
		var li := _pon(Detalle.decorado("linea"), null)
		li.material_override = null
		li.position = punto(0, 0)
		li.rotation.y = rumbo(0)
	mi.material_override = null
	mi.position = punto(0, 0)
	mi.rotation.y = rumbo(0)
	for g in [0.0, PI]:
		var t := Label3D.new()
		t.text = "ISLAND RACE"
		t.font = preload("res://fuentes/barlow-condensed-latin-700-italic.woff2")
		t.font_size = 220
		t.outline_size = 0
		t.pixel_size = 0.0062
		t.shaded = false
		t.position = Vector3(0, 6.12, 0.32 if g == 0.0 else -0.32)
		t.rotation.y = g
		mi.add_child(t)

## Flechas en el exterior de las curvas cerradas.
func _paneles(mat: Material) -> void:
	var ultimo := -100
	for i in n:
		if absf(curva[i]) > 0.022 and i - ultimo > 7:
			ultimo = i
			var lado := -signf(curva[i])   # exterior de la curva
			var sentido := signf(curva[i])
			var p := ConstructorMalla.new()
			p.tubo(Vector3(0, -0.4, 0.05), Vector3(0, 1.3, 0.05), 0.06, 0.06, Color("6d5442"))
			p.caja(Vector3(0, 1.45, 0), Vector3(1.7, 0.95, 0.08), Color("ff7a1a"))
			for y in [-1.0, 1.0]:
				p.caja(Vector3(sentido * 0.06, 1.45 + y * 0.15, 0.05), Vector3(0.62, 0.16, 0.05), Color("fff6e6"), Basis(Vector3.BACK, -sentido * y * 0.75))
			var mi := _pon(Detalle.decorado("panel_d" if sentido > 0.0 else "panel_i") if Detalle.activo else p.malla(mat), null)
			mi.material_override = null
			mi.position = punto(i, lado * 7.9)
			mi.rotation.y = rumbo(i - 5)

# --- Piezas que comparten varios circuitos ---------------------------------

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
