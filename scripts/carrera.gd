extends Node3D
## Dirige el juego: menú, cuenta atrás, carrera, pausa y meta.

enum { CARGA, MENU, CUENTA, CARRERA, PAUSA, FIN, INCIDENCIA }

## Archivo con la carrera de referencia del circuito elegido
static func referencia(vehiculo: String) -> String:
	return "res://datos/referencia_%s%s.fantasma" % ["" if Ajustes.circuito == "es_pla_1" else Ajustes.circuito.trim_suffix("_1") + "_", vehiculo]
static var _paso_inicial := 1      # Al cambiar de circuito o de gráficos se vuelve a la misma pantalla

var estado := CARGA
var circuito: Circuito
var coche := Vehiculo.new()
var fantasma := Fantasma.new()
var ui := Interfaz.new()
var sonido := Sonido.new()
var camara := Camera3D.new()
var de_pie: Avatar                 # El piloto fuera del coche: en el menú y en la meta
var _podio := 0.0                  # Segundos desde que se ve el resultado
var sol := DirectionalLight3D.new()

var tiempo := 0.0
var control := 0                   # Puntos de control superados
var grabacion := {}
var contenido := Contenido.new()
var registro := Registro.new()
var enlace := Enlace.new()
var _respuestas := []
var con_retos := true
var fallos := []                   # Retos fallados en esta carrera
var saber := 0
var _incidencia := 0
var _cola := []                    # Preguntas rápidas en espera: [uso]
var _final := {}
var mejor_vuelta := 0.0
var _inicio_vuelta := 0.0
var _cuenta := 0.0
var _previo := CUENTA
var _pos_cam := Vector3.ZERO
var _temblor := 0.0
var _contrario := 0.0
var _turbo_usado := false
var _reaccion := 0.0
var _premio := false
var piloto := 0.0                  # Mayor que 0: conduce el piloto automático (pruebas)
var _args := {}
var rivales: Array[Rival] = []
var coches: Array = []              # El jugador y los rivales en pista
var puesto := 0                    # Posición en la carrera; 0 en contrarreloj
var _t_rival := 0.0

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var p := a.trim_prefix("--").split("=")
		_args[p[0]] = p[1] if p.size() > 1 else "1"
	contenido.cargar(Contenido.ARCHIVO)
	ui.contenido = contenido
	ui.enlace = enlace
	ui.reto.contenido = contenido
	_cargar_opciones()
	if Ajustes.movil:
		calidad = "movil"
		get_window().content_scale_size = Vector2i(900, 480)
		_aligerar()
		ui.mandos.turbo.connect(_pedir_turbo)
		ui.mandos.rescate.connect(_pedir_rescate)
		ui.mandos.pausa.connect(_pausar)
	if _args.has("ligero"):
		calidad = "ligera"
	if _args.has("circuito"):
		Ajustes.circuito = _args.circuito
	match Ajustes.circuito:
		"tramontana_1": circuito = Tramontana.new()
		"barranc_1": circuito = Barranc.new()
		_: circuito = Circuito.new()
	Detalle.activo = calidad == "auto" or calidad == "alta"
	ui.modo_graficos(Detalle.activo)
	add_child(ui)
	add_child(sonido)
	add_child(enlace)
	enlace.carrera_enviada.connect(ui.envio)
	# Dos fotogramas para que se vea el aviso de carga
	await get_tree().process_frame
	await get_tree().process_frame
	_ambiente()
	circuito.generar()
	add_child(circuito)
	add_child(coche)
	coche.preparar(circuito)
	add_child(fantasma)
	camara.far = 1400.0
	camara.near = 0.2
	add_child(camara)
	ui.minimapa.preparar(circuito)
	ui.minimapa.coche = coche
	ui.minimapa.fantasma = fantasma
	ui.minimapa.carrera = self
	ui.reto.contestado.connect(_contestado)
	ui.reto.cerrado.connect(_cerrado)
	ui.aspecto.connect(_vestir)
	ui.correr.connect(iniciar)
	ui.repetir.connect(iniciar)
	ui.reanudar.connect(_reanudar)
	ui.ir_al_menu.connect(menu.bind(2))
	ui.opciones.connect(_guardar_opciones)
	coche.impacto.connect(func(f): sonido.golpe(f); _temblor = minf(f * 0.03, 0.4))
	coche.bidon_recogido.connect(func(): sonido.toca("recoge"); ui.aviso(Textos.t("bidon"), 2.0, Interfaz.VIOLETA))
	coche.averiado.connect(func(): sonido.toca("averia", -3.0); _preguntar("averia"))
	coche.aterriza.connect(func(f): sonido.toca("salto", clampf(-14.0 + f, -12.0, -2.0), randf_range(0.9, 1.1)))
	coche.turbo_encendido.connect(func(): sonido.toca("turbo", -2.0))
	ui.pulsado.connect(func(): sonido.toca("boton", -8.0))
	ui.cambiar_sonido.connect(_cambiar_sonido)
	ui.cambiar_graficos.connect(_cambiar_graficos)
	ui.cambiar_circuito.connect(_cambiar_circuito)
	coche.al_agua.connect(func(): sonido.toca("chapuzon", -1.0); _salpicar())
	coche.salpica.connect(func(): sonido.toca("chapuzon", -12.0, randf_range(1.15, 1.4)))
	coche.reparado.connect(func(): sonido.toca("taller", -5.0); ui.aviso(Textos.t("reparado"), 1.5, Color("9be36b")))
	coche.fuera_de_pista.connect(func(): _preguntar("fuera"))
	menu(_paso_inicial)
	_paso_inicial = 1
	_buscar_hoja()
	if _args.has("prueba"):
		_registrar_prueba()
	if _args.has("piloto"):
		piloto = float(_args.piloto)
		con_retos = false
		ui.vehiculo = _args.get("vehiculo", "buggy")
		coche.vestir(ui.vehiculo, ui.avatar)
		ui.rival = _args.get("rival", "ref")
		ui.modo = _args.get("modo", "crono")
		iniciar()

