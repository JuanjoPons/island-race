class_name Vehiculo
extends Node3D
## Conducción arcade. No usa el motor de físicas: calcula el movimiento sobre el relieve
## del circuito, lo que la hace ligera y siempre igual en todos los ordenadores.

signal impacto(fuerza: float)
signal bidon_recogido
signal averiado
signal reparado
signal fuera_de_pista
signal al_agua
signal salpica
signal aterriza(fuerza: float)
signal turbo_encendido

var circuito: Circuito
var _cae := false
var _mojado := false
var _en_agua := 0.0
const ANCHO_ATAJO := 3.6
var modelo: ModeloVehiculo
var tipo := "buggy"
var avatar := "nora"
var ficha: Dictionary = Ajustes.VEHICULOS.buggy

var vel := Vector2.ZERO            # Velocidad horizontal (x, z)
var vy := 0.0
var rumbo := 0.0
var en_suelo := true
var indice := 0                    # Punto de la pista más cercano
var avance := 0.0                  # Metros recorridos desde la salida
var lateral := 0.0
var danyo := 0.0
var bidones := 0
var t_turbo := 0.0
var t_averia := 0.0
var t_rescate := 0.0
var bloqueado := true

var _giro := 0.0
var _y_suelo := 0.0
var _espera_bidon: Array[float] = []
var _rodar := 0.0
var _frena := 0.0
var _polvo: Array[CPUParticles3D] = []

func preparar(c: Circuito) -> void:
	circuito = c
	vestir(tipo, avatar)
	for x in [-0.95, 0.95]:
		var p := CPUParticles3D.new()
		p.amount = 26
		p.lifetime = 0.9
		p.local_coords = false
		p.position = Vector3(x, 0.15, 1.6)
		p.direction = Vector3(0, 0.6, 1)
		p.spread = 28.0
		p.gravity = Vector3(0, 0.6, 0)
		p.initial_velocity_min = 1.0
		p.initial_velocity_max = 3.2
		p.scale_amount_min = 0.8
		p.scale_amount_max = 1.7
		var cr := Curve.new()
		cr.add_point(Vector2(0, 0.35))
		cr.add_point(Vector2(1, 1.0))
		p.scale_amount_curve = cr
		var g := Gradient.new()
		g.set_color(0, Color(0.70, 0.45, 0.29, 0.42))
		g.set_color(1, Color(0.80, 0.62, 0.46, 0.0))
		p.color_ramp = g
		var q := QuadMesh.new()
		q.size = Vector2(1.3, 1.3)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.vertex_color_use_as_albedo = true
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.billboard_keep_scale = true # las partículas sin nacer tienen tamaño cero
		var gt := GradientTexture2D.new()
		gt.width = 64
		gt.height = 64
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(0.5, 0.0)
		gt.gradient = Gradient.new()
		gt.gradient.set_color(0, Color.WHITE)
		gt.gradient.set_color(1, Color(1, 1, 1, 0))
		m.albedo_texture = gt
		q.material = m
		p.mesh = q
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.emitting = false
		if Detalle.activo:
			# Nube irregular a partir de ruido, más suave y numerosa
			m.albedo_texture = _nube()
			p.amount = 44
			p.lifetime = 1.5
			p.scale_amount_min = 1.0
			p.scale_amount_max = 2.6
			p.angle_min = 0.0
			p.angle_max = 360.0
			g.set_color(0, Color(0.52, 0.38, 0.28, 0.34))
			g.set_color(1, Color(0.66, 0.55, 0.45, 0.0))
		add_child(p)
		_polvo.append(p)

func vestir(nuevo_tipo: String, nuevo_avatar: String) -> void:
	if modelo and nuevo_tipo == tipo and nuevo_avatar == avatar:
		return
	tipo = nuevo_tipo
	avatar = nuevo_avatar
	ficha = Ajustes.VEHICULOS[tipo]
	if modelo:
		modelo.queue_free()
	modelo = ModeloVehiculo.new(tipo, "" if Ajustes.movil and _pintura().a > 0.0 else avatar, null, _pintura())
	add_child(modelo)
	if circuito:
		_postura(1.0)

