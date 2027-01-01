class_name Interfaz
extends CanvasLayer
## Menú, marcador de carrera, pausa y resultado.

signal correr
signal reanudar
signal repetir
signal ir_al_menu
signal opciones
signal aspecto
signal pulsado
signal cambiar_sonido
signal cambiar_graficos
signal cambiar_circuito(id: String)

const AZUL := Color("0b3247")
const MAR := Color("1583b5")
const ARENA := Color("f3e6c8")
const NARANJA := Color("ff7a1a")
const VIOLETA := Color("d9a0ff")     # Aclarado para leerse sobre el azul
const GRAFITO := Color("1c2226")
const TITULAR := preload("res://fuentes/barlow-condensed-latin-700-italic.woff2")
const TEXTO := preload("res://fuentes/barlow-condensed-latin-600-normal.woff2")

var minimapa := Minimapa.new()
var alias := LineEdit.new()
var rival := "mejor"
var modo := "carrera"             # Con rivales o contrarreloj
var clase := LineEdit.new()
var enlace: Enlace
var companero := {}             # Carrera descargada del compañero elegido

var avatar := "nora"
var vehiculo := "buggy"
var materia := ""
var nivel := "bronce"
var contenido: Contenido
var reto := PanelReto.new()
var mandos := Mandos.new()

var _paso1: VBoxContainer
var _paso2: VBoxContainer
var _nombre_avatar: Label
var _barras: Array[ProgressBar] = []
var _b_avatar := {}
var _b_vehiculo := {}
var _b_nivel := {}
var _b_circuito := {}
var _lista_materias := OptionButton.new()
var _indice_materia := 0
var _b_errores: Button
var _lista_comp := OptionButton.new()
var _marcas := []
var _b_clasif: Button
var _subtitulo: Label
var _clase_revisada := ""
var _consulta := 0
var _estado_envio: Label
var _id_envio := ""
var _fila_clase: Array[Control] = []
var _raiz := Control.new()
var _menu := Control.new()
var _hud := Control.new()
var _panel := Control.new()      # Pausa y resultado
var _carga := ColorRect.new()
var _fijos := []                 # [control, clave] para traducir
var _b_rival := {}
var _b_modo := {}
var _ayuda: Label
var _rotulo_rival: Label
var _placa_puesto: Panel
var _l := {}
var _salud := ProgressBar.new()
var _bidones: Array[Panel] = []
var _turbo := ProgressBar.new()
var _caja: VBoxContainer
var _t_aviso := 0.0
var _t_dif := 0.0

func _ready() -> void:
	_raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	_raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.theme = _tema()
	add_child(_raiz)
	for c in [_hud, _menu, _panel]:
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.visible = false
		_raiz.add_child(c)
	if Ajustes.movil:
		_hacer_hud_movil()
	else:
		_hacer_hud()
	_hacer_menu()
	reto.ui = self
	_raiz.add_child(reto)
	_raiz.move_child(_panel, -1)
	_carga.color = AZUL
	_carga.set_anchors_preset(Control.PRESET_FULL_RECT)
	_raiz.add_child(_carga)
	var l := texto("cargando", 34, ARENA, TITULAR)
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_carga.add_child(l)
	Textos.cambiado.connect(func(): traducir(); poner_materias(); _elegido(); buscar_marcas(); revisar_clase())
	traducir()

func estilo(col: Color, radio := 6, mx := 18, my := 9) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(radio)
	s.content_margin_left = mx
	s.content_margin_right = mx
	s.content_margin_top = my
	s.content_margin_bottom = my
	return s

func _tema() -> Theme:
	var t := Theme.new()
	t.default_font = TEXTO
	t.default_font_size = 22
	for e in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		t.set_stylebox(e, "OptionButton", estilo(Color(1, 1, 1, 0.20 if e == "hover" else 0.12)))
	t.set_stylebox("disabled", "Button", estilo(Color(1, 1, 1, 0.05)))
	t.set_stylebox("normal", "Button", estilo(Color(1, 1, 1, 0.10)))
	t.set_stylebox("hover", "Button", estilo(Color(1, 1, 1, 0.20)))
	t.set_stylebox("pressed", "Button", estilo(MAR))
	t.set_stylebox("hover_pressed", "Button", estilo(MAR.lightened(0.1)))
	var foco := estilo(Color(0, 0, 0, 0))
	foco.set_border_width_all(2)
	foco.border_color = ARENA
	t.set_stylebox("focus", "Button", foco)
	t.set_stylebox("focus", "LineEdit", foco)
	t.set_stylebox("normal", "LineEdit", estilo(Color(0, 0, 0, 0.35)))
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(k, "Button", Color.WHITE)
	t.set_color("font_placeholder_color", "LineEdit", Color(1, 1, 1, 0.55))
	return t

func texto(clave: String, tam: int, col := Color.WHITE, fuente: Font = TEXTO) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", fuente)
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", col)
	if Textos.T.has(clave):
		_fijos.append([l, clave])
	else:
		l.text = clave
	return l

