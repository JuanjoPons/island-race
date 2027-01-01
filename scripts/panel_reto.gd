class_name PanelReto
extends Control
## Muestra un reto y avisa de la respuesta. Un mismo panel sirve para los cinco tipos.

## uso: turbo, averia, fuera, incidencia o final
signal contestado(reto: Dictionary, uso: String, acierto: bool, segundos: float)
## Se cierra la explicación (solo en los retos largos)
signal cerrado(uso: String)

const VERDE := Color("7fc05a")
const ROJO := Color("ff7a5c")

var ui: Interfaz
var contenido: Contenido
var activo := false
var rapido := false
var _r := {}
var _uso := ""
var _t := 0.0
var _limite: ProgressBar
var _botones: Array[Button] = []
var _valores := []
var _elegidos := []
var _campo: LineEdit
var _izq: Array[Button] = []
var _sel := 0
var _caja: VBoxContainer
var _resuelto := false
var _rollo: ScrollContainer
var _ok: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

func abrir(r: Dictionary, uso: String) -> void:
	for h in get_children():
		h.queue_free()
	_r = r
	_uso = uso
	_t = 0.0
	_resuelto = false
	rapido = uso in ["turbo", "averia", "fuera"]
	activo = true
	visible = true
	_botones.clear()
	_izq.clear()
	_elegidos.clear()
	_sel = 0
	_ok = null
	var col: Color = {"turbo": Circuito.VIOLETA, "averia": ROJO, "fuera": ROJO}.get(uso, Interfaz.NARANJA)
	if not rapido:
		var vela := ColorRect.new()
		vela.color = Color(0.02, 0.07, 0.10, 0.55)
		vela.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(vela)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if rapido:
		# Arriba, para no tapar el coche
		centro.anchor_bottom = 0.0
		centro.offset_top = 14 if not Ajustes.movil else 6
		centro.offset_bottom = 244 if not Ajustes.movil else 206
	add_child(centro)
	var p := PanelContainer.new()
	var est := ui.estilo(Color(Interfaz.AZUL, 0.94), 10, 24 if rapido else 32, (12 if rapido else 28) if not Ajustes.movil else 10)
	est.border_width_top = 6
	est.border_color = col
	p.add_theme_stylebox_override("panel", est)
	p.custom_minimum_size.x = (630 if rapido else 760) if not Ajustes.movil else (700 if rapido else 800)
	centro.add_child(p)
	_caja = VBoxContainer.new()
	_caja.add_theme_constant_override("separation", 8 if rapido or Ajustes.movil else 14)
	_rollo = null
	if Ajustes.movil and not rapido:
		# Si no cabe, se desliza con el dedo
		_rollo = ScrollContainer.new()
		_rollo.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		p.add_child(_rollo)
		_caja.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_rollo.add_child(_caja)
	else:
		p.add_child(_caja)
	_caja.add_child(ui.texto("u_" + uso, 20, col.lightened(0.35)))
	var q := ui.texto(r.pregunta, (28 if rapido else 30) if not Ajustes.movil else 25)
	q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caja.add_child(q)
	call("_" + r.tipo)
	if rapido:
		_limite = ProgressBar.new()
		ui.barra(_limite, col.lightened(0.2))
		_limite.custom_minimum_size.y = 6
		_limite.max_value = Ajustes.SEGUNDOS_RAPIDA
		_caja.add_child(_limite)
	ui.traducir()

func cancelar() -> void:
	activo = false
	visible = false

## Un dedo sobre una de las respuestas rápidas
func tocar(p: Vector2) -> bool:
	for i in _botones.size():
		if _botones[i].get_global_rect().has_point(p):
			_opcion(i)
			return true
	return false

func _process(dt: float) -> void:
	if _rollo and visible:
		_rollo.custom_minimum_size.y = minf(_caja.get_combined_minimum_size().y, size.y - 40.0)
	if not (activo and visible) or _resuelto:
		return
	_t += dt
	if rapido:
		_limite.value = Ajustes.SEGUNDOS_RAPIDA - _t
		if _t >= Ajustes.SEGUNDOS_RAPIDA:
			_resolver(false)

func _input(e: InputEvent) -> void:
	if not (activo and is_visible_in_tree()) or _resuelto or not (e is InputEventKey and e.pressed and not e.echo):
		return
	if _r.tipo in ["rapida", "decision"]:
		var k: int = [KEY_1, KEY_2, KEY_3, KEY_4].find(e.physical_keycode)
		if k < 0:
			k = [KEY_KP_1, KEY_KP_2, KEY_KP_3, KEY_KP_4].find(e.physical_keycode)
		if k >= 0 and k < _botones.size():
			get_viewport().set_input_as_handled()
			_opcion(k)

