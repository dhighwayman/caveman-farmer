# 22. El mapa, pintado

El mapa de la lección 18 es honesto y es feo. Muestrea `World.zone_at` cada dos
casillas y pinta cada una del color de su zona, así que lo que sale son manchas
planas con el borde escalonado. Esta lección lo cambia por un cuadro.

Y es la única lección del curso donde **se pierde algo a cambio**, así que lo
contamos entero en vez de disimularlo.

## Lo que se pierde

El mapa muestreado *era* el mundo. La misma función que decide qué pisas decidía
de qué color era ese píxel, así que mover el río movía el mapa y una zona nueva
salía en él por el hecho de existir.

Un cuadro es **una segunda descripción del mundo**, y una segunda descripción
puede contradecir a la primera. A partir de esta lección, si cambias `RIVER_Y` el
juego tendrá un río nuevo y un mapa del río viejo, y nada te avisará.

Eso no lo arregla ningún truco. Lo que sí se puede hacer es que **volver a
dibujarlo sea un trabajo repetible en vez de una adivinanza**, y de eso va la
mitad de esta lección.

## Lo que se conserva, que es lo que importaba

Nada de lo que va **encima** del mapa está en el cuadro. Tú, la casa, las hogueras
y los puentes se colocan desde coordenadas del mundo:

```gdscript
func _mark(at: Vector2, cell: Vector2i, tone: Color) -> void:
	var box := Rect2(at + Vector2(cell / STEP) * ZOOM
		- Vector2(MARK, MARK) * 0.5, Vector2(MARK, MARK))
```

`STEP` y `ZOOM` dejan de decidir **cómo se ve** el mapa y pasan a decidir **dónde
cae una casilla en él**. Dos y tres: una casilla son 1,5 píxeles de mapa, así que
el mundo de 280 casillas es el cuadrado de 420 píxeles al que se importó el
cuadro.

De ahí sale la regla más importante del encargo, y es la que parece decoración y
no lo es: **el cuadro tiene que llenar su cuadrado de borde a borde**, sin marco,
sin pergamino, sin margen propio. Un borde decorativo de veinte píxeles desplaza
todas las casillas hacia dentro y pone la cruz de «estás aquí» en el sitio
equivocado, sin que nada falle ni salte ningún error.

## Importarlo

Un modo nuevo, que es `cmd_screen` con otro destino:

```
python3 tools/import_art.py map art_src/mapa.png
```

Sale `assets/ui/map.png` a 420x420, que es exactamente el tamaño al que se dibuja.
Eso importa más aquí que en ninguna otra parte del proyecto: **es la única pieza
de arte del juego que no es pixel art**, y una pintura reescalada por segunda vez
al dibujarla se ablanda de una forma que un tile no.

En `chart.gd`, el muestreo entero —`_survey`, la `Image`, el `ImageTexture`— se
va, y queda:

```gdscript
const MAP := preload("res://assets/ui/map.png")
...
	draw_texture(MAP, at)
```

Borrar `_survey` en vez de dejarlo por si acaso es deliberado: código muerto que
dice una verdad que ya no se usa es peor que la verdad perdida, porque el
siguiente que lo lea creerá que el mapa se sigue generando.

## Lo que el cuadro destapó de las marcas

Al ponerlo, la cruz de «estás aquí» **salió entera negra**, y llevaba cuatro
lecciones así sin que se notara:

```gdscript
	for arm in [Vector2(5.0, 1.0), Vector2(1.0, 5.0)]:
		draw_rect(Rect2(middle - arm, arm * 2.0), OSCURO)
		draw_rect(Rect2(middle - arm + Vector2.ONE,
			arm * 2.0 - Vector2.ONE * 2.0), YOU)
```

El brazo horizontal mide `1.0` de medio grosor, o sea 2 píxeles de alto. El
relleno dorado se metía un píxel por cada lado: **2 menos 2 es cero**. La cruz era
el contorno y nada más. Sobre manchas planas de color, una cruz negra se ve
perfectamente y nadie mira dos veces; sobre un bosque pintado, desaparece.

El arreglo no es engordar el brazo, es dar la vuelta al orden:

```gdscript
	for arm in [ARM, Vector2(ARM.y, ARM.x)]:
		draw_rect(Rect2(middle - arm, arm * 2.0).grow(EDGE), OUTLINE)
	for arm in [ARM, Vector2(ARM.y, ARM.x)]:
		draw_rect(Rect2(middle - arm, arm * 2.0), YOU)
```

**Contornear hacia fuera y rellenar después.** Crecer el rectángulo oscuro hacia
fuera no puede comerse el claro por fino que sea el brazo; meter el claro dentro
del oscuro sí puede, y eso hacía.

Las marcas de la casa y de las hogueras pasan por lo mismo: un cuadradito marrón
de tres píxeles se encontraba de sobra sobre colores planos y se pierde del todo
sobre hierba pintada, porque **es el mismo marrón**. Ahora son de cuatro y llevan
contorno oscuro. Una marca tiene que leerse como marca sobre lo que sea que esté
encima.

## Volver a dibujarlo cuando cambie la geografía

Esta es la parte que hace que el cambio sea aceptable. El cuadro no se pidió
describiendo el mundo con palabras: se pidió **adjuntando el mundo**.

`art_src/referencia_mapa.png` es el mapa muestreado, en grande, y se genera desde
el propio juego. Si mueves el río, regeneras la referencia, se la vuelves a pasar
al generador con el mismo prompt y el cuadro nuevo tiene la forma nueva.

El apéndice lleva el prompt y el guion de tres líneas que exporta la referencia.
Guárdalos juntos: **el prompt de un mapa dibujado es parte del código fuente del
mapa**, igual que lo es el `.png`.

<<<scripts/chart.gd>>>

## Compruébalo

Pulsa F5 y luego `M`.

1. Sale un mapa pintado, con copas de árbol una a una, la cantera cuarteada, el
   delta trenzado y el mar con oleaje.
2. La cruz es **dorada con contorno oscuro** y se encuentra a la primera, estés
   sobre el bosque o sobre la nieve.
3. Busca los dos vados: son los dos pasos de grava clara que cruzan el río, y
   están donde están en el juego. Vete a uno y compruébalo.
4. Levanta la casa y enciende una hoguera: aparecen las dos, contorneadas.
5. Compara con la lección 18: lo único que cambió de sitio es nada. Las marcas
   caen igual porque nunca dependieron del dibujo.

## Ficheros al terminar

<<<scripts/chart.gd>>>

<<<@import_art_v1.py as tools/import_art.py>>>

## Y ahora qué

Queda el silencio. Hay música de ambiente desde la lección 20, pero el hacha no
suena al morder el tronco y el sedal entra en el agua sin hacer ruido.