func boton(clave: String, accion: Callable, principal := false) -> Button:
	var b := Button.new()
	if principal:
		b.add_theme_font_override("font", TITULAR)
		b.add_theme_font_size_override("font_size", 38 if not Ajustes.movil else 32)
		b.add_theme_stylebox_override("normal", estilo(NARANJA, 6, 28, 6))
		b.add_theme_stylebox_override("hover", estilo(NARANJA.lightened(0.15), 6, 28, 6))
		b.add_theme_stylebox_override("pressed", estilo(NARANJA.darkened(0.15), 6, 28, 6))
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(k, GRAFITO)
	b.pressed.connect(func(): pulsado.emit())
	b.pressed.connect(accion)
	_fijos.append([b, clave])
	return b

## Botón de sonido (menú y pausa): todo, sin música o silencio
var _modo := 0
func boton_sonido() -> Button:
	return boton("s_%d" % _modo, func(): cambiar_sonido.emit())

func modo_graficos(alta: bool) -> void:
	for p in _fijos:
		if str(p[1]) in ["g_alta", "g_ligera"]:
			p[1] = "g_alta" if alta else "g_ligera"
	traducir()

func modo_sonido(m: int) -> void:
	_modo = m
	for p in _fijos:
		if str(p[1]) in ["s_0", "s_1", "s_2"]:
			p[1] = "s_%d" % m
	traducir()

func traducir() -> void:
	_fijos = _fijos.filter(func(p): return is_instance_valid(p[0]))
	for p in _fijos:
		p[0].text = Textos.t(p[1])
	alias.placeholder_text = Textos.t("alias_ayuda")
	clase.placeholder_text = Textos.t("clase_ayuda")

# --- Menú ------------------------------------------------------------------

func _columna() -> VBoxContainer:
	var v := VBoxContainer.new()
	v.anchor_bottom = 1.0
	v.offset_left = 40
	v.offset_right = 460
	v.offset_top = 12
	v.offset_bottom = -12
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 7)
	_menu.add_child(v)
	return v

func _opciones(v: Control, claves: Array, prefijo: String, destino: Dictionary, accion: Callable, columnas := 3) -> void:
	var zona := GridContainer.new()
	zona.columns = columnas
	zona.add_theme_constant_override("h_separation", 6)
	zona.add_theme_constant_override("v_separation", 6)
	var g := ButtonGroup.new()
	for k in claves:
		var b := boton(prefijo + k, func(): accion.call(k); opciones.emit())
		b.toggle_mode = true
		b.button_group = g
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		destino[k] = b
		zona.add_child(b)
	v.add_child(zona)

## Pide un texto con el teclado del propio teléfono.
func _pedir(campo: LineEdit, clave: String) -> void:
	campo.focus_mode = Control.FOCUS_NONE
	campo.virtual_keyboard_enabled = false
	campo.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and not e.pressed and OS.has_feature("web"):
			var r = JavaScriptBridge.eval("prompt(%s, %s)" % [JSON.stringify(Textos.t(clave)), JSON.stringify(campo.text)], true)
			if r != null:
				campo.text = str(r).strip_edges().left(campo.max_length)
				opciones.emit())

