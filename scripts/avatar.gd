class_name Avatar
extends Node3D
## Pilotos inspirados en Menorca. El origen es el asiento; miran hacia -Z.

const IDS := ["cavall", "vaca", "sargantana", "tortuga", "milana", "caixer", "pagesa", "foner"]
const NOMBRES := {
	"cavall": ["Caballo menorquín", "Cavall menorquí"],
	"vaca": ["Vaca frisona", "Vaca frisona"],
	"sargantana": ["Lagartija balear", "Sargantana balear"],
	"tortuga": ["Tortuga mediterránea", "Tortuga mediterrània"],
	"milana": ["Milano real", "Milana reial"],
	"caixer": ["Caixer", "Caixer"],
	"pagesa": ["Payesa", "Pagesa"],
	"foner": ["Hondero balear", "Foner balear"],
}

var cabeza := Node3D.new()
var _b := ConstructorMalla.new()     # Cuerpo
var _c := ConstructorMalla.new()     # Cabeza
const NEGRO := Color("1d1b1c")
const BLANCO := Color("f5f1e8")

func _init(id := "cavall", fantasma: Material = null) -> void:
	cabeza.position = Vector3(0, 0.98, 0.0)
	if Detalle.activo:
		var d := Detalle.piloto(id if id in IDS else "cavall")
		for par in [[self, d.cuerpo], [cabeza, d.cabeza]]:
			var mi := MeshInstance3D.new()
			mi.mesh = par[1]
			mi.material_override = fantasma
			if fantasma:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			par[0].add_child(mi)
		add_child(cabeza)
		return
	call("_" + (id if id in IDS else "cavall"))
	var mat: Material = fantasma if fantasma else ConstructorMalla.material(0.85)
	for par in [[self, _b], [cabeza, _c]]:
		var mi := MeshInstance3D.new()
		mi.mesh = par[1].malla(mat)
		if fantasma:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		par[0].add_child(mi)
	add_child(cabeza)

## Mira hacia donde gira y se inclina un poco.
func girar(g: float) -> void:
	cabeza.rotation = Vector3(0, -g * 0.45, g * 0.08)

func _cuerpo(ropa: Color, manga: Color, mano: Color, pierna: Color) -> void:
	_b.loft([_corte(0.08, 0.2, 0.15), _corte(0.4, 0.24, 0.16), _corte(0.66, 0.25, 0.14), _corte(0.74, 0.12, 0.09)], ropa)
	for x in [-1.0, 1.0]:
		_b.tubo(Vector3(x * 0.24, 0.62, 0), Vector3(x * 0.32, 0.4, -0.16), 0.08, 0.07, manga)
		_b.tubo(Vector3(x * 0.32, 0.4, -0.16), Vector3(x * 0.16, 0.48, -0.38), 0.07, 0.06, manga)
		_b.bola(Vector3(x * 0.15, 0.49, -0.4), Vector3(0.075, 0.075, 0.075), mano, 3, 0.05, 4, 6)
		_b.tubo(Vector3(x * 0.12, 0.14, 0), Vector3(x * 0.16, 0.2, -0.4), 0.1, 0.08, pierna)

## Corte horizontal del torso a la altura y.
func _corte(y: float, rx: float, rz: float) -> Array:
	var s := []
	for k in 8:
		var g := TAU * (k + 0.5) / 8.0
		s.append(Vector3(cos(g) * rx, y, sin(g) * rz))
	return s

func _ojos(x: float, y: float, z: float, r := 0.055, lateral := 0.0) -> void:
	for l in [-1.0, 1.0]:
		var p := Vector3(l * x, y, z)
		var d := Vector3(l * lateral, 0, -1).normalized()
		_c.bola(p, Vector3(r, r, r), Color.WHITE, 2, 0.0, 5, 8)
		_c.bola(p + d * r * 0.62, Vector3.ONE * r * 0.62, NEGRO, 2, 0.0, 4, 7)

