# 1. Ajustes del proyecto y controles

Esta lección no cambia nada visible, pero sin ella el pixel art se ve borroso y
el jugador no responde al teclado. Todo se hace en
**Proyecto → Ajustes del proyecto**.

## Resolución

En **Display → Window**:

| Ajuste | Valor |
| --- | --- |
| Viewport Width | `960` |
| Viewport Height | `540` |
| Window Width Override | `1920` |
| Window Height Override | `1080` |

El *viewport* es el lienzo en el que dibuja el juego: 960×540 píxeles de verdad.
El *override* es el tamaño de la ventana en pantalla, exactamente 2 veces mayor.
Así cada píxel del juego ocupa un cuadrado de 2×2 en tu monitor.

Esas dos cifras son las que deciden **cuánta definición** tiene el juego. Con
casillas de 32 píxeles, un viewport de 960×540 muestra 30×17 casillas: subir el
viewport y el tamaño de casilla a la vez añade detalle sin cambiar el encuadre, y
subir solo uno de los dos cambia el encuadre.

Activa **Advanced Settings** (arriba a la derecha) para ver el resto:

| Ajuste | Valor |
| --- | --- |
| Stretch → Mode | `canvas_items` |
| Stretch → Scale Mode | `integer` |

`canvas_items` escala el juego entero al tamaño de la ventana. `integer` obliga a
que el factor sea un número entero: 2×, nunca 2,3×. Un factor fraccionario haría
que unos píxeles ocuparan 2 y otros 3, y el arte se vería irregular.

Ese redondeo es el motivo de que el *override* sea 1920×1080 y no 1440×810: 960
cabe exactamente 2 veces en 1920, mientras que en 1440 el factor entero sería 1 y
perderías media pantalla en bandas negras.

## Pantalla completa

En ese mismo apartado **Display → Window** está **Mode**, que por defecto vale
`Windowed`. Ponlo en `Fullscreen` y el juego arrancará ocupando toda la pantalla.

> **Déjalo en `Windowed` mientras haces el curso.** Vas a pulsar F5 decenas de
> veces y alternar con el editor; a pantalla completa eso se hace muy pesado.
> Cámbialo al final, cuando el juego esté terminado.

Cuando lo actives, dos cosas:

**Elige `Fullscreen`, no `Exclusive Fullscreen`.** El exclusivo toma control
directo de la pantalla: reduce un poco la latencia en Windows, pero en macOS se
lleva mal con el cambio de aplicación. `Fullscreen` es una ventana sin bordes del
tamaño de la pantalla, se ve igual y se porta mucho mejor.

**Verás bandas negras, y es lo correcto.** Con `scale_mode` en `integer`, Godot
escala por el mayor número entero que quepa y centra el resultado. En un monitor
1920×1080 el factor es 2 exacto y llena la pantalla; en una pantalla que no sea
16:9 sobrará por algún lado. Esa banda es justo el precio de que los píxeles
salgan todos del mismo tamaño.

Con el tiempo resultó que ese precio era mucho más alto de lo que parece aquí —en
un portátil llega al 36% de la pantalla— y que no había que pagarlo. En la
lección 25 se arregla, se explica por qué hicieron falta **dos** ajustes y no uno,
y se cuenta cómo se mide. Por ahora, deja `integer` y acepta las bandas: el
razonamiento de esta lección hay que entenderlo antes de saber qué tiene de malo.

Los `Window Width/Height Override` se ignoran en pantalla completa, pero déjalos
puestos: si vuelves a `Windowed` recuperas los 1920×1080 sin acordarte de nada.

## Filtro de textura

En **Rendering → Textures**, con *Advanced Settings* activo:

| Ajuste | Valor |
| --- | --- |
| Canvas Textures → Default Texture Filter | `Nearest` |

Por defecto Godot suaviza las texturas al escalarlas, que es lo correcto para
fotos y desastroso para pixel art: te deja los bordes emborronados. `Nearest`
coge el píxel más cercano tal cual y mantiene los bordes duros.

**Este es el ajuste que más se olvida.** Si en algún momento tu juego se ve
borroso, vuelve aquí.

## Controles

Pestaña **Input Map**. Vamos a crear cinco acciones. El código nunca preguntará
«¿está pulsada la W?», sino «¿está pulsada la acción `move_up`?». Así se puede
cambiar la tecla sin tocar el código, y añadir mando más tarde.

Para cada una: escribe el nombre en el campo de arriba, pulsa **Añadir**, y
luego el **+** de su fila para asignarle teclas.

| Acción | Teclas |
| --- | --- |
| `move_left` | `A` y `←` |
| `move_right` | `D` y `→` |
| `move_up` | `W` y `↑` |
| `move_down` | `S` y `↓` |
| `plant` | `Espacio` y `Intro` |

Al pulsar **+** se abre un diálogo: pulsa físicamente la tecla y acepta. Repite
para la segunda tecla de la misma acción.

> Godot guarda estas teclas como *physical keycode*, es decir por posición en el
> teclado y no por la letra impresa. En un teclado AZERTY, `WASD` seguirá siendo
> el mismo bloque de cuatro teclas.

## Compruébalo

Pulsa **F5**. Sigue siendo una ventana gris, pero ahora ocupa 1920×1080 en vez
del tamaño por defecto. Si es así, los ajustes se han aplicado.

(Si activaste la pantalla completa pese al consejo, lo que verás es la pantalla
entera en negro. También cuenta.)

## Ficheros al terminar

Godot escribe todo esto en `project.godot`. No hace falta que lo edites nunca a
mano — de hecho es mala idea, porque el formato de las teclas es delicado — pero
así es como queda la parte que nos importa:

```
[application]

config/name="CavemanFarmer"
run/main_scene="res://scenes/main.tscn"

[display]

window/size/mode=3
window/size/viewport_width=960
window/size/viewport_height=540
window/size/window_width_override=1920
window/size/window_height_override=1080
window/stretch/mode="canvas_items"
window/stretch/scale_mode="integer"

[rendering]

textures/canvas_textures/default_texture_filter=0
```

`window/size/mode=3` es la pantalla completa. Los valores son `0` ventana, `2`
maximizada, `3` pantalla completa y `4` pantalla completa exclusiva. Si estás
siguiendo el consejo de dejarlo en ventana, esa línea no aparecerá todavía en tu
fichero.

Las acciones de entrada ocupan un bloque `[input]` largo y feo debajo, con una
línea enorme por tecla. Si tienes curiosidad ábrelo, pero no lo toques.