func _hacer_menu() -> void:
	var fondo := Panel.new()
	fondo.add_theme_stylebox_override("panel", estilo(Color(AZUL, 0.92), 0))
	fondo.anchor_bottom = 1.0
	fondo.offset_right = 500 if not Ajustes.movil else 476
	_menu.add_child(fondo)
	# Paso 1: piloto y vehículo
	_paso1 = _columna()
	_paso1.add_child(texto("ISLAND RACE", 44 if Ajustes.movil else 76, Color.WHITE, TITULAR))
	if not Ajustes.movil:
		_paso1.add_child(texto("lema", 22, NARANJA))
	var rotulos := HBoxContainer.new()
	var et_alias := texto("alias", 20, ARENA)
	et_alias.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rotulos.add_child(et_alias)
	var et_clase := texto("clase", 20, ARENA)
	et_clase.custom_minimum_size.x = 120
	rotulos.add_child(et_clase)
	_paso1.add_child(rotulos)
	if Ajustes.movil:
		_pedir(alias, "pide_alias")
		_pedir(clase, "pide_clase")
	alias.max_length = 14
	alias.text_submitted.connect(func(_t): _ir_a(2))
	var campos := HBoxContainer.new()
	campos.add_theme_constant_override("separation", 8)
	alias.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	campos.add_child(alias)
	clase.max_length = 12
	clase.custom_minimum_size.x = 120
	clase.text_submitted.connect(func(_t): _ir_a(2))
	campos.add_child(clase)
	_fila_clase = [et_clase, clase]
	_paso1.add_child(campos)
	var fila := HBoxContainer.new()
	fila.add_child(texto("piloto", 20, ARENA))
	_nombre_avatar = texto("", 20)
	_nombre_avatar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nombre_avatar.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fila.add_child(_nombre_avatar)
	_paso1.add_child(fila)
	var rej := GridContainer.new()
	rej.columns = 4
	rej.add_theme_constant_override("h_separation", 6)
	rej.add_theme_constant_override("v_separation", 6)
	var g := ButtonGroup.new()
	for id in Avatar.IDS:
		var b := Button.new()
		b.toggle_mode = true
		b.button_group = g
		b.custom_minimum_size = Vector2(100, 66 if Ajustes.movil else 92)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		for e in ["normal", "hover", "pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(e, estilo({"normal": Color(1, 1, 1, 0.10), "hover": Color(1, 1, 1, 0.2)}.get(e, MAR), 6, 4, 3))
		b.pressed.connect(func(): avatar = id; _elegido(); opciones.emit())
		b.icon = load("res://detalle/pilotos/retrato_%s.png" % id)
		b.tooltip_text = " · ".join(Avatar.FICHAS[id].filter(func(x): return x != ""))
		_b_avatar[id] = b
		rej.add_child(b)
	_paso1.add_child(rej)
	if not Ajustes.movil:
		_paso1.add_child(texto("vehiculo", 20, ARENA))
	_opciones(_paso1, ModeloVehiculo.IDS, "v_", _b_vehiculo, func(k): vehiculo = k; _elegido())
	var ficha := GridContainer.new()
	ficha.columns = 4
	ficha.add_theme_constant_override("h_separation", 10)
	for k in ["f_vel", "f_ac", "f_campo", "f_golpes"]:
		var et := texto(k, 17, Color(1, 1, 1, 0.85))
		et.custom_minimum_size.x = 92
		ficha.add_child(et)
		var ba := ProgressBar.new()
		ba.max_value = 5
		ba.custom_minimum_size = Vector2(98, 8)
		ba.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		barra(ba, NARANJA)
		_barras.append(ba)
		ficha.add_child(ba)
	_paso1.add_child(ficha)
	ficha.visible = not Ajustes.movil
	_paso1.add_child(boton("siguiente", func(): _ir_a(2), true))
	# Paso 2: materia, nivel y rival
	_paso2 = _columna()
	if not Ajustes.movil:
		_paso2.add_child(texto("ISLAND RACE", 64, Color.WHITE, TITULAR))
	_subtitulo = texto("", 22, NARANJA)
	_paso2.add_child(_subtitulo)
	_opciones(_paso2, Circuito.IDS, "p_", _b_circuito, func(k): cambiar_circuito.emit(k), 3)
	if not Ajustes.movil:
		_paso2.add_child(texto("materia", 20, ARENA))
	_lista_materias.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_lista_materias.item_selected.connect(func(i): materia = _lista_materias.get_item_text(i); opciones.emit())
	_lista_materias.get_popup().add_theme_font_size_override("font_size", 22)
	_paso2.add_child(_lista_materias)
	if not Ajustes.movil:
		_paso2.add_child(texto("nivel", 20, ARENA))
	_opciones(_paso2, Contenido.NIVELES, "n_", _b_nivel, func(k): nivel = k; buscar_marcas())
	if not Ajustes.movil:
		_paso2.add_child(texto("modo", 20, ARENA))
	_opciones(_paso2, ["carrera", "crono"], "m_", _b_modo, func(k): modo = k; buscar_marcas(), 2)
	_rotulo_rival = texto("rival", 20, ARENA)
	_paso2.add_child(_rotulo_rival)
	_opciones(_paso2, ["mejor", "ref", "nadie", "companero"], "r_", _b_rival, func(k): rival = k; buscar_marcas(), 2)
	_lista_comp.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_lista_comp.fit_to_longest_item = false
	_lista_comp.clip_text = true
	_lista_comp.get_popup().add_theme_font_size_override("font_size", 22)
	_lista_comp.item_selected.connect(_bajar_companero)
	_paso2.add_child(_lista_comp)
	_paso2.add_child(boton("correr", func(): correr.emit(), true))
	var volver := boton("volver", func(): _ir_a(1))
	var pie := HBoxContainer.new()
	pie.add_theme_constant_override("separation", 6)
	volver.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pie.add_child(volver)
	_b_clasif = boton("clasificacion", _ver_clasificacion)
	_b_clasif.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pie.add_child(_b_clasif)
	_paso2.add_child(pie)
	_ayuda = texto("controles", 18)
	_ayuda.add_theme_constant_override("outline_size", 7)
	_ayuda.add_theme_color_override("font_outline_color", Color(AZUL, 0.9))
	_ayuda.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_ayuda.offset_left = 524
	_ayuda.offset_right = 950
	_ayuda.offset_top = -94
	_ayuda.offset_bottom = -12
	_menu.add_child(_ayuda)
	_b_errores = Button.new()
	_b_errores.add_theme_font_size_override("font_size", 18)
	_b_errores.add_theme_color_override("font_color", Color("ffc04a"))
	_b_errores.pressed.connect(_ver_errores)
	_b_errores.add_theme_stylebox_override("normal", estilo(Color(AZUL, 0.85)))
	_b_errores.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_b_errores.offset_left = -330
	_b_errores.offset_right = -24
	_b_errores.offset_top = -68
	_b_errores.offset_bottom = -24
	_menu.add_child(_b_errores)
	var idi := boton("idioma", func(): Textos.cambiar(); opciones.emit())
	idi.add_theme_stylebox_override("normal", estilo(Color(AZUL, 0.85)))
	idi.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	idi.offset_left = -150
	idi.offset_right = -24
	idi.offset_top = 24
	idi.offset_bottom = 68
	_menu.add_child(idi)
	var son := boton_sonido()
	son.add_theme_stylebox_override("normal", estilo(Color(AZUL, 0.85)))
	son.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	son.offset_left = -390
	son.offset_right = -162
	son.offset_top = 24
	son.offset_bottom = 68
	son.focus_mode = Control.FOCUS_NONE
	_menu.add_child(son)
	var gra := boton("g_alta" if Detalle.activo else "g_ligera", func(): cambiar_graficos.emit())
	gra.add_theme_stylebox_override("normal", estilo(Color(AZUL, 0.85)))
	gra.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	gra.offset_left = -652
	gra.offset_right = -402
	gra.offset_top = 24
	gra.offset_bottom = 68
	gra.focus_mode = Control.FOCUS_NONE
	gra.visible = not Ajustes.movil
	_menu.add_child(gra)
	var cred := texto("creditos", 15, Color(1, 1, 1, 0.85))
	cred.add_theme_constant_override("outline_size", 5)
	cred.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.55))
	cred.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	cred.offset_left = -330
	cred.offset_right = -24
	cred.offset_top = -30
	cred.offset_bottom = -8
	cred.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_menu.add_child(cred)
	if Ajustes.movil:
		# Zona segura y botones de un dedo de alto
		for v in [_paso1, _paso2]:
			v.offset_left = 28
			v.offset_right = 452
			v.offset_top = 6
			v.offset_bottom = -6
			v.add_theme_constant_override("separation", 6)
		for b in [idi, son]:
			b.offset_top = 14
			b.offset_bottom = 60

