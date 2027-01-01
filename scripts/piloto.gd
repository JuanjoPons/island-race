class_name Piloto
## Conductor automático. Sirve para probar el circuito y grabar la marca de referencia.

static func decidir(v: Vehiculo, c: Circuito, ritmo: float, carril := INF) -> Array:
	var vf := v.rapidez()
	var hacia := posmod(v.indice + int(3.5 + vf * 0.26), c.n)
	var l := 0.0
	if carril != INF:
		l = carril
	else:
		for o in c.obstaculos:
			var d := posmod(int(o[0] * c.n) - v.indice, c.n)
			if d < 20:
				l = -signf(o[1]) * 2.0
	var p := c.punto(hacia, l)
	var d2 := Vector2(p.x - v.position.x, p.z - v.position.z)
	var ang := v.adelante().angle_to(d2.normalized())
	var tope := 99.0
	for k in range(0, int(4 + vf * 0.75)):
		var q := absf(c.curva[posmod(v.indice + k, c.n)])
		var permitida := sqrt(17.0 * ritmo / maxf(q, 0.002))
		tope = minf(tope, sqrt(permitida * permitida + 2.0 * 9.0 * k * 2.0))
	tope *= ritmo
	return [1.0 if vf < tope else 0.0, 1.0 if vf > tope + 2.0 else 0.0, clampf(ang * 3.2, -1.0, 1.0)]
