class_name Detalle
## Recursos y montaje de los gráficos detallados. No cambia el trazado, los choques ni la conducción.

const CELDA := 60.0
static var activo := false
static var _malla := {}
static var _mat := {}

static func tex(n: String) -> Texture2D:
	return load("res://detalle/" + n + ".png")

static func malla(n: String) -> Mesh:
	if _malla.is_empty():
		var e: Node = (load("res://detalle/paisaje.glb") as PackedScene).instantiate()
		for h in e.find_children("*", "MeshInstance3D", true, false):
			var m: Mesh = h.mesh
			for i in m.get_surface_count():
				m.surface_set_material(i, _de_paisaje(m.surface_get_material(i).resource_name))
			_malla[str(h.name)] = m
		e.free()
	return _malla[n]

static func _de_paisaje(n: String) -> Material:
	if _mat.has(n):
		return _mat[n]
	var m: Material
	if n.begins_with("hoja"):
		m = hoja("pino" if n == "hoja_pino" else "acebuche", Vector3(0.92, 1.0, 0.72) if n == "hoja_pino" else Vector3(0.95, 1.0, 0.85), 0.05)
	else:
		var s := StandardMaterial3D.new()
		s.albedo_texture = tex("piedras_alb")
		s.normal_enabled = true
		s.normal_texture = tex("piedras_nrm")
		s.roughness = 0.95
		if n == "corteza":
			s.albedo_color = Color(0.62, 0.50, 0.42)
			s.uv1_scale = Vector3(1, 0.7, 1)
		else:
			s.albedo_color = Color(1.35, 1.27, 1.10)
		m = s
	_mat[n] = m
	return m

