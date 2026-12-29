class_name Sonido
extends Node
## Sonidos provisionales generados por código.

var activo := true
var _motor := AudioStreamPlayer.new()
var _toque := AudioStreamPlayer.new()
var _golpe := AudioStreamPlayer.new()
const F := 22050

func _ready() -> void:
	# Un ciclo de motor de cuatro tiempos a 45 Hz, repetido
	var n := 490 * 4
	var d := PackedFloat32Array()
	var rng := RandomNumberGenerator.new()
	for i in n:
		var x := float(i) / 490.0
		var s := 0.0
		for h in range(1, 9):
			s += sin(TAU * x * h + h * 0.7) / h * (1.0 if h % 2 else 0.6)
		s *= 0.75 + 0.25 * sin(TAU * x / 4.0)
		d.append(s * 0.3)
	_motor.stream = _onda(d, true)
	_motor.volume_db = -60.0
	var g := PackedFloat32Array()
	for i in 5000:
		var e := exp(-i / 900.0)
		g.append((rng.randf_range(-0.5, 0.5) + sin(i * 0.02)) * e * 0.6)
	_golpe.stream = _onda(g, false)
	var b := PackedFloat32Array()
	for i in 3300:
		b.append(sin(TAU * 660.0 * i / F) * 0.35 * minf(1.0, (3300 - i) / 1500.0) * minf(1.0, i / 80.0))
	_toque.stream = _onda(b, false)
	_toque.volume_db = -8.0
	for p in [_motor, _toque, _golpe]:
		add_child(p)

func _onda(d: PackedFloat32Array, bucle: bool) -> AudioStreamWAV:
	var by := PackedByteArray()
	by.resize(d.size() * 2)
	for i in d.size():
		by.encode_s16(i * 2, int(clampf(d[i], -1, 1) * 32000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = F
	w.data = by
	if bucle:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = d.size()
	return w

func motor(rapidez: float, gas: float, encendido: bool) -> void:
	if not (activo and encendido):
		_motor.stop()
		return
	if not _motor.playing:
		_motor.play()
	# Marchas simuladas
	var m := fmod(rapidez, 11.5) / 11.5 if rapidez < 34.0 else 0.95
	_motor.pitch_scale = lerpf(_motor.pitch_scale, 0.75 + m * 0.85 + rapidez * 0.012, 0.2)
	_motor.volume_db = lerpf(_motor.volume_db, -17.0 + gas * 5.0, 0.15)

func toque(tono := 1.0) -> void:
	if activo:
		_toque.pitch_scale = tono
		_toque.play()

func golpe(fuerza: float) -> void:
	if activo:
		_golpe.volume_db = clampf(-16.0 + fuerza, -14.0, 0.0)
		_golpe.play()
