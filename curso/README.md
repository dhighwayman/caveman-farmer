# Curso: Caveman Farmer desde cero

Construye este juego paso a paso, desde instalar Godot hasta tener un campo
salvaje que hay que despejar, rodeado de río y bosque. No hace falta saber Godot
ni GDScript.

El arte ya está hecho: en la lección 0 copias los PNG y te olvidas. Si te
interesa cómo se generaron, está el apéndice al final.

## Lecciones

| # | Lección | Al terminar tienes |
| --- | --- | --- |
| [0](00-instalacion.md) | Instalar Godot y crear el proyecto | Una ventana que abre |
| [1](01-ajustes.md) | Ajustes del proyecto y controles | La base para que el pixel art se vea nítido |
| [2](02-rejilla-y-suelo.md) | La rejilla y el suelo | Un campo de hierba |
| [3](03-jugador.md) | El jugador y la cámara | Te mueves por el campo |
| [4](04-animacion.md) | El ciclo de andar | El cavernícola camina |
| [5](05-casilla-activa.md) | Resaltar la casilla | Un recuadro bajo tus pies |
| [6](06-plantar.md) | Plantar y hacer crecer | Cultivos que crecen solos |
| [7](07-el-borde.md) | Río, bosque y colisiones | El juego jugable |
| [8](08-salir-del-juego.md) | `Esc` y el diálogo de salir | Pausa y confirmación |
| [9](09-pantallas-y-menu.md) | Créditos y menú | El juego completo |
| [10](10-fuente-e-interfaz.md) | Fuente de píxeles e interfaz | El juego terminado |
| [11](11-recursos.md) | Talar, romper y recoger | Recursos y contadores |
| [12](12-energia-y-tiempo.md) | Energía y el paso del tiempo | Barra de energía y ciclo día/noche |
| [13](13-animaciones.md) | Las animaciones del cavernícola | Golpear, coger y sembrar |
| [14](14-orilla-y-linde.md) | La orilla y la linde del bosque | Un borde que no miente |
| [15](15-herramientas-y-taller.md) | Herramientas, barra rápida y taller | Crafteo, durabilidad y un menú completo |
| [16](16-casa-cansancio-y-pesca.md) | Cansarse, dormir, construir y pescar | Una casa, un día que acaba y peces en el río |
| [17](17-bajar-a-la-orilla.md) | Bajar a la orilla | Se pesca con los pies en la arena y solo donde hay peces |
| [18](18-herramientas-en-las-manos.md) | Las herramientas en las manos | El hacha, el pico y la caña con animación propia |
| [A](apendice-arte.md) | Apéndice: de dónde sale el arte | Cómo generar tus propios sprites |

## Cómo está escrito

Cada lección te dice qué hacer **en el editor de Godot**, porque es así como se
aprende la herramienta. Los scripts van como texto para copiar.

Al final de cada lección tienes los ficheros completos tal y como deben quedar.
Los `.tscn` son escenas: normalmente no se escriben a mano, pero mirarlos es la
forma más rápida de comprobar que tu árbol de nodos coincide con el mío. Si algo
no te funciona, compara con ese bloque.

Cada lección acaba con algo que puedes **ejecutar y ver**. Si al pulsar F5 no
ves lo que dice el apartado «Compruébalo», no sigas a la siguiente.

## Comprobar el curso

Los bloques de fichero de cada lección no son una copia a mano del código: son la
fuente de la verdad. `curso/verificar.py` los extrae, construye el proyecto
lección a lección en un directorio temporal y ejecuta Godot en cada punto de
control.

```
python3 curso/verificar.py
```

Si editas una lección y rompes algo, esto lo detecta. Los diecinueve puntos de
control arrancan limpios, y los ficheros que produce la última lección son
idénticos byte a byte a los del juego terminado que tienes al lado.

## Convenios

- Las rutas van desde la raíz del proyecto: `scripts/grid.gd`.
- `res://` es como Godot llama a esa raíz.
- Los nombres de nodo importan: el código los busca por nombre con `$Ground`,
  así que si escribes `ground` en minúscula, no lo encontrará.