func _boton(texto: String, accion: Callable, tam := 24) -> Button:
	var b := Button.new()
	b.text = texto
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", tam)
	b.pressed.connect(accion)
	# En carrera el foco robaría las flechas y el espacio
	b.focus_mode = Control.FOCUS_NONE if rapido else Control.FOCUS_ALL
	return b

# --- Elegir ----------------------------------------------------------------

func _rapida() -> void:
	_valores = contenido.opciones(_r)
	var zona: BoxContainer = HBoxContainer.new() if rapido else VBoxContainer.new()
	zona.add_theme_constant_override("separation", 10)
	for i in _valores.size():
		var b := _boton("%d   %s" % [i + 1, _valores[i]], _opcion.bind(i))
		_botones.append(b)
		zona.add_child(b)
		b.size_flags_vertical = Control.SIZE_FILL
	_caja.add_child(zona)
	_caja.add_child(ui.texto("ayuda_num", 18, Color(1, 1, 1, 0.75)))

func _decision() -> void:
	_rapida()

func _opcion(i: int) -> void:
	if _resuelto:
		return
	for k in _botones.size():
		if _valores[k] == _r.correcta:
			_marcar(_botones[k], VERDE)
		elif k == i:
			_marcar(_botones[k], ROJO)
	_resolver(_valores[i] == _r.correcta)

func _marcar(b: Button, col: Color) -> void:
	for e in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(e, ui.estilo(col))
	for c in ["font_color", "font_disabled_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, Interfaz.GRAFITO)

# --- Calcular --------------------------------------------------------------

func _calculo() -> void:
	_campo = LineEdit.new()
	_campo.max_length = 14
	_campo.add_theme_font_size_override("font_size", 34)
	_campo.text_submitted.connect(func(_x): _comprobar_calculo())
	_caja.add_child(_campo)
	_caja.add_child(ui.texto("ayuda_calculo", 18, Color(1, 1, 1, 0.75)))
	_ok = ui.boton("comprobar", _comprobar_calculo, true)
	_caja.add_child(_ok)
	if Ajustes.movil:
		_teclado()
	else:
		_campo.grab_focus.call_deferred()

## Teclado numérico en pantalla
func _teclado() -> void:
	_campo.focus_mode = Control.FOCUS_NONE
	_campo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var g := GridContainer.new()
	g.columns = 7
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	for k in ["1", "2", "3", "4", "5", "6", "⌫", "7", "8", "9", "0", ",", "−", "C"]:
		var b := Button.new()
		b.text = k if k != "⌫" else "<"
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size.y = 52
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 28)
		b.pressed.connect(_cifra.bind(k))
		g.add_child(b)
	_caja.add_child(g)
	_caja.move_child(g, _campo.get_index() + 1)

func _cifra(k: String) -> void:
	if _resuelto:
		return
	var t := _campo.text
	match k:
		"⌫": t = t.left(-1)
		"C": t = ""
		"−": t = t.trim_prefix("-") if t.begins_with("-") else "-" + t
		_: t += k
	_campo.text = t.left(_campo.max_length)

func _comprobar_calculo() -> void:
	var n = Contenido.numero(_campo.text)
	if n == null or _resuelto:
		_campo.grab_focus()
		return
	_campo.editable = false
	_resolver(absf(n - _r.valor) < 0.01)

# --- Ordenar ---------------------------------------------------------------

func _ordenar() -> void:
	_valores = _r.pasos.duplicate()
	while _valores == _r.pasos:
		_valores.shuffle()
	for i in _valores.size():
		var b := _boton("", _paso.bind(i))
		_botones.append(b)
		_caja.add_child(b)
	_caja.add_child(ui.texto("ayuda_orden", 18, Color(1, 1, 1, 0.75)))
	_pintar_orden()

func _paso(i: int) -> void:
	if _resuelto:
		return
	# Pulsar uno ya elegido lo quita, junto con los posteriores
	if i in _elegidos:
		_elegidos = _elegidos.slice(0, _elegidos.find(i))
	else:
		_elegidos.append(i)
	_pintar_orden()
	if _elegidos.size() == _valores.size():
		var bien := true
		for k in _elegidos.size():
			var acierta: bool = _valores[_elegidos[k]] == _r.pasos[k]
			_marcar(_botones[_elegidos[k]], VERDE if acierta else ROJO)
			bien = bien and acierta
		_resolver(bien)

