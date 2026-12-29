class_name Enlace
extends Node
## Comunicación con la hoja de resultados del docente.
## La dirección está en conexion.txt; si el archivo está vacío, el juego funciona sin enviar nada.

## estado: enviado, pendiente o clase (el código no existe)
signal carrera_enviada(id: String, estado: String, puesto: int, de: int)

const ARCHIVO := "res://conexion.txt"
const COLA := "user://pendientes.json"
const MAX_COLA := 30

var url := ""
var url_fija = null                 # Con un texto, ignora conexion.txt (versión de muestra)
var _cola := []
var _enviando := false

func _ready() -> void:
	if FileAccess.file_exists(COLA):
		var d = JSON.parse_string(FileAccess.get_file_as_string(COLA))
		if d is Array:
			_cola = d
	if FileAccess.file_exists(ARCHIVO):
		usar(FileAccess.get_file_as_string(ARCHIVO))

## Se queda con la primera línea que parezca una dirección.
func usar(texto: String) -> void:
	if url_fija != null:
		return
	for l in texto.split("\n"):
		l = l.strip_edges()
		if l.begins_with("https://") or l.begins_with("http://localhost"):
			url = l
			_vaciar()
			return

func activo() -> bool:
	return url != ""

func enviar(carrera: Dictionary) -> void:
	_cola.append(carrera)
	if _cola.size() > MAX_COLA:
		_cola = _cola.slice(-MAX_COLA)
	_guardar()
	_vaciar()

func _guardar() -> void:
	var f := FileAccess.open(COLA, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_cola))

## Envía las carreras pendientes de una en una. Si falla, se reintenta con la siguiente carrera o al abrir el juego.
func _vaciar() -> void:
	if _enviando or _cola.is_empty() or url == "":
		return
	_enviando = true
	var c: Dictionary = _cola[0]
	_pedir(url, func(r: Dictionary):
		_enviando = false
		var fijo: bool = r.get("ok", false) or r.get("error", "") in ["clase", "datos"]
		if not fijo:
			for x in _cola:
				carrera_enviada.emit(x.id, "pendiente", 0, 0)
			return
		_cola.pop_front()
		_guardar()
		carrera_enviada.emit(c.id, "enviado" if r.get("ok", false) else "clase" if r.error == "clase" else "pendiente", int(r.get("puesto", 0)), int(r.get("de", 0)))
		_vaciar(), JSON.stringify(c))

func clasificacion(clase: String, vehiculo: String, nivel: String, fin: Callable) -> void:
	_pedir("%s?clase=%s&vehiculo=%s&nivel=%s&circuito=%s" % [url, clase.uri_encode(), vehiculo, nivel, Ajustes.CIRCUITO], fin)

## Descarga la carrera de un compañero y la entrega lista para correr contra ella.
func fantasma(clase: String, id: String, fin: Callable) -> void:
	_pedir("%s?clase=%s&fantasma=%s" % [url, clase.uri_encode(), id.uri_encode()], func(r: Dictionary):
		var marcas := Fantasma.desempaquetar(str(r.get("datos", "")))
		if not r.get("ok", false) or marcas.is_empty() or r.get("circuito", "") != Ajustes.CIRCUITO or not r.get("vehiculo", "") in ModeloVehiculo.IDS:
			fin.call({})
			return
		var p := PackedFloat32Array()
		for x in r.get("parciales", []):
			p.append(float(x) if x != null else 0.0)
		fin.call({"circuito": r.circuito, "alias": str(r.alias), "vehiculo": r.vehiculo, "avatar": str(r.get("avatar", "cavall")), "tiempo": float(r.tiempo), "parciales": p, "marcas": marcas}))

## Siempre llama a «fin», con {} si no hay respuesta.
func _pedir(destino: String, fin: Callable, cuerpo := "") -> void:
	if url == "":
		fin.call({})
		return
	var h := HTTPRequest.new()
	h.timeout = 30.0
	h.accept_gzip = false
	add_child(h)
	h.request_completed.connect(func(res: int, codigo: int, _c: PackedStringArray, datos: PackedByteArray):
		h.queue_free()
		var d = JSON.parse_string(datos.get_string_from_utf8()) if res == HTTPRequest.RESULT_SUCCESS and codigo == 200 else null
		fin.call(d if d is Dictionary else {}))
	# Como texto simple, para que el navegador no exija un permiso previo que Google no da
	var e := h.request(destino) if cuerpo == "" else h.request(destino, ["Content-Type: text/plain;charset=utf-8"], HTTPClient.METHOD_POST, cuerpo)
	if e != OK:
		h.queue_free()
		fin.call({})