func _ambiente_detalle() -> void:
	var cielo := ShaderMaterial.new()
	cielo.shader = load("res://shaders/%s.gdshader" % circuito.luz.get("shader", "d_cielo"))
	cielo.set_shader_parameter("foto", Detalle.tex(circuito.luz.cielo))
	cielo.set_shader_parameter("giro", circuito.luz.giro)
	cielo.set_shader_parameter("fuerza", circuito.luz.fuerza)
	var am := Environment.new()
	am.background_mode = Environment.BG_SKY
	am.sky = Sky.new()
	am.sky.sky_material = cielo
	am.sky.radiance_size = Sky.RADIANCE_SIZE_128
	am.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	am.ambient_light_energy = circuito.luz.ambiente
	am.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	am.tonemap_mode = Environment.TONE_MAPPER_AGX
	am.tonemap_exposure = circuito.luz.exposicion
	am.fog_enabled = true
	am.fog_light_color = circuito.luz.niebla
	am.fog_density = circuito.luz.densidad
	am.fog_sun_scatter = 0.25
	am.fog_sky_affect = 0.0
	am.adjustment_enabled = true
	am.adjustment_contrast = 1.03
	am.adjustment_saturation = 1.08
	am.glow_enabled = true
	am.glow_intensity = 0.35
	am.glow_bloom = 0.02
	am.glow_hdr_threshold = 1.1
	var w := WorldEnvironment.new()
	w.environment = am
	add_child(w)
	sol.rotation_degrees = circuito.luz.sol
	sol.light_color = circuito.luz.color
	sol.light_energy = circuito.luz.energia
	sol.shadow_enabled = true
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sol.directional_shadow_max_distance = 95.0
	sol.directional_shadow_split_1 = 0.16
	sol.shadow_blur = 1.0
	sol.shadow_normal_bias = 1.6
	add_child(sol)

func _ambiente() -> void:
	if Detalle.activo:
		_ambiente_detalle()
		return
	var cielo := ProceduralSkyMaterial.new()
	cielo.sky_top_color = Color("2f7fc0")
	cielo.sky_horizon_color = Color("cfe3ea")
	cielo.ground_horizon_color = Color("bcd6de")
	cielo.ground_bottom_color = Color("5d7f8c")
	cielo.sky_curve = 0.12
	var am := Environment.new()
	am.background_mode = Environment.BG_SKY
	am.sky = Sky.new()
	am.sky.sky_material = cielo
	am.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	am.ambient_light_color = Color("b9cfe0")
	am.ambient_light_energy = 0.60
	am.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	am.fog_enabled = true
	am.fog_light_color = Color("c3d9e2")
	am.fog_density = 0.0011
	am.fog_sky_affect = 0.0
	var w := WorldEnvironment.new()
	w.environment = am
	add_child(w)
	sol.rotation_degrees = circuito.luz.sol_ligero
	sol.light_color = circuito.luz.color_ligero
	sol.light_energy = 0.95
	sol.shadow_enabled = not Ajustes.movil or escalon < 2
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sol.directional_shadow_max_distance = 75.0
	sol.shadow_blur = 0.8
	add_child(sol)

# --- Calidad de los gráficos -----------------------------------------------

## "auto": detallados, y pasa solo a ligeros si el equipo no puede; "alta" y "ligera": elegidos a mano
var calidad := "auto"
var _t_fps := -3.0                 # Los primeros segundos no cuentan: aún se prepara la escena
var _n_fps := 0
var _lento := false
var _reloj := 0

func _cambiar_graficos() -> void:
	calidad = "ligera" if Detalle.activo else "alta"
	_recargar()

func _cambiar_circuito(id: String) -> void:
	if id == Ajustes.circuito or estado != MENU:
		return
	Ajustes.circuito = id
	_recargar.call_deferred()

func _recargar() -> void:
	_paso_inicial = 2 if ui._paso2.visible else 1
	_guardar_opciones()
	Detalle.activo = calidad == "auto" or calidad == "alta"
	get_tree().reload_current_scene()

## Ajuste para teléfonos: 0 normal, 1 menos resolución, 2 sin sombras, 3 la mitad de rivales
static var escalon := 0
func _aligerar() -> void:
	var v := get_viewport()
	# Una pantalla de teléfono tiene más puntos de los que se aprecian en movimiento
	v.scaling_3d_scale = clampf((660.0 if escalon == 0 else 480.0) / maxf(get_window().size.y, 1.0), 0.3, 1.0)
	v.msaa_3d = Viewport.MSAA_2X if escalon < 2 else Viewport.MSAA_DISABLED
	sol.shadow_enabled = escalon < 2