## Color propio de la carrocería; transparente: el de serie
func _pintura() -> Color:
	return Color.TRANSPARENT

static func _nube() -> ImageTexture:
	var r := FastNoiseLite.new()
	r.frequency = 0.035
	r.fractal_octaves = 4
	var im := Image.create_empty(96, 96, true, Image.FORMAT_RGBA8)
	for y in 96:
		for x in 96:
			var d := Vector2(x - 47.5, y - 47.5).length() / 48.0
			var a := clampf((1.0 - d) * 1.5 + r.get_noise_2d(x, y) * 1.1 - 0.25, 0.0, 1.0) * smoothstep(1.0, 0.6, d)
			im.set_pixel(x, y, Color(1, 1, 1, a))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

## Solo en la pista, o en uno de los ocho puestos de la parrilla (0 es el primero).
func a_la_salida(puesto := -1) -> void:
	var atras := 4 + 2 * maxi(puesto, 0)
	indice = circuito.n - atras
	avance = -8.0 if puesto < 0 else -atras * circuito.largo / circuito.n
	_cae = false
	danyo = 0.0
	bidones = 0
	t_turbo = 0.0
	t_averia = 0.0
	t_rescate = 0.0
	_espera_bidon.assign(circuito.bidones.map(func(_b): return 0.0))
	for b in circuito.bidones:
		b.visible = true
	_colocar(0.0, 0.0 if puesto < 0 else (-2.5 if puesto % 2 == 0 else 2.5))

func _colocar(rapidez: float, l := 0.0) -> void:
	var p := circuito.punto(indice, l)
	rumbo = circuito.rumbo(indice)
	position = p
	_y_suelo = p.y
	vel = adelante() * rapidez
	vy = 0.0
	_giro = 0.0
	lateral = l
	en_suelo = true
	_postura(1.0)

func adelante() -> Vector2:
	return Vector2(-sin(rumbo), -cos(rumbo))

func derecha() -> Vector2:
	return Vector2(cos(rumbo), -sin(rumbo))

func rapidez() -> float:
	return vel.dot(adelante())

## Cuánto patinan las ruedas, de 0 a 1: por el deslizamiento, el giro mantenido o la frenada
func patina() -> float:
	if bloqueado or not en_suelo or t_rescate > 0.0:
		return 0.0
	var v := absf(rapidez())
	var d := clampf((absf(vel.dot(derecha())) - 0.8) / 2.4, 0.0, 1.0)
	var g := clampf((absf(_giro) - 0.7) / 0.3, 0.0, 1.0) * clampf((v - 9.0) / 12.0, 0.0, 1.0) * 0.8
	var f := clampf((v - 5.0) / 12.0, 0.0, 1.0) * 0.7 if _frena > 0.0 and rapidez() > 0.0 else 0.0
	return maxf(maxf(d * clampf(v / 6.0, 0.0, 1.0), g), f)

func pedir_rescate() -> void:
	if t_rescate <= 0.0:
		t_rescate = Ajustes.RESCATE_DURACION
		# Con el mar justo al lado, el coche sigue hasta el agua
		var hacia := circuito.der[indice] * signf(lateral)
		_cae = circuito.con_mar and absf(lateral) > Ajustes.DIST_MURO and circuito.altura(position.x + hacia.x * 10.0, position.z + hacia.y * 10.0) < 0.6
		if _cae:
			vel += hacia * maxf(7.0 - vel.dot(hacia), 0.0)
		_mojado = false
		if not _cae:
			vel = Vector2.ZERO
		t_turbo = 0.0
		fuera_de_pista.emit()

func usar_turbo() -> bool:
	if bidones > 0 and t_turbo <= 0.0 and t_averia <= 0.0 and t_rescate <= 0.0:
		bidones -= 1
		t_turbo = Ajustes.TURBO_DURACION
		turbo_encendido.emit()
		return true
	return false

