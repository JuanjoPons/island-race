class_name Mandos
extends Control
## Mandos táctiles: dirección a la izquierda; gas, freno, turbo y rescate a la derecha.
## Lee cada dedo por separado, para poder girar, acelerar y contestar a la vez.

signal turbo
signal rescate
signal pausa

const CLARO := Color(1, 1, 1, 0.9)
var reto: PanelReto
var gas := 0.0
var freno := 0.0
var giro := 0.0
var cargas := 0                    # Turbos disponibles
var _dedos := {}                   # dedo -> mando que pulsa

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## Centro y radio de cada mando
func _sitio() -> Dictionary:
	var w := size.x
	var h := size.y
	return {"izquierda": [Vector2(82, h - 84), 62.0], "derecha": [Vector2(222, h - 84), 62.0],
		"gas": [Vector2(w - 84, h - 92), 70.0], "freno": [Vector2(w - 226, h - 72), 54.0],
		"turbo": [Vector2(w - 82, h - 222), 48.0], "rescate": [Vector2(w - 192, h - 186), 30.0], "pausa": [Vector2(w - 186, 42), 28.0]}

func _cual(p: Vector2) -> String:
	# La dirección ocupa toda la esquina: basta deslizar el pulgar a un lado o a otro
	if p.x < 320.0 and p.y > size.y - 200.0:
		return "izquierda" if p.x < 152.0 else "derecha"
	var s := _sitio()
	var mejor := ""
	var d0 := 1.0
	for k in ["gas", "freno", "turbo", "rescate", "pausa"]:
		var d: float = p.distance_to(s[k][0]) / (s[k][1] * (1.3 if s[k][1] > 32.0 else 1.5))
		if d < d0:
			d0 = d
			mejor = k
	return mejor

func _input(e: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			# Las respuestas rápidas se tocan con otro dedo mientras se conduce
			if reto.activo and reto.rapido and reto.tocar(e.position):
				return
			var c := _cual(e.position)
			if c == "pausa" and reto.activo:
				return
			if c != "":
				_dedos[e.index] = c
				match c:
					"turbo": turbo.emit()
					"rescate": rescate.emit()
					"pausa": pausa.emit()
		else:
			_dedos.erase(e.index)
		_leer()
	elif e is InputEventScreenDrag and _dedos.has(e.index) and _dedos[e.index] in ["izquierda", "derecha", "gas", "freno", ""]:
		var c := _cual(e.position)
		_dedos[e.index] = c if c in ["izquierda", "derecha", "gas", "freno"] else ""
		_leer()

func _notification(que: int) -> void:
	if que == NOTIFICATION_VISIBILITY_CHANGED or que == NOTIFICATION_APPLICATION_FOCUS_OUT:
		soltar()

func soltar() -> void:
	_dedos.clear()
	_leer()

func _leer() -> void:
	var v := _dedos.values()
	gas = 1.0 if "gas" in v else 0.0
	freno = 1.0 if "freno" in v else 0.0
	giro = (1.0 if "derecha" in v else 0.0) - (1.0 if "izquierda" in v else 0.0)
	queue_redraw()

func _process(_dt: float) -> void:
	if get_meta("cargas", -1) != cargas:
		set_meta("cargas", cargas)
		queue_redraw()

func _draw() -> void:
	var s := _sitio()
	var v := _dedos.values()
	for k in s:
		var c: Vector2 = s[k][0]
		var r: float = s[k][1]
		var on: bool = k in v
		var fondo := Color(Interfaz.AZUL, 0.55)
		match k:
			"gas": fondo = Color("3f8f3a", 0.62)
			"freno": fondo = Color("b8321f", 0.62)
			"turbo": fondo = Color(Circuito.VIOLETA, 0.75) if cargas > 0 else Color(Interfaz.AZUL, 0.4)
		if on:
			fondo = fondo.lightened(0.35)
			fondo.a = 0.9
		draw_circle(c, r, fondo, true, -1.0, true)
		draw_arc(c, r, 0, TAU, 48, Color(1, 1, 1, 0.55 if k != "turbo" or cargas > 0 else 0.25), 2.5, true)
		match k:
			"izquierda", "derecha":
				var d := -1.0 if k == "izquierda" else 1.0
				draw_colored_polygon(PackedVector2Array([c + Vector2(d * 30, 0), c + Vector2(-d * 16, -28), c + Vector2(-d * 16, 28)]), CLARO)
			"gas", "freno", "turbo":
				_letra(Textos.t("b_" + k), c + Vector2(0, 8), 24 if k == "gas" else 20, CLARO if k != "turbo" or cargas > 0 else Color(1, 1, 1, 0.45))
				if k == "turbo":
					for i in Ajustes.TURBO_MAX_BIDONES:
						draw_circle(c + Vector2((i - 1) * 16, 22), 5.0, Color("fff2a8") if i < cargas else Color(1, 1, 1, 0.22), true, -1.0, true)
			"rescate":
				draw_arc(c, 13, -PI * 0.35, PI * 1.35, 24, CLARO, 4.0, true)
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -19), c + Vector2(13, -13), c + Vector2(3, -3)]), CLARO)
			"pausa":
				for x in [-7.0, 7.0]:
					draw_rect(Rect2(c + Vector2(x - 3.5, -11), Vector2(7, 22)), CLARO)

func _letra(t: String, p: Vector2, tam: int, col: Color) -> void:
	var w := Interfaz.TITULAR.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	draw_string(Interfaz.TITULAR, p - Vector2(w * 0.5, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, col)