func _cavall() -> void:
	_cuerpo(Color("f5f1e8"), Color("f5f1e8"), NEGRO, NEGRO)
	_b.caja(Vector3(0, 0.45, -0.15), Vector3(0.12, 0.42, 0.04), Color("c5202b"))
	_c.tubo(Vector3(0, -0.32, 0.03), Vector3(0, 0.0, 0.08), 0.13, 0.14, NEGRO.lightened(0.07), 8)
	var S := ConstructorMalla.sec
	_c.loft([S.call(0.2, -0.24, 0.16, 0.13, 0.11), S.call(-0.02, -0.12, 0.26, 0.17, 0.14), S.call(-0.3, -0.12, 0.12, 0.13, 0.1), S.call(-0.48, -0.16, 0.02, 0.11, 0.09)], NEGRO.lightened(0.07))
	_c.caja(Vector3(0, -0.07, -0.49), Vector3(0.2, 0.17, 0.05), Color("4a4243"))
	for x in [-1.0, 1.0]:
		_c.tubo(Vector3(x * 0.1, 0.22, 0.04), Vector3(x * 0.13, 0.42, 0.02), 0.06, 0.01, NEGRO.lightened(0.07), 5)
		_c.caja(Vector3(x * 0.05, -0.05, -0.52), Vector3(0.03, 0.04, 0.02), NEGRO)
	# Crin y adorno de las fiestas de Sant Joan
	for k in 5:
		_c.caja(Vector3(0, 0.28 - k * 0.1, 0.1 + k * 0.04), Vector3(0.07, 0.16, 0.14), Color("3a2f2c"))
	_c.caja(Vector3(0, 0.17, -0.16), Vector3(0.13, 0.13, 0.03), Color("c5202b"), Basis(Vector3.BACK, PI / 4))
	_c.caja(Vector3(0, 0.17, -0.18), Vector3(0.07, 0.07, 0.03), Color("ffd257"), Basis(Vector3.BACK, PI / 4))
	_ojos(0.145, 0.1, -0.12, 0.05, 0.9)

func _vaca() -> void:
	_cuerpo(BLANCO, BLANCO, NEGRO, NEGRO)
	_b.bola(Vector3(0.12, 0.44, 0.1), Vector3(0.15, 0.18, 0.1), NEGRO, 8)
	_b.tubo(Vector3(0, 0.71, 0), Vector3(0, 0.79, 0), 0.16, 0.15, Color("c5202b"), 9)
	_c.tubo(Vector3(0, -0.3, 0.02), Vector3(0, -0.08, 0.04), 0.13, 0.14, BLANCO, 8)
	_b.bola(Vector3(0, 0.66, -0.17), Vector3(0.06, 0.07, 0.05), Color("ffcf4a"), 4, 0.05)
	var S := ConstructorMalla.sec
	_c.loft([S.call(0.2, -0.14, 0.18, 0.15, 0.13), S.call(-0.06, -0.16, 0.22, 0.2, 0.17), S.call(-0.28, -0.18, 0.1, 0.15, 0.12)], BLANCO)
	_c.loft([S.call(-0.26, -0.2, 0.04, 0.17, 0.14), S.call(-0.38, -0.18, 0.0, 0.15, 0.12)], Color("e8a79d"))
	for x in [-1.0, 1.0]:
		_c.caja(Vector3(x * 0.07, -0.07, -0.385), Vector3(0.035, 0.05, 0.02), Color("7a4640"))
		_c.tubo(Vector3(x * 0.16, 0.14, 0.04), Vector3(x * 0.36, 0.1, 0.06), 0.07, 0.03, NEGRO, 5)
		_c.tubo(Vector3(x * 0.1, 0.2, 0.02), Vector3(x * 0.17, 0.35, 0.0), 0.04, 0.01, Color("e6d8b8"), 5)
	_c.loft([S.call(0.12, -0.02, 0.21, 0.075, 0.06, 0.12), S.call(-0.16, -0.04, 0.2, 0.085, 0.06, 0.12)], NEGRO)
	_ojos(0.12, 0.08, -0.18, 0.05, 0.4)

func _sargantana() -> void:
	var piel := Color("2f3a3f")
	var azul := Color("2f8fd0")
	_cuerpo(piel, piel, piel.lightened(0.1), piel)
	_b.loft([_vientre(0.1, 0.13), _vientre(0.42, 0.16), _vientre(0.68, 0.13)], azul)
	_b.tubo(Vector3(0, 0.12, 0.1), Vector3(0.3, 0.2, 0.2), 0.1, 0.07, piel)
	_b.tubo(Vector3(0.3, 0.2, 0.2), Vector3(0.52, 0.5, 0.18), 0.07, 0.01, piel)
	_c.tubo(Vector3(0, -0.3, 0.03), Vector3(0, 0.0, 0.06), 0.13, 0.11, piel, 8)
	_c.loft([_aro(0.2, 0.0, 0.13, 0.12), _aro(0.0, 0.02, 0.2, 0.15), _aro(-0.22, -0.01, 0.17, 0.11), _aro(-0.42, -0.04, 0.07, 0.05)], piel)
	_c.loft([_aro(0.14, -0.08, 0.1, 0.06), _aro(-0.14, -0.08, 0.15, 0.07), _aro(-0.38, -0.08, 0.06, 0.03)], azul)
	for k in 4:
		_c.bola(Vector3(0, 0.17 - k * 0.012, 0.1 - k * 0.09), Vector3(0.035, 0.02, 0.035), azul.lightened(0.25), k, 0.0, 4, 6)
	_ojos(0.15, 0.1, -0.14, 0.065, 0.8)