func paso(dt: float, gas: float, freno: float, giro: float) -> void:
	_bidones(dt)
	if t_rescate > 0.0:
		t_rescate -= dt
		if t_rescate <= 0.0:
			_cae = false
			_colocar(7.0)
		elif _cae:
			_caer(dt)
		return
	if bloqueado:
		gas = 0.0
		freno = 0.0
		giro = 0.0
	_frena = freno
	t_turbo = maxf(t_turbo - dt, 0.0)
	if t_averia > 0.0:
		t_averia -= dt
		if t_averia <= 0.0:
			danyo = 0.0
			reparado.emit()

	var hierba := absf(lateral) > Ajustes.MEDIO_ANCHO + 0.8 and absf(lateral - circuito.atajo(indice)) > ANCHO_ATAJO
	var vf := vel.dot(adelante())
	var tope := (ficha.hierba if hierba else ficha.vel) as float
	var ac: float = ficha.ac
	if t_turbo > 0.0:
		tope = Ajustes.VEL_MAX_TURBO * (0.6 if hierba else 1.0)
		ac = Ajustes.ACELERACION_TURBO
		gas = 1.0
	if t_averia > 0.0:
		tope = Ajustes.VEL_MAX_AVERIA

	# Dirección: más viva a baja velocidad
	_giro = move_toward(_giro, giro, dt * (4.5 if absf(giro) > 0.05 else 7.0))
	var sentido := clampf(vf / 6.0, -1.0, 1.0)
	var tasa: float = ficha.giro / (1.0 + pow(vf / Ajustes.GIRO_VEL, 2.0))
	if en_suelo:
		rumbo -= _giro * tasa * sentido * dt
	else:
		rumbo -= _giro * tasa * sentido * dt * 0.25

	var f := adelante()
	var r := derecha()
	vf = vel.dot(f)
	var vl := vel.dot(r)
	if en_suelo:
		if gas > 0.0 and vf < tope:
			vf += ac * gas * maxf(1.0 - vf / tope, 0.0) * dt + 0.6 * gas * dt
		if vf > tope:
			vf = move_toward(vf, tope, (14.0 if hierba or t_averia > 0.0 else 8.0) * dt)
		if freno > 0.0:
			if vf > 0.5:
				vf = maxf(vf - Ajustes.FRENADA * freno * dt, 0.0)
			else:
				vf = maxf(vf - 9.0 * freno * dt, -8.0)
		elif gas <= 0.0:
			vf = move_toward(vf, 0.0, (1.5 + absf(vf) * 0.28) * dt)
		vl *= exp(-(Ajustes.AGARRE_HIERBA if hierba else Ajustes.AGARRE_PISTA) * dt)
		# La pendiente frena al subir y empuja al bajar
		if not bloqueado:
			var h1 := circuito.altura(position.x + f.x * 2.0, position.z + f.y * 2.0)
			vf -= clampf((h1 - _y_suelo) * 0.5, -0.5, 0.5) * 6.0 * dt
	if circuito.con_rio:
		var moja := circuito.agua(position.x, position.z) if en_suelo else 0.0
		vf -= vf * moja * 0.42 * dt
		if moja > 0.4 and _en_agua < 0.4 and absf(vf) > 6.0:
			salpica.emit()
		if (moja > 0.4) != (_en_agua > 0.4):
			for p in _polvo:
				p.color = Color(1.9, 2.5, 3.1) if moja > 0.4 else Color.WHITE
		_en_agua = moja
	if circuito.ventoso and not bloqueado:
		var w := circuito.viento(indice)
		vf += w.dot(f) * 0.35 * dt
		vl += w.dot(r) * (1.0 if en_suelo else 0.4) * dt
	vel = f * vf + r * vl
	if bloqueado:
		vel = Vector2.ZERO

	var antes := lateral
	position.x += vel.x * dt
	position.z += vel.y * dt
	_situar()
	_muros(antes)
	_choques()
	_vertical(dt)
	if absf(lateral) > Ajustes.DIST_FUERA or (circuito.con_mar and position.y < 0.0):
		pedir_rescate()
	_rodar += vf * dt / modelo.radio
	_postura(dt)
	for p in _polvo:
		p.emitting = en_suelo and absf(vf) > 6.0
		p.initial_velocity_max = 1.5 + absf(vf) * 0.09 + patina() * 2.5
		p.spread = 25.0 + patina() * 30.0

