class_name Sonido
extends Node
## Mezcla del juego. Los motores y los avisos están sintetizados para el juego;
## la música, los golpes, el público y el ambiente se generaron con elevenlabs.io.

enum { TODO, SIN_MUSICA, SILENCIO }
const R := "res://sonidos/"
## Régimen (rpm) de los tres bucles de cada motor, ralentí y corte
const REGIMEN := {
	"buggy": {"capas": [1300.0, 3000.0, 5400.0], "min": 1200.0, "max": 6900.0},
	"4x4": {"capas": [1000.0, 2100.0, 3700.0], "min": 900.0, "max": 4500.0},
	"pickup": {"capas": [900.0, 2200.0, 4200.0], "min": 850.0, "max": 5200.0},
}
## Velocidad (m/s) a la que cada marcha llega al corte
const MARCHAS := [9.0, 16.0, 24.0, 33.0, 48.0]

var modo := TODO
var rpm := 1000.0
var marcha := 0
var _tipo := ""
var _corte := 0.0                  # Segundos que quedan del cambio de marcha
var _capas: Array[AudioStreamPlayer] = []
var _bucle := {}                   # nombre -> reproductor continuo
var _suelto := {}                  # nombre -> reproductor de un solo golpe
var _musica := ""
var _gaviota := 4.0
static var _despierto := false            # El navegador no deja sonar nada hasta el primer clic o tecla

func _ready() -> void:
	AudioServer.set_bus_volume_db(0, -2.0)
	for i in 3:
		var p := AudioStreamPlayer.new()
		_capas.append(p)
		add_child(p)
	for n in ["rodar", "derrape", "ambiente", "musica_menu", "musica_carrera", "viento", "costa", "motor_pickup_1"]:
		_bucle[n] = _nuevo(n, ".wav" if n in ["viento", "motor_pickup_1"] else ".ogg", true)
	for n in ["golpe1", "golpe2", "salto", "taller", "turbo", "averia", "publico", "chapuzon", "gaviota"]:
		_suelto[n] = _nuevo(n, ".ogg", false)
	for n in ["semaforo", "salida", "control", "recoge", "acierto", "fallo", "pregunta", "meta", "boton"]:
		_suelto[n] = _nuevo(n, ".wav", false)

static func _cargar(n: String, ext: String, bucle: bool) -> AudioStream:
	var s: AudioStream = load(R + n + ext)
	if bucle and s is AudioStreamOggVorbis:
		s.loop = true
	elif bucle and s is AudioStreamWAV:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = roundi(s.get_length() * s.mix_rate)
	return s

func _nuevo(n: String, ext: String, bucle: bool) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = _cargar(n, ext, bucle)
	add_child(p)
	return p

func _input(e: InputEvent) -> void:
	if (e is InputEventKey or e is InputEventMouseButton or e is InputEventScreenTouch) and e.is_pressed():
		_despierto = true

## Un sonido suelto: volumen en decibelios y tono
func toca(n: String, db := -6.0, tono := 1.0) -> void:
	if modo == SILENCIO:
		return
	var p: AudioStreamPlayer = _suelto[n]
	p.volume_db = db
	p.pitch_scale = tono
	p.play()

func golpe(fuerza: float) -> void:
	toca("golpe1" if randf() < 0.5 else "golpe2", clampf(-17.0 + fuerza * 1.1, -14.0, -3.0), randf_range(0.88, 1.1))

func cambiar_modo() -> void:
	modo = (modo + 1) % 3

func _nivel(p: AudioStreamPlayer, objetivo: float, dt: float, ritmo := 8.0) -> void:
	if modo == SILENCIO or not _despierto:
		objetivo = 0.0
	if objetivo <= 0.001 and (not p.playing or p.volume_linear < 0.004):
		if p.playing:
			p.stop()
		return
	if not p.playing:
		p.volume_linear = 0.002
		p.play()
	p.volume_linear = lerpf(p.volume_linear, objetivo, 1.0 - exp(-ritmo * dt))

## Motor del rival más próximo: [distancia, velocidad], o vacío
func cercano(dt: float, r: Array, en_marcha: bool) -> void:
	var p: AudioStreamPlayer = _bucle.motor_pickup_1
	if not r.is_empty():
		p.pitch_scale = lerpf(p.pitch_scale, 0.62 + fmod(r[1], 12.0) * 0.045 + r[1] * 0.008, 1.0 - exp(-7.0 * dt))
	_nivel(p, 0.0 if r.is_empty() or not en_marcha else 0.30 * pow(clampf(1.0 - r[0] / 45.0, 0.0, 1.0), 1.6), dt, 6.0)

