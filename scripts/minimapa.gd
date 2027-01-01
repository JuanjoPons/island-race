class_name Minimapa
extends Control

var circuito: Circuito
var coche: Node3D
var fantasma: Node3D
var carrera: Node
var _linea := PackedVector2Array()

func preparar(c: Circuito) -> void:
	circuito = c
	for i in range(0, c.n, 4):
		_linea.append(_a(c.pts[i]))
	_linea.append(_linea[0])

func _a(p: Vector3) -> Vector2:
	return Vector2(p.x / circuito.escala_mapa + 0.5, p.z / circuito.escala_mapa + 0.5) * size

func _process(_d: float) -> void:
	if is_visible_in_tree():
		queue_redraw()

func _draw() -> void:
	if _linea.is_empty():
		return
	draw_polyline(_linea, Color(0.05, 0.12, 0.17, 0.75), 9.0, true)
	draw_polyline(_linea, Color("f3e6c8"), 4.0, true)
	var s := _a(circuito.pts[0])
	draw_line(s + Vector2(0, -7), s + Vector2(0, 7), Color("ff7a1a"), 3.0)
	if fantasma and fantasma.visible:
		draw_circle(_a(fantasma.position), 5.5, Color("52d6ff"))
	if carrera and not carrera.coches.is_empty():
		for r in carrera.rivales:
			draw_circle(_a(r.position), 4.6, Color.WHITE)
			draw_circle(_a(r.position), 3.6, Rival.COLORES[r.avatar])
	if coche:
		draw_circle(_a(coche.position), 7.5, Color.WHITE)
		draw_circle(_a(coche.position), 5.5, Color("d8281c"))