func _medir_movil(dt: float) -> void:
	if estado != CARRERA or dt > 1.0:
		_t_fps = -2.0
		_n_fps = 0
		return
	_t_fps += dt
	if _t_fps <= 0.0:
		return
	_n_fps += 1
	if _t_fps >= 4.0:
		if _n_fps / _t_fps < 27.0 and escalon < 3:
			escalon += 1
			_aligerar()
			_guardar_opciones()
			_t_fps = -1.0
		else:
			_t_fps = 0.0
		_n_fps = 0

## Mide la fluidez en el navegador por tramos de 5 s; por debajo de 24 imágenes por segundo, aligera al volver al menú
func _medir() -> void:
	var ahora := Time.get_ticks_usec()
	var dt := (ahora - _reloj) / 1e6
	_reloj = ahora
	if Ajustes.movil:
		_medir_movil(dt)
		return
	# Un hueco de varios segundos es una pestaña oculta, no lentitud
	if calidad != "auto" or not OS.has_feature("web") or estado == CARGA or dt > 3.0:
		return
	_t_fps += dt
	if _t_fps <= 0.0:
		return
	_n_fps += 1
	if _t_fps >= 5.0:
		if _n_fps / _t_fps < 24.0:
			_lento = true
		_t_fps = 0.0
		_n_fps = 0
	if _lento and estado == MENU:
		calidad = "auto_ligera"
		_recargar.call_deferred()

# --- Piloto fuera del coche -------------------------------------------------

const RITMO_RIVALES := 0.78
const JUNTO := Vector3(-1.8, 0, -1.9)

func _vestir() -> void:
	var otro := de_pie != null and de_pie.id != ui.avatar
	coche.vestir(ui.vehiculo, ui.avatar)
	if estado == MENU:
		_bajar("saludar" if otro or de_pie == null else "", "sonrisa")

## Saca al piloto y lo deja de pie junto al coche, mirando a la cámara.
func _bajar(gesto: String, cara: String) -> void:
	if de_pie == null or de_pie.id != ui.avatar:
		if de_pie:
			de_pie.queue_free()
		de_pie = Avatar.new(ui.avatar)
		add_child(de_pie)
	var b := Basis(Vector3.UP, coche.rumbo)
	var p := coche.position + b * JUNTO
	p.y = circuito.altura(p.x, p.z)
	de_pie.position = p
	de_pie.rotation.y = coche.rumbo - 0.35
	coche.modelo.piloto.visible = false
	if gesto != "":
		de_pie.animar(gesto, cara)

func _subir() -> void:
	_podio = 0.0
	if de_pie:
		de_pie.queue_free()
		de_pie = null
	coche.modelo.piloto.visible = true

# --- Estados ---------------------------------------------------------------

func menu(paso := 1) -> void:
	get_tree().paused = false
	estado = MENU
	_retirar()
	coche.a_la_salida()
	coche.bloqueado = true
	fantasma.visible = false
	_subir()
	ui.reto.cancelar()
	ui.cuenta("")
	ui.menu(paso)

func _alias() -> String:
	var a := ui.alias.text.strip_edges()
	return a if a != "" else "invitado"

func iniciar() -> void:
	_guardar_opciones()
	_subir()
	get_viewport().gui_release_focus()
	grabacion = Fantasma.nuevo(_alias(), ui.vehiculo, ui.avatar)
	var rival := {}
	var sin_marca := false
	if ui.modo == "carrera":
		pass
	elif ui.rival == "mejor":
		rival = Fantasma.leer(Fantasma.ruta(_alias(), ui.vehiculo))
		sin_marca = rival.is_empty()
	if ui.modo == "crono" and (ui.rival == "ref" or sin_marca):
		rival = Fantasma.leer(referencia(ui.vehiculo))
	var sin_companero := false
	if ui.modo == "crono" and ui.rival == "companero":
		rival = ui.companero
		sin_companero = rival.is_empty()
		if sin_companero:
			rival = Fantasma.leer(referencia(ui.vehiculo))
	fantasma.cargar(rival)
	_respuestas.clear()
	ui.reto.cancelar()
	contenido.empezar()
	fallos.clear()
	_cola.clear()
	saber = 0
	_incidencia = 0
	_reaccion = 0.0
	_premio = false
	_final = {}
	tiempo = 0.0
	control = 0
	mejor_vuelta = 1e9
	_inicio_vuelta = 0.0
	_cuenta = 3.6
	_contrario = 0.0
	if ui.modo == "carrera":
		_parrilla()
	else:
		_retirar()
		coche.a_la_salida()
	coche.bloqueado = true
	estado = CUENTA
	ui.hud(puesto > 0)
	if sin_companero:
		ui.aviso(Textos.t("c_descarga"), 3.4, Interfaz.ARENA)
	if sin_marca:
		ui.aviso(Textos.t("sin_marca"), 3.4, Interfaz.ARENA)
	_camara(10.0)

# --- Rivales ---------------------------------------------------------------

