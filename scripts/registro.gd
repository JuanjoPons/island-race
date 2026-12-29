class_name Registro
## Guarda en este ordenador las respuestas de cada alias. La carrera completa se envía con Enlace.

const RUTA := "user://respuestas.json"
var filas := []

func _init() -> void:
	if FileAccess.file_exists(RUTA):
		var d = JSON.parse_string(FileAccess.get_file_as_string(RUTA))
		if d is Array:
			filas = d

func anotar(alias: String, r: Dictionary, uso: String, acierto: bool, segundos: float) -> Dictionary:
	var veces := filas.filter(func(f): return f.alias == alias and f.id == r.id).size()
	var fila := {"alias": alias, "fecha": Time.get_datetime_string_from_system(), "id": r.id, "materia": r.materia, "area": r.area, "nivel": r.nivel,
		"tipo": r.tipo, "uso": uso, "pregunta": r.pregunta, "acierto": acierto, "segundos": snappedf(segundos, 0.1), "intento": veces + 1}
	filas.append(fila)
	return fila

func guardar() -> void:
	var f := FileAccess.open(RUTA, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(filas))

## Retos cuya última respuesta de este alias fue un fallo.
func fallados(alias: String) -> Dictionary:
	var d := {}
	for f in filas:
		if f.alias == alias:
			if f.acierto:
				d.erase(f.id)
			else:
				d[f.id] = true
	return d
