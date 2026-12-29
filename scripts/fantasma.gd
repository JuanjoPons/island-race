class_name Fantasma
extends Node3D
## Graba y reproduce carreras. Un fantasma es un diccionario guardado en un archivo.

const HZ := 10.0
var datos := {}
var _modelo: ModeloVehiculo
var _aspecto := ""
var _mat := ShaderMaterial.new()
var _ruta := 0.0

func _ready() -> void:
	_mat.shader = preload("res://shaders/fantasma.gdshader")
	visible = false

## Pone en pista una carrera grabada, con su vehículo y su piloto.
func cargar(d: Dictionary) -> void:
	datos = d
	visible = false
	if d.is_empty():
		return
	var v: String = d.get("vehiculo", "buggy")
	var a := Avatar.actual(d.get("avatar", "nora"))
	if _aspecto == v + a:
		return
	_aspecto = v + a
	if _modelo:
		_modelo.queue_free()
	_modelo = ModeloVehiculo.new(v, a, _mat)
	_modelo.chasis.position.y = _modelo.radio
	for r in _modelo.ruedas:
		r.position.y = _modelo.radio
	add_child(_modelo)

static func nuevo(alias: String, vehiculo: String, avatar: String) -> Dictionary:
	return {"circuito": Ajustes.circuito, "alias": alias, "vehiculo": vehiculo, "avatar": avatar, "tiempo": 0.0, "parciales": PackedFloat32Array(), "marcas": PackedFloat32Array()}

## El buggy en Es Pla conserva el nombre de archivo de la primera versión del juego.
static func ruta(alias: String, vehiculo := "buggy") -> String:
	var pista := "" if Ajustes.circuito == "es_pla_1" else "|" + Ajustes.circuito
	return "user://marcas/" + (alias.to_lower() + ("" if vehiculo == "buggy" else "|" + vehiculo) + pista).sha256_text().left(16) + ".fantasma"

static func guardar(d: Dictionary, donde: String) -> void:
	DirAccess.make_dir_recursive_absolute(donde.get_base_dir())
	var f := FileAccess.open(donde, FileAccess.WRITE)
	if f:
		f.store_var(d)

static func leer(donde: String) -> Dictionary:
	if not FileAccess.file_exists(donde):
		return {}
	var d = FileAccess.open(donde, FileAccess.READ).get_var()
	if d is Dictionary and d.get("circuito", "") == Ajustes.circuito:
		return d
	return {}

static func anotar(d: Dictionary, v: Node3D) -> void:
	d.marcas.append_array([v.position.x, v.position.y, v.position.z, v.rotation.x, v.rotation.y, v.rotation.z])

func mostrar(t: float) -> void:
	if datos.is_empty():
		visible = false
		return
	var m: PackedFloat32Array = datos.marcas
	var total := m.size() / 6
	var x := t * HZ
	var i := int(x)
	if i >= total - 1:
		visible = false
		return
	visible = true
	x -= i
	var a := i * 6
	var b := a + 6
	var antes := position
	position = Vector3(m[a], m[a + 1], m[a + 2]).lerp(Vector3(m[b], m[b + 1], m[b + 2]), x)
	rotation = Vector3(lerp_angle(m[a + 3], m[b + 3], x), lerp_angle(m[a + 4], m[b + 4], x), lerp_angle(m[a + 5], m[b + 5], x))
	_ruta += minf(antes.distance_to(position), 3.0) / _modelo.radio
	for r in _modelo.ruedas:
		r.get_child(0).rotation.x = -_ruta

# --- Formato compacto para enviarlo a la hoja ------------------------------

const _ESCALA := [50.0, 100.0, 50.0, 10000.0, 10000.0, 10000.0]

## Reduce la carrera a un texto corto: enteros de 16 bits, diferencias y compresión.
static func empaquetar(marcas: PackedFloat32Array) -> String:
	var b := PackedByteArray()
	b.resize(marcas.size() * 2)
	var antes := [0, 0, 0, 0, 0, 0]
	for i in marcas.size():
		var k := i % 6
		var x := marcas[i] if k < 3 else wrapf(marcas[i], -PI, PI)
		var q := clampi(roundi(x * _ESCALA[k]), -32768, 32767)
		b.encode_s16(i * 2, wrapi(q - antes[k], -32768, 32768))
		antes[k] = q
	return Marshalls.raw_to_base64(b.compress(FileAccess.COMPRESSION_DEFLATE))

static func desempaquetar(texto: String) -> PackedFloat32Array:
	var m := PackedFloat32Array()
	if texto == "":
		return m
	var b := Marshalls.base64_to_raw(texto).decompress_dynamic(200000, FileAccess.COMPRESSION_DEFLATE)
	if b.is_empty() or b.size() % 12 != 0:
		return m
	m.resize(b.size() / 2)
	var v := [0, 0, 0, 0, 0, 0]
	for i in m.size():
		var k := i % 6
		v[k] = wrapi(v[k] + b.decode_s16(i * 2), -32768, 32768)
		m[i] = v[k] / _ESCALA[k]
	return m