## Se llama en cada fotograma. en_marcha: hay coche sonando; tension: 0 (menú o pregunta) a 1 (carrera)
func mezclar(dt: float, coche: Vehiculo, gas: float, en_marcha: bool, musica: String, tension: float) -> void:
	if coche.tipo != _tipo:
		_tipo = coche.tipo
		for i in 3:
			_capas[i].stop()
			_capas[i].stream = _cargar("motor_%s_%d" % [_tipo, i], ".wav", true)
	var d: Dictionary = REGIMEN[_tipo]
	var v := absf(coche.rapidez())
	# Cambio automático con un pequeño corte de gas
	_corte = maxf(_corte - dt, 0.0)
	if marcha < MARCHAS.size() - 1 and v > MARCHAS[marcha] * 0.94:
		marcha += 1
		_corte = 0.16
	elif marcha > 0 and v < MARCHAS[marcha - 1] * 0.74:
		marcha -= 1
	var meta: float = lerpf(d.min, d.max, clampf(v / MARCHAS[marcha], 0.0, 1.0))
	if coche.bloqueado or v < 3.0:
		meta = lerpf(d.min, d.max * 0.62, gas)
	if not coche.en_suelo:
		meta = minf(meta * 1.18, d.max)
	if coche.t_averia > 0.0:
		meta *= 0.75 + 0.12 * sin(Time.get_ticks_msec() * 0.021)
	rpm = lerpf(rpm, meta, 1.0 - exp(-(14.0 if _corte > 0.0 else 9.0) * dt))
	var fuerza := (0.62 + 0.38 * gas) * (0.55 if _corte > 0.0 else 1.0) * lerpf(0.45, 1.0, tension)
	# Reparto entre los tres bucles según el régimen
	var x := log(rpm)
	for i in 3:
		var c := log(d.capas[i])
		var peso := 0.0
		if i > 0 and x < c:
			peso = clampf(1.0 - (c - x) / (c - log(d.capas[i - 1])), 0.0, 1.0)
		elif i < 2 and x >= c:
			peso = clampf(1.0 - (x - c) / (log(d.capas[i + 1]) - c), 0.0, 1.0)
		else:
			peso = 1.0
		_capas[i].pitch_scale = clampf(rpm / d.capas[i], 0.4, 2.5)
		_nivel(_capas[i], sqrt(peso) * fuerza * 0.42 if en_marcha else 0.0, dt, 18.0)
	var suelo := en_marcha and coche.en_suelo
	var patina := coche.patina()
	_bucle.rodar.pitch_scale = 0.75 + v * 0.012
	_nivel(_bucle.rodar, clampf(v / 34.0, 0.0, 1.0) * (0.55 - 0.2 * patina) * tension if suelo else 0.0, dt)
	_bucle.derrape.pitch_scale = 0.86 + 0.10 * patina + v * 0.004
	_nivel(_bucle.derrape, patina * 0.66 * tension if suelo else 0.0, dt, 14.0)
	var mar := coche.circuito.mar_cerca(coche.indice) if coche.circuito else 0.0
	var racha := coche.circuito.viento(coche.indice).length() / 9.0 if coche.circuito else 0.0
	_nivel(_bucle.viento, maxf(pow(clampf(v / 45.0, 0.0, 1.0), 2.0) * 0.42, racha * 0.55) * tension if en_marcha else 0.0, dt, 4.0)
	_nivel(_bucle.ambiente, (0.16 if en_marcha else 0.32) * (1.0 - 0.8 * mar), dt, 2.0)
	_nivel(_bucle.costa, mar * (0.42 if en_marcha else 0.6), dt, 1.6)
	if mar > 0.3:
		_gaviota -= dt * mar
		if _gaviota < 0.0:
			_gaviota = randf_range(7.0, 19.0)
			toca("gaviota", randf_range(-26.0, -17.0), randf_range(0.9, 1.12))
	_musica = musica
	for n in ["musica_menu", "musica_carrera"]:
		_nivel(_bucle[n], (lerpf(0.14, 0.62, tension) if n == "musica_carrera" else 0.55) if n == _musica and modo == TODO else 0.0, dt, 2.5)
