class_name Contenido
## Lee la hoja de contenidos (.xlsx), comprueba cada fila y reparte los retos.

const ARCHIVO := "res://contenidos.xlsx"
const TIPOS := {"rapida": "rapida", "decision": "decision", "calculo": "calculo", "ordenar": "ordenar", "relacionar": "relacionar"}
const NIVELES := ["bronce", "plata", "oro"]
const MAX_RAPIDA := 90

var retos: Array[Dictionary] = []
var errores: Array[Dictionary] = []     # {fila, motivo}; el motivo es una clave de Textos
var _usados := {}
var _ultima_pos := -1

# --- Lectura del archivo ---------------------------------------------------

## Devuelve las filas de la hoja «Retos» (o de la primera) como listas de textos. Vacío si falla.
static func leer_xlsx(ruta: String) -> Array:
	var zip := ZIPReader.new()
	if zip.open(ruta) != OK:
		return []
	var archivos := zip.get_files()
	var hoja := ""
	var ids := {}
	var nombre_id := ""
	var primero := ""
	if "xl/workbook.xml" in archivos and "xl/_rels/workbook.xml.rels" in archivos:
		_recorrer(zip.read_file("xl/_rels/workbook.xml.rels"), func(p: XMLParser):
			if p.get_node_name() == "Relationship":
				ids[p.get_named_attribute_value_safe("Id")] = p.get_named_attribute_value_safe("Target"))
		var r := [ "", "" ]
		_recorrer(zip.read_file("xl/workbook.xml"), func(p: XMLParser):
			if p.get_node_name().get_slice(":", p.get_node_name().get_slice_count(":") - 1) == "sheet":
				var id := ""
				for i in p.get_attribute_count():
					if p.get_attribute_name(i).ends_with(":id"):
						id = p.get_attribute_value(i)
				if r[0] == "":
					r[0] = id
				if limpio(p.get_named_attribute_value_safe("name")) == "retos":
					r[1] = id)
		primero = r[0]
		nombre_id = r[1]
	var destino: String = ids.get(nombre_id if nombre_id != "" else primero, "worksheets/sheet1.xml")
	hoja = destino.trim_prefix("/") if destino.begins_with("/") else "xl/" + destino
	if not hoja in archivos:
		return []
	var comunes := PackedStringArray()
	if "xl/sharedStrings.xml" in archivos:
		comunes = _textos_comunes(zip.read_file("xl/sharedStrings.xml"))
	return _celdas(zip.read_file(hoja), comunes)

static func _recorrer(datos: PackedByteArray, f: Callable) -> void:
	var p := XMLParser.new()
	if p.open_buffer(datos) != OK:
		return
	while p.read() == OK:
		if p.get_node_type() == XMLParser.NODE_ELEMENT:
			f.call(p)

static func _corto(p: XMLParser) -> String:
	var s := p.get_node_name()
	return s.substr(s.rfind(":") + 1)

static func _textos_comunes(datos: PackedByteArray) -> PackedStringArray:
	var res := PackedStringArray()
	var p := XMLParser.new()
	p.open_buffer(datos)
	var en_t := false
	var fonetica := false
	var actual := ""
	while p.read() == OK:
		match p.get_node_type():
			XMLParser.NODE_ELEMENT:
				match _corto(p):
					"si":
						actual = ""
						if p.is_empty():
							res.append("")
					"rPh": fonetica = true
					"t": en_t = not p.is_empty()
			XMLParser.NODE_TEXT, XMLParser.NODE_CDATA:
				if en_t and not fonetica:
					actual += p.get_node_data()
			XMLParser.NODE_ELEMENT_END:
				match _corto(p):
					"t": en_t = false
					"rPh": fonetica = false
					"si": res.append(actual)
	return res

static func _celdas(datos: PackedByteArray, comunes: PackedStringArray) -> Array:
	var filas := []
	var p := XMLParser.new()
	p.open_buffer(datos)
	var col := 0
	var num := 0
	var tipo := ""
	var valor := ""
	var dentro := false
	var fila: Array = []
	while p.read() == OK:
		match p.get_node_type():
			XMLParser.NODE_ELEMENT:
				match _corto(p):
					"row":
						fila = []
						col = -1
						var r := p.get_named_attribute_value_safe("r")
						num = int(r) if r != "" else num + 1
					"c":
						var ref := p.get_named_attribute_value_safe("r")
						col = _columna(ref) if ref != "" else col + 1
						tipo = p.get_named_attribute_value_safe("t")
						valor = ""
					"v", "t": dentro = not p.is_empty()
			XMLParser.NODE_TEXT, XMLParser.NODE_CDATA:
				if dentro:
					valor += p.get_node_data()
			XMLParser.NODE_ELEMENT_END:
				match _corto(p):
					"v", "t": dentro = false
					"c":
						while fila.size() <= col and col < 60:
							fila.append("")
						if col < 60:
							if tipo == "s" and int(valor) < comunes.size():
								valor = comunes[int(valor)]
							fila[col] = valor.strip_edges()
					"row":
						if fila.any(func(x): return x != ""):
							filas.append({"num": num, "celdas": fila})
	return filas

static func _columna(ref: String) -> int:
	var n := 0
	for ch in ref:
		var k := ch.to_upper().unicode_at(0) - 64
		if k < 1 or k > 26:
			break
		n = n * 26 + k
	return n - 1

## Minúsculas, sin acentos ni espacios sobrantes: para comparar títulos y opciones.
static func limpio(s: String) -> String:
	s = s.strip_edges().to_lower()
	for par in [["á", "a"], ["à", "a"], ["é", "e"], ["è", "e"], ["í", "i"], ["ï", "i"], ["ó", "o"], ["ò", "o"], ["ú", "u"], ["ü", "u"]]:
		s = s.replace(par[0], par[1])
	return s