## Caída por el acantilado: sigue en el aire hasta el agua mientras se resuelve la pregunta.
func _caer(dt: float) -> void:
	en_suelo = false
	position.x += vel.x * dt
	position.z += vel.y * dt
	vy = maxf(vy - 18.0 * dt, -24.0)
	position.y += vy * dt
	var h := circuito.altura(position.x, position.z)
	if position.y < h and h > 0.0:
		position.y = h
		vy = maxf(vy, -9.0)
	if position.y < 0.0:
		if not _mojado:
			_mojado = true
			al_agua.emit()
		vel *= exp(-3.5 * dt)
		# Flota a media altura y se balancea
		vy = lerpf(vy, (-0.85 + 0.15 * sin(Time.get_ticks_msec() * 0.003) - position.y) * 3.0, 1.0 - exp(-7.0 * dt))
	_postura(dt)
	for p in _polvo:
		p.emitting = false

func _situar() -> void:
	var nuevo := circuito.cercano(position.x, position.z, indice)
	var d := nuevo - indice
	if d > circuito.n / 2.0:
		d -= circuito.n
	elif d < -circuito.n / 2.0:
		d += circuito.n
	avance += d * circuito.largo / circuito.n
	indice = nuevo
	lateral = Vector2(position.x - circuito.pts[indice].x, position.z - circuito.pts[indice].z).dot(circuito.der[indice])

func _muros(antes: float) -> void:
	var lado := 1 if lateral > 0.0 else -1
	if circuito.con_rocas:
		var roca := circuito.tope(indice, lado) - 1.3
		if absf(lateral) > roca:
			var hacia := circuito.der[indice] * -lado
			position.x += hacia.x * (absf(lateral) - roca)
			position.z += hacia.y * (absf(lateral) - roca)
			lateral = lado * roca
			_rebote(hacia, 0.22)
	if not circuito.hay_muro(indice, lado):
		return
	var a := absf(lateral)
	var dentro := absf(antes) < Ajustes.DIST_MURO
	var limite := Ajustes.DIST_MURO - 1.35 if dentro else Ajustes.DIST_MURO + 1.35
	if (dentro and a > limite) or (not dentro and a < limite):
		var normal := circuito.der[indice] * (-lado if dentro else lado)
		var corr := absf(a - limite)
		position.x += normal.x * corr
		position.z += normal.y * corr
		lateral = lado * limite
		_rebote(normal, 0.25)

func _choques() -> void:
	for c in circuito.choques:
		if absf(position.x - c.x) <= 4.0 and absf(position.z - c.y) <= 4.0:
			_choca(c)

func _choca(c: Vector3) -> void:
	# El coche se aproxima con dos círculos, delante y detrás
	for s: float in [0.9, -0.9]:
		var f := adelante() * s
		var d := Vector2(position.x + f.x - c.x, position.z + f.y - c.y)
		var m := c.z + 0.95 - d.length()
		if m > 0.0:
			var nor := d.normalized() if d.length() > 0.01 else -adelante()
			position.x += nor.x * m
			position.z += nor.y * m
			_rebote(nor, 0.35)

const MASA := {"buggy": 0.85, "4x4": 1.0, "pickup": 1.2}
## Roce entre dos coches: se separan y se reparten el empujón. Devuelve la fuerza; no causa averías.
static func roce(a: Vehiculo, b: Vehiculo) -> float:
	var dx := a.position.x - b.position.x
	var dz := a.position.z - b.position.z
	if absf(dx) > 4.2 or absf(dz) > 4.2 or absf(a.position.y - b.position.y) > 1.5 or a.t_rescate > 0.0 or b.t_rescate > 0.0:
		return 0.0
	var hondo := 0.0
	var nor := Vector2.ZERO
	var fa := a.adelante() * 0.95
	var fb := b.adelante() * 0.95
	for s: float in [1.0, -1.0]:
		for q: float in [1.0, -1.0]:
			var d := Vector2(dx, dz) + fa * s - fb * q
			var m := 2.0 - d.length()
			if m > hondo:
				hondo = m
				nor = d.normalized() if d.length() > 0.01 else a.derecha()
	if hondo <= 0.0:
		return 0.0
	var pa: float = MASA[b.tipo] / (MASA[a.tipo] + MASA[b.tipo])
	a.position.x += nor.x * hondo * pa
	a.position.z += nor.y * hondo * pa
	b.position.x -= nor.x * hondo * (1.0 - pa)
	b.position.z -= nor.y * hondo * (1.0 - pa)
	var contra := -(a.vel - b.vel).dot(nor)
	if contra <= 0.0:
		return 0.0
	a.vel += nor * contra * 1.2 * pa
	b.vel -= nor * contra * 1.2 * (1.0 - pa)
	return contra

