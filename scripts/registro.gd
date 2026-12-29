class_name Registro
## Guarda en este ordenador las respuestas de cada alias. En la fase 4 se enviarán a la hoja del docente.

const RUTA := "user://respuestas.json"
var filas := []

func _init() -> void:
	if FileAccess.file_exists(RUTA):
		var d = JSON.parse_string(FileAccess.get_file_as_string(RUTA))
		if d is Array:
			filas = d

func anotar(alias: String, r: Dictionary, uso: String, acierto: bool, segundos: float) -> void:
	var veces := filas.filter(func(f): return f.alias == alias and f.id == r.id).size()
	filas.append({"alias": alias, "fecha": Time.get_datetime_string_from_system(), "id": r.id, "materia": r.materia, "area": r.area, "nivel": r.nivel,
		"tipo": r.tipo, "uso": uso, "pregunta": r.pregunta, "acierto": acierto, "segundos": snappedf(segundos, 0.1), "intento": veces + 1})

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