func _ir_a(paso: int) -> void:
	_paso1.visible = paso == 1
	_paso2.visible = paso == 2
	_ayuda.visible = paso == 2 and not Ajustes.movil
	opciones.emit()
	if paso == 1:
		if not Ajustes.movil:
			alias.grab_focus()
	else:
		if not Ajustes.movil:
			_lista_materias.grab_focus()
		buscar_marcas()
		revisar_clase()

func codigo() -> String:
	return clase.text.strip_edges().to_upper()

## Muestra lo relacionado con la clase solo si hay una hoja conectada.
func con_enlace() -> void:
	var si := enlace != null and enlace.activo()
	for c in _fila_clase:
		c.visible = si
	_b_clasif.visible = si
	_b_rival["companero"].visible = si
	if not si and rival == "companero":
		rival = "mejor"
		_b_rival["mejor"].set_pressed_no_signal(true)
		_b_rival["companero"].set_pressed_no_signal(false)

## Rellena la lista de compañeros con marca en el vehículo y nivel elegidos.
func buscar_marcas() -> void:
	con_enlace()
	_rotulo_rival.visible = modo == "crono" and not Ajustes.movil
	_b_rival["mejor"].get_parent().visible = modo == "crono"
	_lista_comp.visible = modo == "crono" and rival == "companero"
	companero = {}
	_marcas = []
	_consulta += 1
	if modo != "crono" or rival != "companero" or not _paso2.visible:
		return
	if codigo() == "":
		_aviso_lista("c_sin_clase")
		return
	_aviso_lista("c_buscando")
	var turno := _consulta
	enlace.clasificacion(codigo(), vehiculo, nivel, func(r: Dictionary):
		if turno != _consulta:
			return
		if not r.get("ok", false):
			_aviso_lista("c_mala" if r.get("error", "") == "clase" else "c_red")
			return
		var yo := alias.text.strip_edges().to_lower()
		_marcas = r.tiempos.filter(func(x): return str(x.fantasma) != "" and str(x.alias).to_lower() != yo)
		if _marcas.is_empty():
			_aviso_lista("c_nadie")
			return
		_lista_comp.clear()
		for x in _marcas:
			_lista_comp.add_item("%s   %s" % [str(x.alias), Textos.tiempo(float(x.tiempo))])
		_lista_comp.disabled = false
		_lista_comp.select(0)
		_bajar_companero(0))

## Avisa antes de correr si el resultado no se va a poder enviar.
func revisar_clase() -> void:
	var aviso := ""
	if enlace != null and enlace.activo():
		if codigo() == "":
			aviso = "c_falta"
		elif _clase_revisada == "mal:" + codigo():
			aviso = "c_mala"
		elif _clase_revisada != codigo():
			var c := codigo()
			enlace.clasificacion(c, vehiculo, nivel, func(r: Dictionary):
				if r.get("ok", false):
					_clase_revisada = c
				elif r.get("error", "") == "clase":
					_clase_revisada = "mal:" + c
					if c == codigo():
						revisar_clase())
	_subtitulo.text = Textos.t(aviso if aviso != "" else "d_" + Ajustes.circuito)
	_subtitulo.add_theme_color_override("font_color", NARANJA if aviso == "" else Color("ff9a7a"))

func _aviso_lista(clave: String) -> void:
	_lista_comp.clear()
	_lista_comp.add_item(Textos.t(clave))
	_lista_comp.select(0)
	_lista_comp.disabled = true

func _bajar_companero(i: int) -> void:
	companero = {}
	_consulta += 1
	var turno := _consulta
	enlace.fantasma(codigo(), str(_marcas[i].fantasma), func(d: Dictionary):
		if turno == _consulta:
			companero = d)