## Los otros siete pilotos. Se crean la primera vez y cambian si el jugador elige a otro.
func _parrilla() -> void:
	var quienes := Avatar.IDS.filter(func(a): return a != ui.avatar)
	if Ajustes.movil and escalon >= 3:
		quienes = [quienes[0], quienes[2], quienes[4], quienes[6]]
	for r in rivales.duplicate():
		if not r.avatar in quienes:
			rivales.erase(r)
			r.queue_free()
	for a in quienes:
		if rivales.any(func(r): return r.avatar == a):
			continue
		var r := Rival.new()
		r.avatar = a
		r.tipo = ModeloVehiculo.IDS[Avatar.IDS.find(a) % 3]
		add_child(r)
		r.preparar(circuito)
		rivales.append(r)
	rivales.sort_custom(func(a, b): return Avatar.IDS.find(a.avatar) < Avatar.IDS.find(b.avatar))
	rivales.shuffle()
	for i in rivales.size():
		rivales[i].empezar(i, randi(), 0.12 - 0.045 * i * 6.0 / (rivales.size() - 1))
	coche.a_la_salida(rivales.size())
	coches = [coche] + rivales
	puesto = coches.size()

func _retirar() -> void:
	for r in rivales:
		r.visible = false
		r.bloqueado = true
	coches = []
	puesto = 0

func _mover_rivales(dt: float) -> void:
	if coches.is_empty():
		return
	var total := circuito.largo * Ajustes.VUELTAS
	for r in rivales:
		r.conducir(dt, coches, r.avance - coche.avance, RITMO_RIVALES)
		if r.llegada <= 0.0 and r.avance >= total:
			r.llegada = tiempo + _t_rival
	for i in coches.size():
		for k in range(i + 1, coches.size()):
			var f := Vehiculo.roce(coches[i], coches[k])
			if i == 0 and f > 2.5:
				sonido.golpe(f)
				_temblor = maxf(_temblor, minf(f * 0.02, 0.25))
	if estado == CARRERA:
		puesto = 1
		for r in rivales:
			if r.avance > coche.avance:
				puesto += 1

## Distancia y velocidad del rival más próximo, para oír su motor
func _mas_cerca() -> Array:
	var r0: Rival = null
	var d0 := 60.0
	if not coches.is_empty():
		for r in rivales:
			var d := r.position.distance_to(coche.position)
			if d < d0:
				d0 = d
				r0 = r
	return [] if r0 == null else [d0, absf(r0.rapidez())]

## Nombre y tiempo de cada uno. A los que siguen en pista se les calcula el que falta.
func _orden_final() -> Array:
	if coches.is_empty():
		return []
	var total := circuito.largo * Ajustes.VUELTAS
	var l := [{"nombre": _alias(), "tiempo": tiempo, "yo": true}]
	for r in rivales:
		var t := r.llegada
		if t <= 0.0:
			t = tiempo + maxf(total - r.avance, 1.0) / maxf(r.avance / maxf(tiempo, 1.0), 8.0)
		l.append({"nombre": Avatar.FICHAS[r.avatar][0], "tiempo": t, "yo": false})
	l.sort_custom(func(a, b): return a.tiempo < b.tiempo)
	return l

func _reanudar() -> void:
	estado = _previo
	ui.reto.visible = ui.reto.activo
	ui.cerrar_panel()

func _pausar() -> void:
	if estado == CARRERA or estado == CUENTA:
		_previo = estado
		estado = PAUSA
		ui.reto.visible = false
		ui.mandos.soltar()
		ui.pausa()
	elif estado == PAUSA:
		_reanudar()

func _pedir_turbo() -> void:
	if estado == CARRERA and not ui.reto.activo and coche.bidones > 0 and coche.t_turbo <= 0.0 and coche.t_averia <= 0.0 and coche.t_rescate <= 0.0:
		_turbo_usado = true
		_preguntar("turbo")

func _pedir_rescate() -> void:
	if estado == CARRERA and not ui.reto.activo:
		coche.pedir_rescate()

func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo):
		return
	match e.physical_keycode:
		KEY_ESCAPE, KEY_P:
			_pausar()
		KEY_SPACE:
			_pedir_turbo()
		KEY_R:
			_pedir_rescate()
		KEY_M:
			_cambiar_sonido()

func _cambiar_sonido() -> void:
	sonido.cambiar_modo()
	ui.modo_sonido(sonido.modo)
	_guardar_opciones()

func _tecla(teclas: Array) -> float:
	for t in teclas:
		if Input.is_physical_key_pressed(t):
			return 1.0
	return 0.0

