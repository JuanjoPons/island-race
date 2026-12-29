extends Node
## Textos en castellano y catalán. Para cambiar uno, edita la línea: [castellano, catalán].

signal cambiado
var idioma := 0

const T := {
	"lema": ["Compite. Aprende. Explora.", "Competeix. Aprèn. Explora."],
	"alias": ["Alias", "Àlies"],
	"alias_ayuda": ["Un apodo, no tu nombre real", "Un malnom, no el teu nom real"],
	"piloto": ["Piloto", "Pilot"],
	"vehiculo": ["Vehículo", "Vehicle"],
	"v_buggy": ["Buggy", "Buggy"],
	"v_4x4": ["4x4", "4x4"],
	"v_pickup": ["Pickup", "Pickup"],
	"f_vel": ["Velocidad", "Velocitat"],
	"f_ac": ["Aceleración", "Acceleració"],
	"f_campo": ["Campo", "Camp"],
	"f_golpes": ["Resistencia", "Resistència"],
	"siguiente": ["SIGUIENTE", "SEGÜENT"],
	"volver": ["Volver", "Tornar"],
	"materia": ["Materia", "Matèria"],
	"nivel": ["Nivel", "Nivell"],
	"n_bronce": ["Bronce", "Bronze"],
	"n_plata": ["Plata", "Plata"],
	"n_oro": ["Oro", "Or"],
	"sin_retos": ["Sin retos en este idioma", "Sense reptes en aquest idioma"],
	"filas_mal": ["Filas de la hoja con errores: %d", "Files del full amb errors: %d"],
	"revisar": ["REVISA LA HOJA", "REVISA EL FULL"],
	"fila": ["Fila %d", "Fila %d"],
	"e_materia": ["falta la materia", "falta la matèria"],
	"e_pregunta": ["falta la pregunta", "falta la pregunta"],
	"e_correcta": ["falta la respuesta correcta", "falta la resposta correcta"],
	"e_tipo": ["el tipo no existe", "el tipus no existeix"],
	"e_nivel": ["el nivel debe ser Bronce, Plata u Oro", "el nivell ha de ser Bronce, Plata u Oro"],
	"e_idioma": ["el idioma debe ser ES, CA o vacío", "l'idioma ha de ser ES, CA o buit"],
	"e_incorrecta": ["falta al menos una respuesta incorrecta", "falta almenys una resposta incorrecta"],
	"e_repetida": ["la correcta también está entre las incorrectas", "la correcta també és entre les incorrectes"],
	"e_larga": ["pregunta rápida de más de 90 caracteres", "pregunta ràpida de més de 90 caràcters"],
	"e_numero": ["la respuesta debe ser un número", "la resposta ha de ser un número"],
	"e_pasos": ["escribe de 3 a 5 pasos separados por ;", "escriu de 3 a 5 passes separades per ;"],
	"e_parejas": ["escribe de 2 a 4 parejas distintas: A = B; C = D", "escriu de 2 a 4 parelles diferents: A = B; C = D"],
	"u_turbo": ["PREGUNTA DE TURBO", "PREGUNTA DE TURBO"],
	"u_averia": ["AVERÍA: ACIERTA PARA REPARAR YA", "AVARIA: ENCERTA PER REPARAR JA"],
	"u_fuera": ["FUERA DE PISTA: ACIERTA PARA VOLVER YA", "FORA DE PISTA: ENCERTA PER TORNAR JA"],
	"u_incidencia": ["INCIDENCIA · El cronómetro está parado", "INCIDÈNCIA · El cronòmetre està aturat"],
	"u_final": ["RETO FINAL", "REPTE FINAL"],
	"ayuda_num": ["Pulsa el número o haz clic", "Prem el número o fes clic"],
	"ayuda_calculo": ["Escribe solo el número", "Escriu només el número"],
	"ayuda_orden": ["Pulsa los pasos en orden. Pulsa uno ya elegido para quitarlo", "Prem les passes en ordre. Prem-ne una de triada per llevar-la"],
	"ayuda_pareja": ["Elige a la izquierda y pulsa su pareja a la derecha", "Tria a l'esquerra i prem la seva parella a la dreta"],
	"comprobar": ["COMPROBAR", "COMPROVAR"],
	"bien": ["¡Correcto!", "Correcte!"],
	"respuesta": ["Respuesta:", "Resposta:"],
	"mal": ["No es correcto", "No és correcte"],
	"premio": ["¡Correcto! Turbo cargado", "Correcte! Turbo carregat"],
	"turbo_si": ["¡Turbo!", "Turbo!"],
	"turbo_no": ["Sin turbo esta vez", "Aquesta vegada, sense turbo"],
	"p_pista": ["PISTA", "PISTA"],
	"p_saber": ["APRENDIZAJE", "APRENENTATGE"],
	"repasa": ["Repasa lo que has fallado", "Repassa el que has fallat"],
	"rival": ["Rival", "Rival"],
	"r_mejor": ["Mi mejor carrera", "La meva millor cursa"],
	"r_ref": ["Marca de referencia", "Marca de referència"],
	"r_nadie": ["Solo contra el reloj", "Només contra el rellotge"],
	"sin_marca": ["Aún no tienes marca: correrás contra la referencia", "Encara no tens marca: correràs contra la referència"],
	"circuito": ["Es Pla · camino rural · 3 vueltas", "Es Pla · camí rural · 3 voltes"],
	"correr": ["CORRER", "CÓRRER"],
	"idioma": ["Català", "Castellano"],
	"controles": ["Flechas o WASD: conducir     Espacio: turbo\nAtraviesa los aros violetas para cargar el turbo\nR: volver a la pista     M: sonido     Esc: pausa", "Fletxes o WASD: conduir     Espai: turbo\nTravessa els cèrcols violetes per carregar el turbo\nR: tornar a la pista     M: so     Esc: pausa"],
	"vuelta": ["VUELTA", "VOLTA"],
	"tiempo": ["TIEMPO", "TEMPS"],
	"estado": ["VEHÍCULO", "VEHICLE"],
	"turbo": ["TURBO", "TURBO"],
	"ya": ["¡YA!", "JA!"],
	"bidon": ["Turbo cargado: pulsa Espacio y acierta", "Turbo carregat: prem Espai i encerta"],
	"averia": ["Avería: reparando", "Avaria: reparant"],
	"reparado": ["Vehículo reparado", "Vehicle reparat"],
	"fuera": ["Fuera de pista: volviendo", "Fora de pista: tornant"],
	"contrario": ["Vas en sentido contrario", "Vas en sentit contrari"],
	"ultima": ["Última vuelta", "Darrera volta"],
	"pausa": ["PAUSA", "PAUSA"],
	"seguir": ["Seguir", "Continuar"],
	"repetir": ["Repetir carrera", "Repetir la cursa"],
	"menu": ["Menú", "Menú"],
	"meta": ["META", "META"],
	"record": ["¡Nueva mejor marca!", "Nova millor marca!"],
	"tu_mejor": ["Tu mejor marca", "La teva millor marca"],
	"mejor_vuelta": ["Mejor vuelta", "Millor volta"],
	"contra": ["Diferencia con", "Diferència amb"],
	"cargando": ["Preparando la isla…", "Preparant l'illa…"],
	"referencia": ["Referencia", "Referència"],
}

func t(clave: String) -> String:
	return T[clave][idioma]

func cambiar() -> void:
	idioma = 1 - idioma
	cambiado.emit()

func tiempo(s: float) -> String:
	var ms := int(round(s * 1000.0))
	@warning_ignore("integer_division")
	return "%d:%02d,%03d" % [ms / 60000, (ms / 1000) % 60, ms % 1000]

func diferencia(s: float) -> String:
	return ("+" if s >= 0.0 else "−") + ("%.2f" % absf(s)).replace(".", ",") + " s"