func _pintar_orden() -> void:
	for i in _botones.size():
		var k := _elegidos.find(i)
		_botones[i].text = ("%d   " % (k + 1) if k >= 0 else "–   ") + _valores[i]
		_botones[i].add_theme_stylebox_override("normal", ui.estilo(Interfaz.MAR if k >= 0 else Color(1, 1, 1, 0.10)))

# --- Relacionar ------------------------------------------------------------

func _relacionar() -> void:
	_valores = _r.parejas.map(func(p): return p[1])
	var orden := _valores.duplicate()
	while _valores == orden:
		_valores.shuffle()
	_elegidos.resize(_r.parejas.size())
	_elegidos.fill(-1)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 28)
	g.add_theme_constant_override("v_separation", 10)
	for i in _r.parejas.size():
		var a := _boton("", func(): _sel = i; _pintar_parejas(), 22)
		var b := _boton("", _pareja.bind(i), 22)
		_izq.append(a)
		_botones.append(b)
		g.add_child(a)
		g.add_child(b)
	_caja.add_child(g)
	_caja.add_child(ui.texto("ayuda_pareja", 18, Color(1, 1, 1, 0.75)))
	_ok = ui.boton("comprobar", _comprobar_parejas, true)
	_caja.add_child(_ok)
	_pintar_parejas()

func _pareja(i: int) -> void:
	if _resuelto:
		return
	for k in _elegidos.size():
		if _elegidos[k] == i:
			_elegidos[k] = -1
	_elegidos[_sel] = i
	var libre := _elegidos.find(-1)
	if libre >= 0:
		_sel = libre
	_pintar_parejas()

func _pintar_parejas() -> void:
	if _resuelto:
		return
	for i in _izq.size():
		_izq[i].text = "%d   %s" % [i + 1, _r.parejas[i][0]]
		_izq[i].add_theme_stylebox_override("normal", ui.estilo(Interfaz.MAR if i == _sel else Color(1, 1, 1, 0.10)))
		var de := _elegidos.find(i)
		_botones[i].text = ("%d   " % (de + 1) if de >= 0 else "–   ") + _valores[i]
	_ok.disabled = -1 in _elegidos

func _comprobar_parejas() -> void:
	var bien := true
	for i in _izq.size():
		var acierta: bool = _valores[_elegidos[i]] == _r.parejas[i][1]
		_marcar(_botones[_elegidos[i]], VERDE if acierta else ROJO)
		_marcar(_izq[i], VERDE if acierta else ROJO)
		bien = bien and acierta
	_resolver(bien)

# --- Resolver --------------------------------------------------------------

func solucion() -> String:
	return Interfaz.solucion(_r)

func _resolver(bien: bool) -> void:
	_resuelto = true
	if rapido:
		# El juego sigue enseguida; la respuesta queda a la vista un momento
		contestado.emit(_r, _uso, bien, _t)
		var marca := _r
		get_tree().create_timer(0.7 if bien else 1.8).timeout.connect(func():
			if _r == marca and _resuelto:
				activo = false
				visible = false
				cerrado.emit(_uso))
		if not bien and _t >= Ajustes.SEGUNDOS_RAPIDA:
			for k in _botones.size():
				if _valores[k] == _r.correcta:
					_marcar(_botones[k], VERDE)
		return
	if _ok and is_instance_valid(_ok):
		_ok.visible = false
	contestado.emit(_r, _uso, bien, _t)
	_caja.add_child(ui.texto("bien" if bien else "mal", 34, VERDE if bien else ROJO, Interfaz.TITULAR))
	if not bien and _r.tipo != "decision":
		var s := ui.texto(Textos.t("respuesta") + " " + solucion(), 24)
		s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_caja.add_child(s)
	if _r.explicacion != "":
		var x := ui.texto(_r.explicacion, 22, Interfaz.ARENA)
		x.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_caja.add_child(x)
	var b := ui.boton("seguir", func():
		activo = false
		visible = false
		cerrado.emit(_uso), true)
	_caja.add_child(b)
	ui.traducir()
	b.grab_focus.call_deferred()
	if _rollo:
		await get_tree().process_frame
		await get_tree().process_frame
		if is_instance_valid(b) and _rollo:
			_rollo.ensure_control_visible(b)