func _physics_process(dt: float) -> void:
	var gas := 0.0
	if ui.reto.activo and ui.reto.rapido and not ui.reto._resuelto:
		dt *= Ajustes.CAMARA_LENTA
	match estado:
		CUENTA:
			var antes := ceili(_cuenta)
			_cuenta -= dt
			if ceili(_cuenta) != antes and _cuenta > 0.0:
				sonido.toca("semaforo")
			ui.cuenta(str(ceili(_cuenta)) if _cuenta <= 3.0 else "")
			coche.paso(dt, 0, 0, 0)
			for r in rivales:
				if r.visible:
					r.paso(dt, 0, 0, 0)
			fantasma.mostrar(0.0)
			if _cuenta <= 0.0:
				estado = CARRERA
				coche.bloqueado = false
				for r in rivales:
					r.bloqueado = false
				sonido.toca("salida")
				ui.cuenta(Textos.t("ya"))
		CARRERA:
			gas = _tecla([KEY_UP, KEY_W])
			var freno := _tecla([KEY_DOWN, KEY_S])
			var giro := _tecla([KEY_RIGHT, KEY_D]) - _tecla([KEY_LEFT, KEY_A])
			if Ajustes.movil:
				gas = maxf(gas, ui.mandos.gas)
				freno = maxf(freno, ui.mandos.freno)
				giro = clampf(giro + ui.mandos.giro, -1.0, 1.0)
			if piloto > 0.0:
				var o := Piloto.decidir(coche, circuito, piloto)
				gas = o[0]
				freno = o[1]
				giro = o[2]
				if _args.has("turbo") and absf(circuito.curva[(coche.indice + 15) % circuito.n]) < 0.006:
					coche.usar_turbo()
			coche.paso(dt, gas, freno, giro)
			if int(tiempo * Fantasma.HZ + 1e-4) >= grabacion.marcas.size() / 6:
				Fantasma.anotar(grabacion, coche)
			fantasma.mostrar(tiempo)
			tiempo += dt
			_mover_rivales(dt)
			_progreso()
			_incidencias()
			_sentido(dt)
			_rafaga()
			# Recuerda la tecla hasta que se use el turbo por primera vez
			if coche.bidones > 0 and not _turbo_usado and coche.t_turbo <= 0.0 and coche.t_averia <= 0.0 and coche.t_rescate <= 0.0 and ui.libre() and not ui.reto.activo:
				ui.aviso(Textos.t("bidon"), 0.4, Interfaz.VIOLETA)
			if tiempo > 0.9:
				ui.cuenta("")
		INCIDENCIA:
			if _reaccion > 0.0:
				ui.cuenta(str(ceili(_reaccion * 2.0)))
				_reaccion -= dt
				if _reaccion <= 0.0:
					estado = CARRERA
					ui.cuenta("")
		FIN:
			# El coche sigue solo hasta detenerse
			var o := Piloto.decidir(coche, circuito, 0.5)
			coche.paso(dt, 0.0, 0.25 if _podio <= 0.0 else 1.0, o[2])
			_t_rival += dt
			_mover_rivales(dt)
			if _podio > 0.0 and de_pie == null:
				_podio += dt
				if absf(coche.rapidez()) < 0.6 or _podio > 5.0:
					coche.bloqueado = true
					var bien: bool = puesto <= 3 if puesto > 0 else (_final.record or _final.rival == "" or _final.dif < 0.0)
					_retirar()
					_bajar("celebrar" if bien else "pulgar_arriba", "alegria" if bien else "sonrisa")
	if estado != CARGA and estado != MENU:
		ui.pintar(clampi(floori(coche.avance / circuito.largo) + 1, 1, Ajustes.VUELTAS), tiempo, coche)
		ui.posicion(puesto, coches.size())
	if Ajustes.movil:
		ui.mandos.visible = (estado == CARRERA or estado == CUENTA) and not (ui.reto.activo and not ui.reto.rapido)
	sonido.cercano(get_physics_process_delta_time(), _mas_cerca(), estado == CARRERA or estado == CUENTA)
	var leyendo: bool = ui.reto.activo or estado == PAUSA or estado == INCIDENCIA
	sonido.mezclar(get_physics_process_delta_time(), coche, 1.0 if coche.t_turbo > 0.0 else gas, estado == CARRERA or estado == CUENTA or estado == FIN,
		"musica_menu" if estado == MENU else ("" if estado == CARGA else "musica_carrera"), 0.0 if leyendo else 1.0)

func _progreso() -> void:
	var meta := (control + 1) * circuito.largo / Ajustes.CONTROLES_POR_VUELTA
	if coche.avance < meta:
		return
	control += 1
	grabacion.parciales.append(tiempo)
	if fantasma.datos.has("parciales") and fantasma.datos.parciales.size() >= control:
		ui.diferencia(tiempo - fantasma.datos.parciales[control - 1], _nombre_rival())
	sonido.toca("control", -9.0)
	if control % Ajustes.CONTROLES_POR_VUELTA == 0:
		mejor_vuelta = minf(mejor_vuelta, tiempo - _inicio_vuelta)
		_inicio_vuelta = tiempo
		if control == Ajustes.CONTROLES_POR_VUELTA * Ajustes.VUELTAS:
			_meta()
		elif control == Ajustes.CONTROLES_POR_VUELTA * (Ajustes.VUELTAS - 1):
			ui.aviso(Textos.t("ultima"), 2.5, Interfaz.NARANJA)

func _nombre_rival() -> String:
	if fantasma.datos.is_empty():
		return ""
	return Textos.t("referencia") if fantasma.datos.alias == "referencia" else str(fantasma.datos.alias)

func _meta() -> void:
	estado = FIN
	_t_rival = 0.0
	sonido.toca("meta", -4.0)
	sonido.toca("publico", -3.0)
	_cola.clear()
	ui.reto.cancelar()
	fantasma.visible = false
	grabacion.tiempo = tiempo
	var ruta := Fantasma.ruta(_alias(), ui.vehiculo)
	var previa := Fantasma.leer(ruta)
	var record: bool = previa.is_empty() or tiempo < previa.tiempo
	if _args.has("grabar"):
		grabacion.alias = "referencia"
		Fantasma.guardar(grabacion, _args.grabar)
	elif record:
		Fantasma.guardar(grabacion, ruta)
	var dif := 0.0
	if not fantasma.datos.is_empty():
		dif = tiempo - fantasma.datos.tiempo
	if _args.has("prueba"):
		print("META %.2f s, mejor vuelta %.2f, parciales %s" % [tiempo, mejor_vuelta, grabacion.parciales])
	_final = {"tiempo": tiempo, "vuelta": mejor_vuelta, "marca": tiempo if record else float(previa.tiempo),
		"record": record and not previa.is_empty(), "dif": dif, "rival": _nombre_rival(), "pista": _puntos_pista(), "puesto": puesto, "orden": _orden_final()}
	var r := _sacar(["ordenar", "relacionar", "calculo"])
	if r.is_empty():
		_mostrar_resultado()
	else:
		ui.reto.abrir(r, "final")