# --- Comprobación ----------------------------------------------------------

func cargar(ruta: String) -> bool:
	return usar(leer_xlsx(ruta))

func usar(filas: Array) -> bool:
	if filas.is_empty():
		return false
	var cab := {}
	for i in filas[0].celdas.size():
		cab[limpio(filas[0].celdas[i])] = i
	for c in ["materia", "tipo", "pregunta", "correcta"]:
		if not cab.has(c):
			return false
	retos.clear()
	errores.clear()
	for f in filas.slice(1):
		var v := func(c: String) -> String:
			var i: int = cab.get(c, -1)
			return f.celdas[i] if i >= 0 and i < f.celdas.size() else ""
		if v.call("pregunta") == "" and v.call("correcta") == "" and v.call("tipo") == "":
			continue
		if limpio(v.call("activa")) in ["no", "n", "0", "false"]:
			continue
		var r := {"id": "", "materia": v.call("materia"), "area": v.call("area"), "nivel": limpio(v.call("nivel")), "tipo": limpio(v.call("tipo")),
			"idioma": limpio(v.call("idioma")), "pregunta": v.call("pregunta"), "correcta": v.call("correcta"), "mal": [], "explicacion": v.call("explicacion")}
		for k in ["incorrecta 1", "incorrecta 2", "incorrecta 3"]:
			if v.call(k) != "":
				r.mal.append(v.call(k))
		var motivo := _revisar(r)
		if motivo != "":
			errores.append({"fila": f.num, "motivo": motivo})
			continue
		r.id = (r.materia + "|" + r.pregunta).md5_text().left(12)
		retos.append(r)
	return true

func _revisar(r: Dictionary) -> String:
	if r.materia == "": return "e_materia"
	if r.pregunta == "": return "e_pregunta"
	if r.correcta == "": return "e_correcta"
	if not TIPOS.has(r.tipo): return "e_tipo"
	if r.nivel == "": r.nivel = "bronce"
	if not r.nivel in NIVELES: return "e_nivel"
	if not r.idioma in ["", "es", "ca"]: return "e_idioma"
	match r.tipo:
		"rapida", "decision":
			if r.mal.is_empty(): return "e_incorrecta"
			if r.correcta in r.mal: return "e_repetida"
			if r.tipo == "rapida" and r.pregunta.length() > MAX_RAPIDA: return "e_larga"
		"calculo":
			var n = numero(r.correcta)
			if n == null: return "e_numero"
			r.valor = n
		"ordenar":
			r.pasos = _partes(r.correcta, ";")
			if r.pasos.size() < 3 or r.pasos.size() > 5: return "e_pasos"
		"relacionar":
			r.parejas = []
			var derechas := []
			for x in _partes(r.correcta, ";"):
				var q := _partes(x, "=")
				if q.size() != 2 or q[1] in derechas: return "e_parejas"
				derechas.append(q[1])
				r.parejas.append(q)
			if r.parejas.size() < 2 or r.parejas.size() > 4: return "e_parejas"
	return ""

static func _partes(s: String, sep: String) -> Array:
	return Array(s.split(sep)).map(func(x): return x.strip_edges()).filter(func(x): return x != "")

## Entiende 1200, 1.200, 1200,5 y 1.200,50 €. Devuelve null si no es un número.
static func numero(s: String) -> Variant:
	s = s.replace("€", "").replace("%", "").replace(" ", "").replace("\u00a0", "").replace("−", "-")
	if "," in s:
		s = s.replace(".", "").replace(",", ".")
	else:
		var miles := RegEx.create_from_string("^-?[1-9]\\d{0,2}(\\.\\d{3})+$")
		if miles.search(s):
			s = s.replace(".", "")
	return s.to_float() if s.is_valid_float() else null

# --- Reparto ---------------------------------------------------------------

func _del_idioma(r: Dictionary) -> bool:
	return r.idioma == "" or r.idioma == ["es", "ca"][Textos.idioma]

func materias() -> Array:
	var m := []
	for r in retos:
		if _del_idioma(r) and not r.materia in m:
			m.append(r.materia)
	return m

func empezar() -> void:
	_usados.clear()

## Elige un reto. Prefiere los que el jugador ha fallado y evita repetir en la misma carrera.
func sacar(materia: String, nivel: String, tipos: Array, fallados: Dictionary) -> Dictionary:
	var todos := retos.filter(func(r): return r.materia == materia and _del_idioma(r) and r.tipo in tipos)
	if todos.is_empty():
		return {}
	var tope := NIVELES.find(nivel)
	# Primero el nivel elegido y el anterior; si no quedan, cualquiera; si no, se repite
	var intentos := [
		todos.filter(func(r): return not _usados.has(r.id) and NIVELES.find(r.nivel) in [tope, maxi(tope - 1, 0)]),
		todos.filter(func(r): return not _usados.has(r.id)),
		todos]
	for lista in intentos:
		if lista.is_empty():
			continue
		var pend: Array = lista.filter(func(r): return fallados.has(r.id))
		var r: Dictionary = (pend if not pend.is_empty() and randf() < 0.6 else lista).pick_random()
		_usados[r.id] = true
		return r
	return {}

## Opciones mezcladas; la correcta nunca cae dos veces seguidas en el mismo sitio.
func opciones(r: Dictionary) -> Array:
	var mal: Array = r.mal.duplicate()
	mal.shuffle()
	var n := mal.size() + 1
	var sitios := range(n).filter(func(i): return i != _ultima_pos)
	_ultima_pos = sitios.pick_random()
	mal.insert(_ultima_pos, r.correcta)
	return mal
