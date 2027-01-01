class_name Ajustes
## Todos los valores que conviene retocar al probar el juego.
## Distancias en metros, tiempos en segundos y velocidades en m/s (x 3,6 = km/h).

# Carrera
## Circuito elegido. El número final cambia si se modifica un trazado: invalida los fantasmas antiguos
static var circuito := "es_pla_1"
## Paquete para teléfonos y tabletas, o «-- --movil» para probarlo en el ordenador
static var movil := OS.has_feature("movil") or "--movil" in OS.get_cmdline_user_args()
const VUELTAS := 3
const CONTROLES_POR_VUELTA := 5

# Vehículos: el buggy corre y gira, el 4x4 aguanta fuera del camino y la pickup resiste los golpes
#   vel: velocidad máxima; ac: aceleración; giro; hierba: máxima fuera del camino; danyo: golpes que recibe
const VEHICULOS := {
	"buggy": {"vel": 34.0, "ac": 13.0, "giro": 2.6, "hierba": 17.0, "danyo": 1.2, "barras": [4, 5, 2, 2]},
	"4x4": {"vel": 33.4, "ac": 13.0, "giro": 2.6, "hierba": 23.0, "danyo": 0.9, "barras": [3, 4, 5, 3]},
	"pickup": {"vel": 35.6, "ac": 11.6, "giro": 2.4, "hierba": 20.0, "danyo": 0.55, "barras": [5, 3, 3, 5]},
}
const VEL_MAX_AVERIA := 13.0
const VEL_MAX_TURBO := 45.0       # 162 km/h
const ACELERACION_TURBO := 24.0
const FRENADA := 26.0
const AGARRE_PISTA := 5.5
const AGARRE_HIERBA := 3.6
const GIRO_VEL := 19.0            # Más bajo: hay que frenar más en las curvas

# Ayudas y penalizaciones. Acertar la pregunta evita la penalización.
const TURBO_DURACION := 3.0
const TURBO_MAX_BIDONES := 3
const AVERIA_DURACION := 5.0
const RESCATE_DURACION := 5.0
const DANYO_POR_IMPACTO := 2.6    # Puntos de daño por cada m/s de choque
const IMPACTO_MINIMO := 4.0

# Preguntas
const CAMARA_LENTA := 0.12        # Ritmo del juego mientras hay una pregunta rápida
const SEGUNDOS_RAPIDA := 15.0     # Tiempo real para contestar
const INCIDENCIAS := [1.42, 2.36] # Vueltas recorridas en las que aparece un caso
const PUNTOS_INCIDENCIA := 30     # Dos incidencias + reto final = 100
const PUNTOS_FINAL := 40
## Hoja en internet (Google Sheets publicada como .xlsx). Vacío: usa el archivo contenidos.xlsx
const HOJA_EN_LINEA := ""

# Pista
const MEDIO_ANCHO := 6.0
const DIST_MURO := 9.5
const DIST_FUERA := 21.0          # A partir de aquí se considera salida de pista