func _mostrar_resultado() -> void:
	registro.guardar()
	var enviar := _preparar_envio()
	_final.saber = saber if con_retos and not contenido.materias().is_empty() else -1
	_final.fallos = fallos
	ui.resultado(_final)
	_podio = 0.01
	if enviar:
		enlace.enviar(_carrera_actual())

func _preparar_envio() -> bool:
	if not enlace.activo() or piloto > 0.0:
		return false
	_final.id = "%s-%08x" % [str(int(Time.get_unix_time_from_system())), randi()]
	return ui.codigo() != ""

func _carrera_actual() -> Dictionary:
	return {"clase": ui.codigo(), "alias": _alias(), "avatar": ui.avatar, "vehiculo": ui.vehiculo, "nivel": ui.nivel, "materia": ui.materia,
		"circuito": Ajustes.circuito, "tiempo": snappedf(tiempo, 0.001), "vuelta": snappedf(mejor_vuelta, 0.001), "pista": _final.pista, "saber": _final.saber, "puesto": puesto, "dispositivo": "móvil" if Ajustes.movil else "ordenador",
		"id": _final.id, "parciales": Array(grabacion.parciales).map(func(x): return snappedf(x, 0.001)), "fantasma": Fantasma.empaquetar(grabacion.marcas),
		"respuestas": _respuestas.map(func(f): return {"id": f.id, "materia": f.materia, "area": f.area, "nivel": f.nivel, "tipo": f.tipo, "uso": f.uso,
			"pregunta": f.pregunta, "acierto": f.acierto, "segundos": f.segundos})}

## 100 puntos por igualar la marca de referencia; cada 1 % más lento resta uno, con un mínimo de 20.
func _puntos_pista() -> int:
	var ref := Fantasma.leer(referencia(ui.vehiculo))
	if ref.is_empty():
		return 100
	return clampi(roundi(100.0 - (tiempo / float(ref.tiempo) - 1.0) * 100.0), 20, 100)

# --- Preguntas -------------------------------------------------------------

func _sacar(tipos: Array) -> Dictionary:
	if not con_retos:
		return {}
	return contenido.sacar(ui.materia, ui.nivel, tipos, registro.fallados(_alias()))

## Abre una pregunta rápida. Si ya hay una a la vista, espera su turno.
func _preguntar(uso: String) -> void:
	if ui.reto.activo:
		if not uso in _cola:
			_cola.append(uso)
		return
	var r := _sacar(["rapida"])
	if r.is_empty():
		# Sin retos: el turbo es directo y las penalizaciones, fijas
		if uso == "turbo":
			coche.usar_turbo()
		else:
			_penalizar(uso)
		return
	sonido.toca("pregunta", -8.0)
	ui.reto.abrir(r, uso)

func _penalizar(uso: String) -> void:
	if uso == "averia":
		coche.t_averia = Ajustes.AVERIA_DURACION
		ui.aviso(Textos.t("averia"), Ajustes.AVERIA_DURACION, Color("ff9a7a"))
	else:
		coche.t_rescate = Ajustes.RESCATE_DURACION
		ui.aviso(Textos.t("agua" if coche._cae else "fuera"), Ajustes.RESCATE_DURACION, Color("ff9a7a"))

func _incidencias() -> void:
	if _incidencia >= Ajustes.INCIDENCIAS.size() or ui.reto.activo or coche.t_rescate > 0.0 or not coche.en_suelo:
		return
	if coche.avance < Ajustes.INCIDENCIAS[_incidencia] * circuito.largo:
		return
	_incidencia += 1
	var r := _sacar(["decision", "calculo"])
	if not r.is_empty():
		estado = INCIDENCIA
		sonido.toca("pregunta", -8.0)
		ui.reto.abrir(r, "incidencia")

func _contestado(r: Dictionary, uso: String, acierto: bool, segundos: float) -> void:
	_respuestas.append(registro.anotar(_alias(), r, uso, acierto, segundos))
	if not acierto:
		if not fallos.any(func(x): return x.id == r.id):
			fallos.append(r)
	sonido.toca("acierto" if acierto else "fallo", -5.0 if acierto else -7.0)
	match uso:
		"turbo":
			if acierto:
				coche.usar_turbo()
				ui.aviso(Textos.t("turbo_si"), 1.2, Interfaz.VIOLETA)
			else:
				coche.bidones = maxi(coche.bidones - 1, 0)
				ui.aviso(Textos.t("turbo_no"), 1.6, Color("ff9a7a"))
		"averia":
			if acierto:
				coche.t_averia = 0.01
			else:
				_penalizar(uso)
		"fuera":
			if acierto:
				coche.t_rescate = 0.01
			else:
				_penalizar(uso)
		"incidencia":
			if acierto:
				saber += Ajustes.PUNTOS_INCIDENCIA
				coche.bidones = mini(coche.bidones + 1, Ajustes.TURBO_MAX_BIDONES)
				_premio = true
		"final":
			if acierto:
				saber += Ajustes.PUNTOS_FINAL

