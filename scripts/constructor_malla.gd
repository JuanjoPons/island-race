class_name ConstructorMalla
## Construye mallas de caras planas con color por vértice. Sustituible por modelos de Blender.

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()

func tri(a: Vector3, b: Vector3, d: Vector3, col: Color, centro: Vector3) -> void:
	var nor := (d - a).cross(b - a)
	if nor.length_squared() < 1e-12:
		return
	nor = nor.normalized()
	if nor.dot((a + b + d) / 3.0 - centro) < 0.0:
		var x := b
		b = d
		d = x
		nor = -nor
	v.append_array([a, b, d])
	n.append_array([nor, nor, nor])
	c.append_array([col, col, col])

## Une secciones con el mismo número de puntos y tapa los extremos.
func loft(secs: Array, col: Color) -> void:
	var centro := Vector3.ZERO
	var k := 0
	for s in secs:
		for p in s:
			centro += p
			k += 1
	centro /= k
	for i in secs.size() - 1:
		var a: Array = secs[i]
		var b: Array = secs[i + 1]
		var m := a.size()
		for j in m:
			var j2 := (j + 1) % m
			tri(a[j], a[j2], b[j2], col, centro)
			tri(a[j], b[j2], b[j], col, centro)
	for s in [secs[0], secs[-1]]:
		for j in range(1, s.size() - 1):
			tri(s[0], s[j], s[j + 1], col, centro)

## Sección rectangular en z, con el semiancho inferior y superior.
static func sec(z: float, y0: float, y1: float, w0: float, w1: float, x := 0.0) -> Array:
	return [Vector3(x - w0, y0, z), Vector3(x + w0, y0, z), Vector3(x + w1, y1, z), Vector3(x - w1, y1, z)]

func caja(pos: Vector3, tam: Vector3, col: Color, giro := Basis.IDENTITY) -> void:
	var h := tam * 0.5
	var secs := []
	for z in [-h.z, h.z]:
		var s := []
		for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			s.append(pos + giro * Vector3(q.x * h.x, q.y * h.y, z))
		secs.append(s)
	loft(secs, col)

func tubo(a: Vector3, b: Vector3, r0: float, r1: float, col: Color, lados := 6) -> void:
	var eje := (b - a).normalized()
	var u := eje.cross(Vector3.UP if absf(eje.y) < 0.9 else Vector3.RIGHT).normalized()
	var w := eje.cross(u)
	var sa := []
	var sb := []
	for i in lados:
		var g := TAU * i / lados
		var d := u * cos(g) + w * sin(g)
		sa.append(a + d * r0)
		sb.append(b + d * r1)
	loft([sa, sb], col)

## Volumen irregular: copas, arbustos y rocas.
func bola(pos: Vector3, radio: Vector3, col: Color, semilla: int, irregular := 0.18, anillos := 5, lados := 7) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla
	var secs := []
	for i in range(1, anillos):
		var fi := PI * i / anillos
		var s := []
		for j in lados:
			var th := TAU * (j + 0.5 * (i % 2)) / lados
			var r := 1.0 + rng.randf_range(-irregular, irregular)
			s.append(pos + Vector3(sin(fi) * cos(th), cos(fi), sin(fi) * sin(th)) * radio * r)
		secs.append(s)
	var arriba := pos + Vector3(0, radio.y, 0)
	var abajo := pos - Vector3(0, radio.y, 0)
	for i in secs.size() - 1:
		for j in lados:
			var j2 := (j + 1) % lados
			var tono := col.lightened(0.10 * (1.0 - float(i) / anillos)) if i < 2 else col.darkened(0.10)
			tri(secs[i][j], secs[i][j2], secs[i + 1][j2], tono, pos)
			tri(secs[i][j], secs[i + 1][j2], secs[i + 1][j], tono, pos)
	for j in lados:
		var j2 := (j + 1) % lados
		tri(arriba, secs[0][j], secs[0][j2], col.lightened(0.14), pos)
		tri(abajo, secs[-1][j], secs[-1][j2], col.darkened(0.2), pos)

func malla(mat: Material) -> ArrayMesh:
	var m := ArrayMesh.new()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.surface_set_material(0, mat)
	return m

static func material(rugosidad := 0.9, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = rugosidad
	m.metallic = metal
	return m