func _vientre(y: float, w: float) -> Array:
	return [Vector3(-w, y, -0.12), Vector3(w, y, -0.12), Vector3(w * 0.8, y, -0.185), Vector3(-w * 0.8, y, -0.185)]

## Corte vertical ovalado en z.
func _aro(z: float, y: float, rx: float, ry: float) -> Array:
	var s := []
	for k in 8:
		var g := TAU * k / 8.0
		s.append(Vector3(cos(g) * rx, y + sin(g) * ry, z))
	return s

func _tortuga() -> void:
	var piel := Color("a8a045")
	_cuerpo(Color("e3c765"), piel, piel, piel)
	_b.bola(Vector3(0, 0.42, 0.13), Vector3(0.34, 0.38, 0.2), Color("d9b23c"), 6, 0.03, 6, 9)
	for p in [Vector2(0, 0.42), Vector2(-0.17, 0.52), Vector2(0.17, 0.52), Vector2(-0.17, 0.3), Vector2(0.17, 0.3), Vector2(0, 0.64), Vector2(0, 0.2)]:
		_b.bola(Vector3(p.x, p.y, 0.315 - pow(p.y - 0.42, 2.0) * 0.9 - absf(p.x) * 0.22), Vector3(0.08, 0.085, 0.045), Color("3a2f1c"), 7, 0.05, 4, 6)
	_c.bola(Vector3(0, 0.02, -0.03), Vector3(0.2, 0.19, 0.24), piel, 5, 0.03, 6, 9)
	_c.loft([_aro(-0.2, -0.03, 0.14, 0.1), _aro(-0.33, -0.05, 0.05, 0.05)], piel.darkened(0.15))
	_c.tubo(Vector3(0, -0.28, 0.02), Vector3(0, -0.08, 0), 0.1, 0.12, piel.darkened(0.1), 8)
	_ojos(0.14, 0.08, -0.17, 0.055, 0.5)

func _milana() -> void:
	var rojizo := Color("a9502a")
	var gris := Color("d8d2c8")
	_cuerpo(rojizo, rojizo.darkened(0.2), NEGRO, Color("8a3f22"))
	for x in [-1.0, 1.0]:
		# Cola ahorquillada y alas recogidas
		_b.loft([[Vector3(x * 0.02, 0.2, 0.14), Vector3(x * 0.14, 0.2, 0.14), Vector3(x * 0.14, 0.24, 0.14), Vector3(x * 0.02, 0.24, 0.14)], [Vector3(x * 0.16, 0.5, 0.5), Vector3(x * 0.3, 0.5, 0.48), Vector3(x * 0.3, 0.52, 0.48), Vector3(x * 0.16, 0.52, 0.5)]], rojizo.lightened(0.1))
		_b.loft([[Vector3(x * 0.2, 0.68, 0.02), Vector3(x * 0.3, 0.64, 0.02), Vector3(x * 0.3, 0.64, 0.12), Vector3(x * 0.2, 0.68, 0.14)], [Vector3(x * 0.28, 0.16, 0.12), Vector3(x * 0.33, 0.16, 0.12), Vector3(x * 0.33, 0.16, 0.2), Vector3(x * 0.28, 0.16, 0.2)]], NEGRO.lightened(0.12))
	_c.bola(Vector3(0, 0.03, 0), Vector3(0.19, 0.21, 0.21), gris, 5, 0.04, 6, 9)
	_c.tubo(Vector3(0, -0.24, 0.02), Vector3(0, -0.06, 0), 0.13, 0.15, gris.darkened(0.12), 8)
	for k in 3:
		_c.tubo(Vector3((k - 1) * 0.06, 0.17, 0.08), Vector3((k - 1) * 0.09, 0.25, 0.22), 0.035, 0.005, gris.darkened(0.2), 4)
	_c.tubo(Vector3(0, 0.02, -0.18), Vector3(0, 0.0, -0.31), 0.075, 0.05, Color("ffc22e"), 6)
	_c.tubo(Vector3(0, 0.0, -0.3), Vector3(0, -0.11, -0.35), 0.048, 0.005, NEGRO, 6)
	_ojos(0.12, 0.07, -0.15, 0.05, 0.5)