func _ver_clasificacion() -> void:
	_menu.visible = false
	_abrir_panel("clasificacion", 900)
	_caja.add_child(texto("%s · %s · %s" % [Textos.t("p_" + Ajustes.circuito), Textos.t("v_" + vehiculo), Textos.t("n_" + nivel)], 22, NARANJA))
	var zona := HBoxContainer.new()
	zona.custom_minimum_size.y = 330 if not Ajustes.movil else 250
	zona.add_theme_constant_override("separation", 36)
	_caja.add_child(zona)
	var b := boton("volver", func(): _panel.visible = false; _menu.visible = true, true)
	_caja.add_child(b)
	traducir()
	b.grab_focus()
	if codigo() == "":
		zona.add_child(texto("c_sin_clase", 24))
		traducir()
		return
	var espera := texto("c_buscando", 24)
	zona.add_child(espera)
	traducir()
	enlace.clasificacion(codigo(), vehiculo, nivel, func(r: Dictionary):
		if not is_instance_valid(zona):
			return
		espera.queue_free()
		if not r.get("ok", false):
			zona.add_child(texto("c_mala" if r.get("error", "") == "clase" else "c_red", 24))
		else:
			_tabla(zona, "t_tiempos", r.tiempos.map(func(x): return [str(x.alias), Textos.tiempo(float(x.tiempo))]))
			_tabla(zona, "t_mejora", r.mejora.map(func(x): return [str(x.alias), Textos.diferencia(-float(x.mejora))]))
			if not r.equipos.is_empty():
				_tabla(zona, "t_equipos", r.equipos.map(func(x): return [str(x.equipo), str(int(x.puntos))]))
		traducir())

## Diez primeros y, si el jugador queda más abajo, también su fila.
func _tabla(zona: Control, titulo: String, filas: Array) -> void:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 2)
	zona.add_child(v)
	v.add_child(texto(titulo, 20, ARENA))
	if filas.is_empty():
		v.add_child(texto("t_vacio", 22, Color(1, 1, 1, 0.75)))
	var yo := alias.text.strip_edges().to_lower()
	for i in filas.size():
		var mia: bool = filas[i][0].to_lower() == yo
		if i >= 10 and not mia:
			continue
		var col := NARANJA if mia else Color.WHITE
		var h := HBoxContainer.new()
		var a := _literal("%d  %s" % [i + 1, filas[i][0]], 22, col)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		a.clip_text = true
		h.add_child(a)
		h.add_child(_literal(filas[i][1], 22, col))
		v.add_child(h)

## Texto que no se traduce aunque coincida con una clave, como un alias.
func _literal(s: String, tam: int, col: Color) -> Label:
	var l := texto("", tam, col)
	l.text = s
	return l

func envio(id: String, estado: String, puesto := 0, de := 0) -> void:
	if id != _id_envio or not is_instance_valid(_estado_envio):
		return
	_estado_envio.text = Textos.t("s_puesto") % [puesto, de] if estado == "enviado" else Textos.t("s_" + estado)
	_estado_envio.add_theme_color_override("font_color", Color("9be36b") if estado == "enviado" else ARENA)

func _elegido() -> void:
	_nombre_avatar.text = Avatar.FICHAS[avatar][0] + " · " + Avatar.FICHAS[avatar][1]
	for i in 4:
		_barras[i].value = Ajustes.VEHICULOS[vehiculo].barras[i]
	aspecto.emit()

## Rellena las materias del idioma actual y conserva la elegida si existe.
func poner_materias() -> void:
	if not contenido:
		return
	var m := contenido.materias()
	_lista_materias.clear()
	for x in m:
		_lista_materias.add_item(x)
	_lista_materias.disabled = m.is_empty()
	if m.is_empty():
		materia = ""
		_lista_materias.text = Textos.t("sin_retos")
	else:
		# Al cambiar de idioma se mantiene la posición: suele ser la misma materia traducida
		var i := m.find(materia)
		_indice_materia = i if i >= 0 else clampi(_indice_materia, 0, m.size() - 1)
		materia = m[_indice_materia]
		_lista_materias.select(_indice_materia)
	_b_errores.visible = not contenido.errores.is_empty()
	_b_errores.text = Textos.t("filas_mal") % contenido.errores.size()

func _ver_errores() -> void:
	_menu.visible = false
	_abrir_panel("revisar")
	var lista := _lista_desplazable(300)
	for e in contenido.errores:
		var l := texto(Textos.t("fila") % e.fila + ": " + Textos.t(e.motivo), 22)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lista.add_child(l)
	_caja.add_child(boton("volver", func(): _panel.visible = false; _menu.visible = true, true))
	traducir()

func _lista_desplazable(alto: int) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, alto)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_caja.add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	sc.add_child(v)
	return v

