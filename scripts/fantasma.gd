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
	var a: String = d.get("avatar", "cavall")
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
	return {"circuito": Ajustes.CIRCUITO, "alias": alias, "vehiculo": vehiculo, "avatar": avatar, "tiempo": 0.0, "parciales": PackedFloat32Array(), "marcas": PackedFloat32Array()}

## El buggy conserva el nombre de archivo de la primera versión del juego.
static func ruta(alias: String, vehiculo := "buggy") -> String:
	return "user://marcas/" + (alias.to_lower() + ("" if vehiculo == "buggy" else "|" + vehiculo)).sha256_text().left(16) + ".fantasma"

static func guardar(d: Dictionary, donde: String) -> void:
	DirAccess.make_dir_recursive_absolute(donde.get_base_dir())
	var f := FileAccess.open(donde, FileAccess.WRITE)
	if f:
		f.store_var(d)

static func leer(donde: String) -> Dictionary:
	if not FileAccess.file_exists(donde):
		return {}
	var d = FileAccess.open(donde, FileAccess.READ).get_var()
	if d is Dictionary and d.get("circuito", "") == Ajustes.CIRCUITO:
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
