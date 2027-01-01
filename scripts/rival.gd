class_name Rival
extends Vehiculo
## Coche conducido por el juego. Usa la misma conducción que el del jugador.

const COLORES := {"nora": Color("1f5fc4"), "laia": Color("c98a3c"), "julia": Color("2f8a35"), "martina": Color("12a39a"),
	"marc": Color("7a4322"), "dani": Color("1d1f24"), "eric": Color("e6c21a"), "alex": Color("e4e6e8")}

const CERCA := 20.0

var propio := 0.0                  # Más rápido o más lento que la media
var llegada := 0.0                 # Segundos al cruzar la meta; 0 si aún corre
var _carril := 0.0
var _gusto := 0.0                  # Lado de la pista que prefiere
var _cambio := 0.0
var _quieto := 0.0
var _turbos := 0.0
var _despiste := 0.0
var _por_atajo := false
var _rng := RandomNumberGenerator.new()
var _cartel := Label3D.new()

func preparar(c: Circuito) -> void:
	super(c)
	for p in _polvo:
		p.amount = 12 if not Ajustes.movil else 6
	_cartel.text = Avatar.FICHAS[avatar][0]
	_cartel.font = preload("res://fuentes/barlow-condensed-latin-600-normal.woff2")
	_cartel.font_size = 64
	_cartel.outline_size = 18
	_cartel.pixel_size = 0.0075
	_cartel.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_cartel.shaded = false
	_cartel.position.y = 2.75
	_cartel.visibility_range_end = 70.0
	add_child(_cartel)
	# De lejos, y para la sombra, basta una silueta: ocho coches completos serían demasiado para un portátil
	for mi in modelo.find_children("*", "MeshInstance3D", true, false):
		mi.visibility_range_end = CERCA
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var silueta := ModeloVehiculo.silueta(tipo, COLORES[avatar], COLORES[avatar].darkened(0.3))
	for k in 2:
		var mi := MeshInstance3D.new()
		mi.mesh = silueta
		mi.position.y = modelo.radio
		if k == 0:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			mi.visibility_range_end = CERCA
		else:
			mi.visibility_range_begin = CERCA
		add_child(mi)

func _pintura() -> Color:
	return COLORES[avatar]

## El aro de turbo es del jugador: los rivales no lo gastan.
func _bidones(_dt: float) -> void:
	pass

func _choques() -> void:
	for c in circuito.choques_cerca(position.x, position.z):
		_choca(c)

func empezar(puesto: int, semilla: int, ritmo_propio: float) -> void:
	_rng.seed = semilla
	propio = ritmo_propio
	llegada = 0.0
	_quieto = 0.0
	_despiste = 0.0
	_cambio = 0.0
	_turbos = _rng.randf_range(12.0, 30.0)
	bloqueado = true
	visible = true
	a_la_salida(puesto)
	_carril = lateral
	_gusto = lateral

## ventaja: metros que lleva al jugador (negativo si va detrás)
func conducir(dt: float, coches: Array, ventaja: float, base: float) -> void:
	# Afloja si se escapa y aprieta si se queda, para que siempre haya alguien cerca
	var ritmo := base + propio - clampf(ventaja / 260.0, -0.6, 1.0) * clampf(0.13 - propio * 0.7, 0.06, 0.24)
	_despiste -= dt
	if _despiste < -14.0 and _rng.randf() < dt * 0.06:
		_despiste = 1.6
	if _despiste > 0.0:
		ritmo *= 0.86
	ritmo = clampf(ritmo, 0.5, 0.99)
	_turbos -= dt
	if _turbos < 0.0:
		_turbos = _rng.randf_range(18.0, 34.0)
		if ventaja < 30.0 and t_averia <= 0.0 and t_rescate <= 0.0 and _recta():
			t_turbo = Ajustes.TURBO_DURACION * 0.7
	_cambio -= dt
	if _cambio < 0.0:
		_cambio = _rng.randf_range(4.0, 9.0)
		_gusto = _rng.randf_range(-2.6, 2.6)
	var meta := _gusto
	var vf := rapidez()
	# Adelantar: se aparta del coche más cercano que lleve delante
	var cerca := 16.0
	for o: Vehiculo in coches:
		if o == self or o.t_rescate > 0.0:
			continue
		var d := o.avance - avance
		if d > 0.5 and d < cerca and absf(o.lateral - lateral) < 2.6 and o.rapidez() < vf + 1.5:
			cerca = d
			var lado := -1.0 if o.lateral > 0.3 else (1.0 if o.lateral < -0.3 else (1.0 if lateral >= o.lateral else -1.0))
			meta = clampf(o.lateral + lado * 3.1, -4.6, 4.6)
	# Algunos toman el atajo; lo deciden antes de llegar
	var at := circuito.atajo(indice + 6)
	if at == INF:
		_por_atajo = _rng.randf() < 0.3 if _rng.randf() < 0.02 else _por_atajo
	elif _por_atajo:
		meta = at
	for o in circuito.obstaculos:
		var d := posmod(int(o[0] * circuito.n) - indice, circuito.n)
		if d < 24 and absf(meta - o[1]) < 2.9:
			meta = o[1] - signf(o[1]) * 3.1
	_carril = move_toward(_carril, meta, dt * (1.5 + vf * (0.34 if at != INF else 0.14)))
	var m := Piloto.decidir(self, circuito, ritmo, _carril)
	paso(dt, m[0], m[1], m[2])
	# Atascado o del revés: vuelve al camino
	if t_rescate <= 0.0 and (vf < 2.0 or adelante().dot(circuito.tan[indice]) < 0.0):
		_quieto += dt
		if _quieto > 2.5:
			_quieto = 0.0
			_colocar(7.0)
	else:
		_quieto = 0.0

func _recta() -> bool:
	for k in range(0, 45, 5):
		if absf(circuito.curva[posmod(indice + k, circuito.n)]) > 0.007:
			return false
	return true