func _hueco(h: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = h
	return c

func menu(paso := 1) -> void:
	_carga.visible = false
	_hud.visible = false
	_panel.visible = false
	_menu.visible = true
	for par in [[_b_modo, modo], [_b_rival, rival], [_b_avatar, avatar], [_b_vehiculo, vehiculo], [_b_nivel, nivel], [_b_circuito, Ajustes.circuito]]:
		for k in par[0]:
			par[0][k].set_pressed_no_signal(k == par[1])
	poner_materias()
	con_enlace()
	_elegido()
	_ir_a(paso)

# --- Marcador --------------------------------------------------------------

func _placa(ancla: int, r: Rect2) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", estilo(Color(AZUL, 0.72), 8))
	p.set_anchors_preset(ancla)
	p.offset_left = r.position.x
	p.offset_top = r.position.y
	p.offset_right = r.end.x
	p.offset_bottom = r.end.y
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(p)
	return p

func _en(p: Control, l: Control, r: Rect2, alin := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	l.position = r.position
	l.size = r.size
	if l is Label:
		l.horizontal_alignment = alin
	p.add_child(l)

func barra(b: ProgressBar, col: Color) -> void:
	b.show_percentage = false
	b.add_theme_stylebox_override("background", estilo(Color(0, 0, 0, 0.45), 4, 0, 0))
	b.add_theme_stylebox_override("fill", estilo(col, 4, 0, 0))

func _hacer_hud() -> void:
	var a := _placa(Control.PRESET_TOP_LEFT, Rect2(24, 24, 300, 92))
	_en(a, texto("vuelta", 18, ARENA), Rect2(18, 8, 90, 24))
	_en(a, texto("tiempo", 18, ARENA), Rect2(118, 8, 120, 24))
	_l.vuelta = texto("1/3", 46, Color.WHITE, TITULAR)
	_en(a, _l.vuelta, Rect2(18, 28, 90, 56))
	_l.tiempo = texto("0:00,000", 46, Color.WHITE, TITULAR)
	_en(a, _l.tiempo, Rect2(118, 28, 176, 56))

	_placa_puesto = _placa(Control.PRESET_TOP_LEFT, Rect2(24, 124, 150, 92))
	_en(_placa_puesto, texto("posicion", 18, ARENA), Rect2(18, 8, 120, 24))
	_l.puesto = texto("", 54, Color.WHITE, TITULAR)
	_en(_placa_puesto, _l.puesto, Rect2(18, 22, 74, 66))
	_l.de = texto("", 26, ARENA)
	_en(_placa_puesto, _l.de, Rect2(88, 46, 56, 34))

	var b := _placa(Control.PRESET_BOTTOM_LEFT, Rect2(24, -118, 270, 94))
	_en(b, texto("estado", 18, ARENA), Rect2(18, 10, 100, 24))
	barra(_salud, Color("7fc05a"))
	_en(b, _salud, Rect2(112, 16, 140, 14))
	_en(b, texto("turbo", 18, ARENA), Rect2(18, 48, 90, 24))
	for i in Ajustes.TURBO_MAX_BIDONES:
		var p := Panel.new()
		_en(b, p, Rect2(112 + i * 32, 46, 24, 30))
		p.draw.connect(_rayo.bind(p))
		_bidones.append(p)
	barra(_turbo, Circuito.VIOLETA)
	_en(b, _turbo, Rect2(112, 80, 140, 6))

	var c := _placa(Control.PRESET_BOTTOM_RIGHT, Rect2(-214, -118, 190, 94))
	_l.vel = texto("0", 78, Color.WHITE, TITULAR)
	_en(c, _l.vel, Rect2(8, -4, 118, 94), HORIZONTAL_ALIGNMENT_RIGHT)
	_en(c, texto("km/h", 22, ARENA), Rect2(134, 50, 50, 28))

	minimapa.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	minimapa.offset_left = -214
	minimapa.offset_right = -24
	minimapa.offset_top = 16
	minimapa.offset_bottom = 206
	minimapa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(minimapa)

	for q in [["dif", 40, 28, 54], ["aviso", 40, 252, 54], ["cuenta", 190, 190, 230]]:
		var l := texto("", q[1], Color.WHITE, TITULAR)
		l.set_anchors_preset(Control.PRESET_CENTER_TOP)
		l.offset_left = -420
		l.offset_right = 420
		l.offset_top = q[2]
		l.offset_bottom = q[2] + q[3]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_constant_override("outline_size", 14)
		l.add_theme_color_override("font_outline_color", Color(AZUL, 0.9))
		_hud.add_child(l)
		_l[q[0]] = l

## Marcador para teléfono: datos arriba, estado en el centro y los mandos en las esquinas.
func _hacer_hud_movil() -> void:
	var a := _placa(Control.PRESET_TOP_LEFT, Rect2(14, 12, 244, 70))
	_en(a, texto("vuelta", 15, ARENA), Rect2(14, 4, 80, 20))
	_en(a, texto("tiempo", 15, ARENA), Rect2(88, 4, 120, 20))
	_l.vuelta = texto("1/3", 36, Color.WHITE, TITULAR)
	_en(a, _l.vuelta, Rect2(14, 20, 70, 46))
	_l.tiempo = texto("0:00,000", 36, Color.WHITE, TITULAR)
	_en(a, _l.tiempo, Rect2(88, 20, 150, 46))
	_placa_puesto = _placa(Control.PRESET_TOP_LEFT, Rect2(14, 88, 126, 58))
	_l.puesto = texto("", 44, Color.WHITE, TITULAR)
	_en(_placa_puesto, _l.puesto, Rect2(14, -2, 60, 56))
	_l.de = texto("", 24, ARENA)
	_en(_placa_puesto, _l.de, Rect2(72, 18, 50, 32))
	var b := _placa(Control.PRESET_CENTER_BOTTOM, Rect2(-122, -56, 244, 46))
	barra(_salud, Color("7fc05a"))
	_en(b, _salud, Rect2(14, 17, 96, 12))
	_l.vel = texto("0", 36, Color.WHITE, TITULAR)
	_en(b, _l.vel, Rect2(112, -3, 66, 46), HORIZONTAL_ALIGNMENT_RIGHT)
	_en(b, texto("km/h", 18, ARENA), Rect2(184, 15, 50, 24))
	barra(_turbo, Circuito.VIOLETA)
	_en(b, _turbo, Rect2(14, 33, 96, 5))
	minimapa.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	minimapa.size = Vector2(126, 126)
	minimapa.offset_left = -142
	minimapa.offset_right = -16
	minimapa.offset_top = 10
	minimapa.offset_bottom = 136
	minimapa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(minimapa)
	for q in [["dif", 30, 14, 40], ["aviso", 32, 148, 44], ["cuenta", 150, 110, 180]]:
		var l := texto("", q[1], Color.WHITE, TITULAR)
		l.set_anchors_preset(Control.PRESET_CENTER_TOP)
		l.offset_left = -330
		l.offset_right = 330
		l.offset_top = q[2]
		l.offset_bottom = q[2] + q[3]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_constant_override("outline_size", 12)
		l.add_theme_color_override("font_outline_color", Color(AZUL, 0.9))
		_hud.add_child(l)
		_l[q[0]] = l
	mandos.reto = reto
	_hud.add_child(mandos)

## El mismo rayo que se ve dentro de los aros.
func _rayo(p: Panel) -> void:
	var pts := PackedVector2Array([Vector2(13, 4), Vector2(6, 17), Vector2(11, 17), Vector2(9, 27), Vector2(18, 12), Vector2(12.5, 12), Vector2(17, 4)])
	p.draw_colored_polygon(pts, Color("fff2a8") if p.get_meta("lleno", false) else Color(1, 1, 1, 0.22))

func libre() -> bool:
	return _t_aviso <= 0.0

func hud(con_rivales := false) -> void:
	_placa_puesto.visible = con_rivales
	_menu.visible = false
	_panel.visible = false
	_hud.visible = true
	_l.dif.text = ""
	_l.aviso.text = ""

func pintar(vuelta: int, t: float, v: Vehiculo) -> void:
	_l.vuelta.text = "%d/%d" % [vuelta, Ajustes.VUELTAS]
	_l.tiempo.text = Textos.tiempo(t)
	_l.vel.text = str(int(absf(v.rapidez()) * 3.6))
	var averia := v.t_averia > 0.0
	_salud.value = (1.0 - v.t_averia / Ajustes.AVERIA_DURACION) * 100.0 if averia else 100.0 - v.danyo
	(_salud.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = Color("ff5a3c") if averia or v.danyo > 65.0 else (Color("ffc04a") if v.danyo > 35.0 else Color("7fc05a"))
	for i in _bidones.size():
		var lleno := i < v.bidones
		if not _bidones[i].has_meta("lleno") or _bidones[i].get_meta("lleno") != lleno:
			_bidones[i].set_meta("lleno", lleno)
			_bidones[i].add_theme_stylebox_override("panel", estilo(Circuito.VIOLETA if lleno else Color(0, 0, 0, 0.45), 5, 0, 0))
	_turbo.value = v.t_turbo / Ajustes.TURBO_DURACION * 100.0
	_turbo.visible = v.t_turbo > 0.0
	mandos.cargas = v.bidones

func posicion(p: int, de: int) -> void:
	if p <= 0 or _l.puesto.text == "%dº" % p:
		return
	_l.puesto.text = "%dº" % p
	_l.puesto.add_theme_color_override("font_color", Color("ffd75a") if p <= 3 else Color.WHITE)
	_l.de.text = Textos.t("de") % de

func aviso(texto: String, dura := 2.0, col := Color.WHITE) -> void:
	_l.aviso.text = texto
	_l.aviso.add_theme_color_override("font_color", col)
	_t_aviso = dura

func diferencia(d: float, nombre: String) -> void:
	_l.dif.text = "%s  %s" % [Textos.diferencia(d), nombre]
	_l.dif.add_theme_color_override("font_color", Color("9be36b") if d < 0.0 else Color("ff9a7a"))
	_t_dif = 3.0

func cuenta(texto: String) -> void:
	_l.cuenta.text = texto

func _process(dt: float) -> void:
	_t_aviso -= dt
	_t_dif -= dt
	if _t_aviso <= 0.0:
		_l.aviso.text = ""
	if _t_dif <= 0.0:
		_l.dif.text = ""

# --- Pausa y resultado -----------------------------------------------------

func _abrir_panel(titulo: String, ancho := 460, a_un_lado := false) -> void:
	for h in _panel.get_children():
		h.queue_free()
	var vela := ColorRect.new()
	vela.color = Color(0.02, 0.07, 0.10, 0.12 if a_un_lado else 0.5)
	vela.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(vela)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	# En la meta el panel deja sitio al piloto
	if a_un_lado:
		centro.anchor_right = 0.64
	_panel.add_child(centro)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", estilo(Color(AZUL, 0.96), 10, 40 if not Ajustes.movil else 26, 24 if not Ajustes.movil else 10))
	p.custom_minimum_size.x = ancho if not Ajustes.movil else mini(ancho, 560 if a_un_lado else 800)
	centro.add_child(p)
	_caja = VBoxContainer.new()
	_caja.add_theme_constant_override("separation", 9 if not Ajustes.movil else 4)
	p.add_child(_caja)
	_caja.add_child(texto(titulo, 60 if not Ajustes.movil else 36, Color.WHITE, TITULAR))
	_panel.visible = true

func _fila(clave: String, valor: String, col := Color.WHITE) -> void:
	var h := HBoxContainer.new()
	var a := texto(clave, 24, ARENA)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(a)
	h.add_child(texto(valor, 28, col))
	_caja.add_child(h)

func pausa() -> void:
	_abrir_panel("pausa")
	var b := boton("seguir", func(): reanudar.emit(), true)
	_caja.add_child(b)
	_caja.add_child(boton("repetir", func(): repetir.emit()))
	_caja.add_child(boton_sonido())
	_caja.add_child(boton("menu", func(): ir_al_menu.emit()))
	traducir()
	b.grab_focus()

static func solucion(r: Dictionary) -> String:
	match r.tipo:
		"ordenar":
			return "  →  ".join(r.pasos)
		"relacionar":
			return "   ·   ".join(r.parejas.map(func(p): return p[0] + ": " + p[1]))
	return r.correcta

## d: tiempo, vuelta, marca, record, dif, rival, pista, saber (-1 sin retos), fallos
func resultado(d: Dictionary) -> void:
	_abrir_panel("meta", 700, true)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 40 if not Ajustes.movil else 24)
	_caja.add_child(fila)
	var cifras := [["posicion", "%dº" % d.puesto, Color("ffd75a") if d.puesto <= 3 else Color.WHITE]] if d.puesto > 0 else []
	for q in cifras + [["tiempo", Textos.tiempo(d.tiempo), Color.WHITE], ["p_pista", "%d" % d.pista, NARANJA], ["p_saber", "%d" % d.saber if d.saber >= 0 else "–", Color("9be36b")]]:
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", -4)
		v.add_child(texto(q[0], 20, ARENA))
		v.add_child(texto(q[1], 58 if not Ajustes.movil else 40, q[2], TITULAR))
		fila.add_child(v)
	if d.record:
		_caja.add_child(texto("record", 26, Color("9be36b")))
	if not Ajustes.movil:
		_fila("mejor_vuelta", Textos.tiempo(d.vuelta))
	_fila("tu_mejor", Textos.tiempo(d.marca))
	if d.rival != "":
		_fila(Textos.t("contra") + " " + d.rival, Textos.diferencia(d.dif), Color("9be36b") if d.dif < 0.0 else Color("ff9a7a"))
	if not d.orden.is_empty():
		var g := GridContainer.new()
		g.columns = 2
		g.add_theme_constant_override("h_separation", 36)
		g.add_theme_constant_override("v_separation", 0)
		for k in d.orden.size():
			var i: int = k / 2 + (k % 2) * ceili(d.orden.size() / 2.0)
			var o: Dictionary = d.orden[i]
			var col := NARANJA if o.yo else Color.WHITE
			var h := HBoxContainer.new()
			h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var no := _literal("%d  %s" % [i + 1, o.nombre], 21, col)
			no.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(no)
			h.add_child(_literal(Textos.tiempo(o.tiempo), 21, col))
			g.add_child(h)
		_caja.add_child(g)
	_id_envio = d.get("id", "")
	if _id_envio != "":
		_estado_envio = _literal("", 22, ARENA)
		_caja.add_child(_estado_envio)
		envio(_id_envio, "enviando" if codigo() != "" else "sin_clase")
	if not d.fallos.is_empty():
		_caja.add_child(texto("repasa", 22, NARANJA))
		var lista := _lista_desplazable(mini(d.fallos.size() * 88, 112 if not Ajustes.movil else 62))
		for r in d.fallos:
			for q in [[r.pregunta, 20, Color.WHITE], [solucion(r) + ("" if r.explicacion == "" else ". " + r.explicacion), 19, ARENA]]:
				var l := texto(q[0], q[1], q[2])
				l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				lista.add_child(l)
	var b := boton("repetir", func(): repetir.emit(), true)
	var me := boton("menu", func(): ir_al_menu.emit())
	if Ajustes.movil:
		var pie := HBoxContainer.new()
		pie.add_theme_constant_override("separation", 8)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		me.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pie.add_child(me)
		pie.add_child(b)
		_caja.add_child(pie)
	else:
		_caja.add_child(b)
		_caja.add_child(me)
	traducir()
	b.grab_focus()

func cerrar_panel() -> void:
	_panel.visible = false