func _rebote(normal: Vector2, rebote: float) -> void:
	var contra := -vel.dot(normal)
	if contra <= 0.0:
		return
	vel += normal * contra * (1.0 + rebote)
	vel *= 0.985
	if contra > Ajustes.IMPACTO_MINIMO:
		impacto.emit(contra)
		if t_averia <= 0.0:
			danyo = minf(danyo + contra * Ajustes.DANYO_POR_IMPACTO * ficha.danyo, 100.0)
			if danyo >= 100.0:
				t_averia = Ajustes.AVERIA_DURACION
				t_turbo = 0.0
				averiado.emit()

func _vertical(dt: float) -> void:
	var h := circuito.altura(position.x, position.z)
	if en_suelo:
		var previsto := position.y + vy * dt - 9.0 * dt * dt
		if previsto > h + 0.10 and vel.length() > 12.0:
			en_suelo = false
			vy -= 18.0 * dt
			position.y = previsto
		else:
			vy = clampf((h - _y_suelo) / dt, -12.0, 9.0)
			position.y = h
	else:
		vy -= 18.0 * dt
		position.y += vy * dt
		if position.y <= h:
			position.y = h
			en_suelo = true
			if vy < -2.5:
				aterriza.emit(-vy)
			vy = 0.0
	_y_suelo = h

func _bidones(dt: float) -> void:
	for i in circuito.bidones.size():
		var b := circuito.bidones[i]
		if _espera_bidon[i] > 0.0:
			_espera_bidon[i] -= dt
			b.visible = _espera_bidon[i] <= 0.0
		elif bidones < Ajustes.TURBO_MAX_BIDONES and Vector2(b.position.x - position.x, b.position.z - position.z).length() < 2.6:
			bidones += 1
			_espera_bidon[i] = 12.0
			b.visible = false
			bidon_recogido.emit()

func _postura(dt: float) -> void:
	modelo.rotation = Vector3.ZERO
	var alturas := []
	var base := Basis(Vector3.UP, rumbo)
	for e in modelo.ejes:
		var p: Vector3 = position + base * e
		alturas.append(circuito.altura(p.x, p.z) if en_suelo else position.y - 0.12)
	var cab := atan2((alturas[0] + alturas[1] - alturas[2] - alturas[3]) * 0.5, modelo.ejes[2].z - modelo.ejes[0].z)
	var bal := atan2((alturas[1] + alturas[3] - alturas[0] - alturas[2]) * 0.5, 1.96)
	if not en_suelo:
		cab = clampf(vy * 0.025, -0.25, 0.2)
		bal = 0.0
	var k := 1.0 - exp(-11.0 * dt) if dt < 0.5 else 1.0
	rotation = Vector3(lerp_angle(rotation.x, cab, k), rumbo, lerp_angle(rotation.z, bal, k))
	# El chasis se inclina en las curvas
	var ch := modelo.chasis
	ch.rotation.z = lerpf(ch.rotation.z, _giro * clampf(rapidez() / 30.0, 0.0, 1.0) * 0.09, k)
	ch.position.y = lerpf(ch.position.y, modelo.radio + (0.0 if en_suelo else 0.12) + (sin(_rodar * 1.7) * 0.012 if absf(rapidez()) > 3.0 else 0.0), k)
	if modelo.piloto:
		modelo.piloto.girar(_giro)
	for i in 4:
		var w := modelo.ruedas[i]
		w.position.y = modelo.radio
		w.rotation = Vector3(0, -_giro * 0.42 if i < 2 else 0.0, 0)
		w.get_child(0).rotation.x = -_rodar