func _cerrado(uso: String) -> void:
	match uso:
		"final":
			_mostrar_resultado()
		"incidencia":
			# Cuenta atrás corta para volver a coger el volante
			_reaccion = 1.5
			if _premio:
				ui.aviso(Textos.t("premio"), 3.0, Color("9be36b"))
			_premio = false
		_:
			if not _cola.is_empty() and estado == CARRERA:
				var u: String = _cola.pop_front()
				if (u == "averia" and coche.t_averia > 0.0) or (u == "fuera" and coche.t_rescate > 0.0):
					_preguntar(u)

## En la web, conexion.txt puede cambiarse sin volver a exportar el juego.
func _buscar_conexion(base: String) -> void:
	var h := HTTPRequest.new()
	h.timeout = 10.0
	add_child(h)
	h.request_completed.connect(func(res: int, codigo: int, _c: PackedStringArray, datos: PackedByteArray):
		h.queue_free()
		if res == HTTPRequest.RESULT_SUCCESS and codigo == 200:
			enlace.usar(datos.get_string_from_utf8())
			if estado == MENU:
				ui.buscar_marcas()
				ui.revisar_clase())
	h.request(base + "conexion.txt?t=" + str(int(Time.get_unix_time_from_system())))

## Si hay una hoja en línea o un contenidos.xlsx junto a la web, sustituye a la incluida en el juego.
func _buscar_hoja() -> void:
	var url := Ajustes.HOJA_EN_LINEA
	if url == "" and OS.has_feature("web"):
		var base = JavaScriptBridge.eval("new URL('.', window.location.href).href", true)
		_buscar_conexion(str(base))
		url = str(base) + "contenidos.xlsx?t=" + str(int(Time.get_unix_time_from_system()))
	if url == "":
		return
	var h := HTTPRequest.new()
	h.timeout = 10.0
	add_child(h)
	h.request_completed.connect(func(res: int, codigo: int, _c: PackedStringArray, datos: PackedByteArray):
		h.queue_free()
		if res != HTTPRequest.RESULT_SUCCESS or codigo != 200 or estado != MENU:
			return
		var f := FileAccess.open("user://contenidos.xlsx", FileAccess.WRITE)
		f.store_buffer(datos)
		f.close()
		if contenido.cargar("user://contenidos.xlsx"):
			ui.poner_materias())
	h.request(url)

var _en_rafaga := false
## Avisa al entrar en una zona de viento y dice hacia dónde empuja.
func _rafaga() -> void:
	if not circuito.ventoso:
		return
	var w := circuito.viento(coche.indice)
	if w.length() < 1.0:
		_en_rafaga = false
	elif not _en_rafaga and ui.libre() and not ui.reto.activo:
		_en_rafaga = true
		var frente := w.dot(coche.adelante())
		var lado := w.dot(coche.derecha())
		var clave := "v_derecha" if lado > 0.0 else "v_izquierda"
		if absf(frente) > absf(lado) * 1.3:
			clave = "v_cola" if frente > 0.0 else "v_cara"
		ui.aviso(Textos.t(clave), 1.8, Color("bfe9ff"))

