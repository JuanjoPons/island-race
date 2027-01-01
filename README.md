# Island Race

Juego de carreras todoterreno por Menorca con preguntas para clase. Hecho con Godot 4.8.

Jugar: https://juanjopons.github.io/island-race/

- Circuitos: Es Pla (`scripts/circuito.gd`), Tramontana (`scripts/tramontana.gd`) y Barranc (`scripts/barranc.gd`). Uno nuevo es otra clase que hereda de `Circuito`.
- Rivales: siete coches conducidos por el juego (`scripts/rival.gd`). Su ritmo medio es `RITMO_RIVALES` en `scripts/carrera.gd`: más bajo, más fáciles.
- Después de exportar a `docs/`, `python3 herramientas/marca.py docs` evita que el navegador use la versión anterior.
- Los contenidos se editan en `contenidos.xlsx`.
- Las fuentes de los modelos (Blender) y del sonido están en la rama `graficos-detallados`.
- Licencias de texturas y sonidos: `detalle/LICENCIAS.txt`. La música y parte de los efectos se generaron con elevenlabs.io y solo admiten uso no comercial.
- Móvil: la misma dirección detecta teléfonos y tabletas y descarga `movil.pck`, más ligero y con mandos táctiles (`scripts/mandos.gd`). Añade `?movil` o `?pc` a la dirección para forzar una versión.
- Publicar: exporta «Web» en `docs/` y «Movil» en `movil/`, y ejecuta `python3 herramientas/marca.py docs movil`.