static func hoja(t: String, tinte: Vector3, viento: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/d_hoja.gdshader")
	m.set_shader_parameter("alb", tex(t))
	m.set_shader_parameter("tinte", tinte)
	m.set_shader_parameter("viento", viento)
	return m

static func pieza(ruido: Texture2D, textura := "tierra_alb", escala := 0.5, mezcla := 0.45, rugoso := 0.85) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/d_pieza.gdshader")
	m.set_shader_parameter("alb", tex(textura))
	m.set_shader_parameter("ruido", ruido)
	m.set_shader_parameter("escala", escala)
	m.set_shader_parameter("mezcla", mezcla)
	m.set_shader_parameter("rugoso", rugoso)
	return m

## Reparte copias por celdas: lo que queda lejos usa una malla sencilla o no se dibuja.
static func repartir(padre: Node3D, cerca: Mesh, lejos: Mesh, sitios: Array[Transform3D], corte: float, fin: float, sombra := true) -> void:
	var celdas := {}
	for t in sitios:
		if t.origin.y < -20.0:
			continue
		var k := Vector2i(floori(t.origin.x / CELDA), floori(t.origin.z / CELDA))
		if not celdas.has(k):
			celdas[k] = []
		celdas[k].append(t)
	for k in celdas:
		var lista: Array = celdas[k]
		var centro := Vector3((k.x + 0.5) * CELDA, lista[0].origin.y, (k.y + 0.5) * CELDA)
		for nivel in 2:
			var m := cerca if nivel == 0 else lejos
			if m == null:
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = m
			mm.instance_count = lista.size()
			for i in lista.size():
				var t: Transform3D = lista[i]
				mm.set_instance_transform(i, Transform3D(t.basis, t.origin - centro))
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.position = centro
			if nivel == 0:
				mi.visibility_range_end = corte
			else:
				mi.visibility_range_begin = corte
				mi.visibility_range_end = fin
			if not sombra or nivel == 1:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			padre.add_child(mi)

# --- Vehículo --------------------------------------------------------------

const PIEZAS := {
	"pintura": [Color("5d7350"), 0.24, 0.15, 0.0, 0.62], "plastico": [Color("232527"), 0.62, 0.0, 0.0, 0.75], "metal": [Color("4b4e51"), 0.38, 0.75, 0.0, 0.6],
	"claro": [Color("c9ccce"), 0.22, 0.95, 0.0, 0.25], "goma": [Color("1e1e1f"), 0.9, 0.0, 0.0, 1.15], "luz": [Color("fff1d0"), 0.3, 0.0, 1.6, 0.1],
	"rojo": [Color("c81410"), 0.2, 0.0, 0.8, 0.3], "naranja": [Color("ee6a16"), 0.4, 0.0, 0.0, 0.5], "tela": [Color("33363a"), 0.95, 0.0, 0.0, 0.5],
	"blanco": [Color("ece9df"), 0.45, 0.0, 0.0, 0.45], "arena": [Color("b59b72"), 0.9, 0.0, 0.0, 0.5]}

const PINTURAS := {"4x4": Color("5d7350"), "buggy": Color("c42417"), "pickup": Color("e39a16")}

static func _de_coche(n: String, ao: String, ruido: Texture2D, tipo: String) -> Material:
	var k := n + ao
	if _mat.has(k):
		return _mat[k]
	var m: Material
	if n in ["cristal", "lente"]:
		var s := StandardMaterial3D.new()
		s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		s.albedo_color = Color(0.55, 0.62, 0.62, 0.16 if n == "cristal" else 0.22)
		s.roughness = 0.04
		s.metallic = 0.2
		s.metallic_specular = 0.9
		s.cull_mode = BaseMaterial3D.CULL_DISABLED
		m = s
	else:
		var d: Array = PIEZAS.get(n, PIEZAS.plastico)
		var s := ShaderMaterial.new()
		s.shader = load("res://shaders/d_coche.gdshader")
		s.set_shader_parameter("color", PINTURAS[tipo] if n == "pintura" else d[0])
		s.set_shader_parameter("rugoso", d[1])
		s.set_shader_parameter("metal", d[2])
		s.set_shader_parameter("emision", d[3])
		s.set_shader_parameter("polvo", d[4])
		s.set_shader_parameter("ao", tex(ao))
		s.set_shader_parameter("ruido", ruido)
		m = s
	_mat[k] = m
	return m

static var _ruido: Texture2D
static func ruido() -> Texture2D:
	if _ruido == null:
		var r := FastNoiseLite.new()
		r.seed = 3
		r.frequency = 0.02
		r.fractal_octaves = 4
		var im := r.get_seamless_image(256, 256)
		im.generate_mipmaps()
		_ruido = ImageTexture.create_from_image(im)
	return _ruido

static var _coches := {}
## Devuelve {"cuerpo": Mesh, "rueda": Mesh} del vehículo pedido, con sus materiales.
static func coche(tipo: String) -> Dictionary:
	if not _coches.has(tipo):
		var d := {}
		var e: Node = (load("res://detalle/%s.glb" % tipo) as PackedScene).instantiate()
		for h in e.find_children("*", "MeshInstance3D", true, false):
			var n := "rueda" if str(h.name).begins_with("rueda") else "cuerpo"
			var m: Mesh = h.mesh
			for i in m.get_surface_count():
				m.surface_set_material(i, _de_coche(m.surface_get_material(i).resource_name, "%s_%s_ao" % [n, tipo], ruido(), tipo))
			d[n] = m
		e.free()
		_coches[tipo] = d
	return _coches[tipo]

## Da a esa carrocería un color propio.
static func pintar(c: MeshInstance3D, tipo: String, color: Color) -> void:
	var serie: Material = _mat["pinturacuerpo_%s_ao" % tipo]
	for i in c.mesh.get_surface_count():
		if c.mesh.surface_get_material(i) == serie:
			var m: ShaderMaterial = serie.duplicate()
			m.set_shader_parameter("color", color)
			c.set_surface_override_material(i, m)

# --- Pilotos ---------------------------------------------------------------

static var _pilotos := {}
static func _de_piloto(id: String, n: String, previo: Material) -> Material:
	var k := "piloto_" + id + n
	if _mat.has(k):
		return _mat[k]
	var m := StandardMaterial3D.new()
	var foto := {"piel": "cara_color", "ojos": "ojo_color", "pelo": "pelo_color", "casco": "casco_color", "traje": "traje_color", "emblema": "emblema", "emblema2": "emblema2"}
	m.roughness = {"piel": 0.6, "ojos": 0.12, "pelo": 0.6, "casco": 0.28, "traje": 0.62, "protecciones": 0.56}.get(n, 0.45)
	if foto.has(n):
		m.albedo_texture = load("res://detalle/pilotos/%s_%s.png" % [id, foto[n]])
	elif n == "pestanas":
		m.albedo_texture = load("res://detalle/pilotos/pestanas.png")
	elif n in ["marca", "lente"]:
		m = previo.duplicate()
	else:
		m.vertex_color_use_as_albedo = true
		m.albedo_color = Color(1.7, 1.7, 1.7) if n == "protecciones" else Color.WHITE
	if n in ["emblema", "emblema2", "pestanas"]:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.35
	if n in ["traje", "pelo"]:
		m.normal_enabled = true
		m.normal_texture = load("res://detalle/pilotos/pelo_normal.png" if n == "pelo" else "res://detalle/pilotos/%s_traje_normal.png" % id)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat[k] = m
	return m

## Copia del piloto, con esqueleto, animaciones y expresiones. Solo se carga el que hace falta.
static func piloto(id: String) -> Node3D:
	var primera := not _pilotos.has(id)
	if primera:
		_pilotos[id] = load("res://detalle/pilotos/%s.glb" % id)
	var e: Node3D = _pilotos[id].instantiate()
	if primera:
		for h in e.find_children("*", "MeshInstance3D", true, false):
			for i in h.mesh.get_surface_count():
				var previo: Material = h.mesh.surface_get_material(i)
				h.mesh.surface_set_material(i, _de_piloto(id, previo.resource_name, previo))
	return e

# --- Decorado: casas, vacas, talayot, arco, señales ------------------------

## material: [textura, escala, mezcla, rugosidad]
const DECORADO := {"cal": ["tierra_alb", 0.35, 0.10, 0.9], "mares": ["tierra_alb", 0.8, 0.35, 0.9], "teja": ["tierra_alb", 0.9, 0.35, 0.8], "verde": ["tierra_alb", 0.8, 0.10, 0.5],
	"madera": ["piedras_alb", 0.9, 0.55, 0.85], "acebuche": ["piedras_alb", 1.1, 0.6, 0.9], "piedra": ["piedras_alb", 0.45, 0.85, 0.95], "paja": ["hierbas_alb", 0.9, 0.65, 0.95],
	"vaca": ["tierra_alb", 1.2, 0.08, 0.8]}
static var _decorado := {}
static func decorado(n: String) -> Mesh:
	if _decorado.is_empty():
		var mats := {}
		var e: Node = (load("res://detalle/decorado.glb") as PackedScene).instantiate()
		for h in e.find_children("*", "MeshInstance3D", true, false):
			var m: Mesh = h.mesh
			for i in m.get_surface_count():
				var k: String = m.surface_get_material(i).resource_name
				if not mats.has(k):
					var d: Array = DECORADO.get(k, ["tierra_alb", 0.6, 0.06, 0.45])
					mats[k] = pieza(ruido(), d[0], d[1], d[2], d[3])
				m.surface_set_material(i, mats[k])
			_decorado[str(h.name)] = m
		e.free()
	return _decorado[n]