## Columna de agua al caer al mar
func _salpicar() -> void:
	var p := CPUParticles3D.new()
	p.amount = 70
	p.lifetime = 1.6
	p.one_shot = true
	p.explosiveness = 0.92
	p.direction = Vector3.UP
	p.spread = 32.0
	p.initial_velocity_min = 5.0
	p.initial_velocity_max = 13.0
	p.gravity = Vector3(0, -12, 0)
	p.scale_amount_min = 0.7
	p.scale_amount_max = 2.0
	var q := QuadMesh.new()
	q.size = Vector2(1.5, 1.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.albedo_texture = Vehiculo._nube()
	q.material = m
	p.mesh = q
	var g := Gradient.new()
	g.set_color(0, Color(0.93, 0.98, 1.0, 0.8))
	g.set_color(1, Color(0.85, 0.95, 1.0, 0.0))
	p.color_ramp = g
	p.position = Vector3(coche.position.x, 0.2, coche.position.z)
	p.finished.connect(p.queue_free)
	add_child(p)
	p.emitting = true

func _sentido(dt: float) -> void:
	if coche.rapidez() > 4.0 and coche.adelante().dot(circuito.tan[coche.indice]) < -0.4:
		_contrario += dt
		if _contrario > 0.8:
			ui.aviso(Textos.t("contrario"), 0.3, Color("ff9a7a"))
	else:
		_contrario = 0.0

# --- Cámara ----------------------------------------------------------------

func _process(dt: float) -> void:
	_medir()
	# Teléfono en vertical: la carrera espera
	if Ajustes.movil and estado == CARRERA and get_window().size.x < get_window().size.y:
		_pausar()
	if estado == CARGA:
		return
	if estado == MENU:
		_camara_fija(6.6, 0.25)
	elif estado == FIN and de_pie:
		_camara_fija(5.6, 0.12)
	elif estado != PAUSA and estado != INCIDENCIA:
		camara.h_offset = 0.0
		_camara(dt)
	for b in circuito.bidones:
		b.get_node("Rayo").rotation.y += dt * 2.6
	circuito.animar(dt, camara, coche.indice)

## De frente al coche y al piloto, con un vaivén lento. Los deja a la derecha del panel.
func _camara_fija(lejos: float, vaiven: float) -> void:
	var g := coche.rumbo + PI + 0.42 + sin(Time.get_ticks_msec() * 0.00035) * vaiven
	var c := coche.position + Basis(Vector3.UP, coche.rumbo) * Vector3(-0.85, 0, -1.2)
	var p := c + Vector3(sin(g) * lejos, 1.55, cos(g) * lejos)
	p.y = maxf(p.y, circuito.altura(p.x, p.z) + 0.8)
	camara.fov = 42.0
	camara.position = p
	camara.h_offset = 0.0
	camara.look_at(c + Vector3(0, 0.95, 0))
	camara.h_offset = (-1.5 if not Ajustes.movil else -1.9) * lejos / 6.6

func _camara(dt: float) -> void:
	var v := coche.rapidez()
	var f := coche.adelante()
	if coche.vel.length() > 6.0 and v > 0.0:
		f = (f * 1.4 + coche.vel.normalized()).normalized()
	var atras := 6.4 + clampf(v, 0, 45) * 0.035
	var meta := coche.position + Vector3(-f.x * atras, 2.75, -f.y * atras)
	if dt > 1.0 or _pos_cam.distance_to(meta) > 25.0:
		_pos_cam = meta
	_pos_cam = _pos_cam.lerp(meta, 1.0 - exp(-dt * 9.0))
	var suelo := maxf(circuito.altura(_pos_cam.x, _pos_cam.z), 0.4) + 1.1
	_pos_cam.y = maxf(_pos_cam.y, suelo)
	_temblor = move_toward(_temblor, 0.0, dt * 0.9)
	camara.position = _pos_cam + Vector3(randf() - 0.5, randf() - 0.5, 0) * _temblor
	camara.look_at(coche.position + Vector3(f.x * 5.0, 1.25, f.y * 5.0))
	camara.fov = lerpf(camara.fov, 62.0 + clampf(v, 0, 45) * 0.32 + (7.0 if coche.t_turbo > 0.0 else 0.0), 1.0 - exp(-dt * 5.0))

# --- Pruebas ---------------------------------------------------------------

## Con «-- --prueba» escribe en la consola lo que pasa en la carrera.
func _registrar_prueba() -> void:
	print("circuito %.0f m, %d choques" % [circuito.largo, circuito.choques.size()])
	coche.impacto.connect(func(f): print("%.1f s impacto %.1f en %.3f lateral %.1f" % [tiempo, f, float(coche.indice) / circuito.n, coche.lateral]))
	coche.fuera_de_pista.connect(func(): print("%.1f s fuera en %.3f" % [tiempo, float(coche.indice) / circuito.n]))
	coche.averiado.connect(func(): print("%.1f s averia" % tiempo))
	coche.bidon_recogido.connect(func(): print("%.1f s bidon" % tiempo))

# --- Preferencias ----------------------------------------------------------

func _cargar_opciones() -> void:
	var c := ConfigFile.new()
	if c.load("user://opciones.cfg") == OK:
		Textos.idioma = c.get_value("juego", "idioma", 0)
		ui.alias.text = c.get_value("juego", "alias", "")
		ui.clase.text = c.get_value("juego", "clase", "")
		ui.rival = c.get_value("juego", "rival", "mejor")
		ui.modo = "crono" if c.get_value("juego", "modo", "carrera") == "crono" else "carrera"
		ui.materia = c.get_value("juego", "materia", "")
		ui.avatar = Avatar.actual(c.get_value("juego", "avatar", "nora"))
		var v: String = c.get_value("juego", "vehiculo", "buggy")
		ui.vehiculo = v if v in ModeloVehiculo.IDS else "buggy"
		var ni: String = c.get_value("juego", "nivel", "bronce")
		ui.nivel = ni if ni in Contenido.NIVELES else "bronce"
		var ci: String = c.get_value("juego", "circuito", "es_pla_1")
		Ajustes.circuito = ci if ci in Circuito.IDS else "es_pla_1"
		calidad = c.get_value("juego", "calidad", "auto")
		escalon = clampi(c.get_value("juego", "escalon", 0), 0, 3)
		sonido.modo = clampi(c.get_value("juego", "sonido_modo", 0), 0, 2)
		ui.modo_sonido(sonido.modo)

func _guardar_opciones() -> void:
	var c := ConfigFile.new()
	c.set_value("juego", "idioma", Textos.idioma)
	c.set_value("juego", "alias", ui.alias.text)
	c.set_value("juego", "clase", ui.clase.text)
	c.set_value("juego", "rival", ui.rival)
	c.set_value("juego", "modo", ui.modo)
	c.set_value("juego", "escalon", escalon)
	c.set_value("juego", "materia", ui.materia)
	c.set_value("juego", "avatar", ui.avatar)
	c.set_value("juego", "vehiculo", ui.vehiculo)
	c.set_value("juego", "nivel", ui.nivel)
	c.set_value("juego", "circuito", Ajustes.circuito)
	c.set_value("juego", "calidad", calidad)
	c.set_value("juego", "sonido_modo", sonido.modo)
	c.save("user://opciones.cfg")