func _persona(piel: Color, pelo: Color) -> void:
	_c.bola(Vector3(0, 0.0, 0), Vector3(0.18, 0.21, 0.19), piel, 5, 0.02, 7, 10)
	_c.tubo(Vector3(0, -0.28, 0.01), Vector3(0, -0.12, 0), 0.07, 0.08, piel, 7)
	_c.bola(Vector3(0, -0.02, -0.19), Vector3(0.03, 0.035, 0.035), piel.darkened(0.08), 5, 0.0, 4, 6)
	_c.caja(Vector3(0, -0.1, -0.17), Vector3(0.09, 0.018, 0.02), Color("8d3b34"))
	_c.bola(Vector3(0, 0.05, 0.05), Vector3(0.195, 0.2, 0.18), pelo, 9, 0.03, 6, 9)
	for x in [-1.0, 1.0]:
		_c.caja(Vector3(x * 0.075, 0.09, -0.175), Vector3(0.07, 0.018, 0.02), pelo)
	_ojos(0.075, 0.03, -0.165, 0.036)

func _caixer() -> void:
	_cuerpo(NEGRO, NEGRO, Color("d9a47c"), BLANCO)
	_b.caja(Vector3(0, 0.5, -0.15), Vector3(0.17, 0.4, 0.05), BLANCO)
	_b.caja(Vector3(0, 0.7, -0.17), Vector3(0.18, 0.07, 0.05), BLANCO)
	for x in [-1.0, 1.0]:
		_b.caja(Vector3(x * 0.1, 0.16, 0.19), Vector3(0.14, 0.2, 0.04), NEGRO)
	_persona(Color("d9a47c"), Color("3a2a22"))
	# Guindola: sombrero negro de dos picos
	_c.loft([[Vector3(-0.32, 0.12, 0.0), Vector3(-0.28, 0.12, 0.05), Vector3(-0.28, 0.18, 0.03), Vector3(-0.32, 0.17, 0.0)], [Vector3(0, 0.08, -0.2), Vector3(0, 0.08, 0.2), Vector3(0, 0.36, 0.05), Vector3(0, 0.36, -0.05)], [Vector3(0.32, 0.12, 0.0), Vector3(0.28, 0.12, 0.05), Vector3(0.28, 0.18, 0.03), Vector3(0.32, 0.17, 0.0)]], NEGRO)
	_c.bola(Vector3(0.1, 0.24, -0.13), Vector3(0.045, 0.045, 0.03), Color("c5202b"), 3, 0.0, 4, 7)

func _pagesa() -> void:
	_cuerpo(BLANCO, BLANCO, Color("b97f58"), Color("2d5b86"))
	_b.loft([_corte(0.62, 0.27, 0.17), _corte(0.76, 0.14, 0.12)], Color("c5202b"))
	_b.tubo(Vector3(0, 0.66, -0.16), Vector3(0.03, 0.44, -0.19), 0.07, 0.01, Color("c5202b"), 5)
	_persona(Color("b97f58"), Color("4a2c1c"))
	_c.tubo(Vector3(0.05, -0.05, 0.19), Vector3(0.07, -0.42, 0.2), 0.06, 0.03, Color("4a2c1c"), 6)
	_c.caja(Vector3(0.07, -0.38, 0.2), Vector3(0.09, 0.05, 0.09), Color("c5202b"))
	var paja := Color("e6c36a")
	_c.tubo(Vector3(0, 0.12, 0), Vector3(0, 0.155, 0), 0.38, 0.36, paja, 14)
	_c.tubo(Vector3(0, 0.15, 0), Vector3(0, 0.31, 0), 0.2, 0.15, paja, 12)
	_c.tubo(Vector3(0, 0.155, 0), Vector3(0, 0.2, 0), 0.21, 0.2, Color("2d5b86"), 12)

func _foner() -> void:
	var piel := Color("c08a5e")
	_cuerpo(Color("d8c8a4"), piel, piel, piel)
	_b.tubo(Vector3(-0.22, 0.72, -0.08), Vector3(0.22, 0.22, -0.18), 0.03, 0.03, Color("6b4527"), 5)
	_b.tubo(Vector3(-0.22, 0.72, 0.1), Vector3(0.22, 0.22, 0.16), 0.03, 0.03, Color("6b4527"), 5)
	_b.bola(Vector3(0.25, 0.18, -0.06), Vector3(0.1, 0.12, 0.1), Color("8a5c36"), 3)
	_persona(piel, Color("231a16"))
	_c.bola(Vector3(0, -0.13, -0.09), Vector3(0.14, 0.13, 0.11), Color("231a16"), 6, 0.08)
	# La honda, atada a la cabeza
	_c.tubo(Vector3(0, 0.1, 0.01), Vector3(0, 0.145, 0.01), 0.205, 0.205, Color("e9dcc0"), 12)
	_c.tubo(Vector3(0.1, 0.12, 0.19), Vector3(0.16, -0.18, 0.24), 0.022, 0.015, Color("e9dcc0"), 5)
	_c.tubo(Vector3(0.06, 0.12, 0.2), Vector3(0.04, -0.12, 0.26), 0.022, 0.015, Color("e9dcc0"), 5)
