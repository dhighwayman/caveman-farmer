# 0. Instalar Godot y ajustar el proyecto

Al terminar tendrás Godot instalado, el proyecto con todo el arte dentro y ajustado para el pixel art, la pantalla y el teclado.

## Instalar Godot y crear el proyecto

Al terminar tendrás Godot instalado, un proyecto vacío y todo el arte del juego
dentro, listo para usar desde la primera línea de código.

### Instalar Godot

Godot es un único ejecutable, sin instalador ni dependencias. En macOS:

```
brew install --cask godot
```

O descárgalo de [godotengine.org](https://godotengine.org/download). Necesitas
**Godot 4** (este curso está hecho con 4.8). Coge la versión normal, no la
`.NET`: esa es para programar en C#, y aquí usaremos GDScript.

### Crear el proyecto

Al abrir Godot verás el gestor de proyectos.

1. **Crear** → nombre `Caveman Farmer`.
2. Elige una carpeta vacía.
3. Renderizador: **Forward+** (el que viene por defecto).
4. **Crear y editar**.

Se abre el editor con una escena vacía. No la guardes todavía: la escena
principal la creamos en la lección 1, cuando tenga algo que enseñar.

### Copiar el arte

El curso escribe todo el código, pero no dibuja: el arte ya está hecho. Copia la
carpeta **`assets/` entera** del juego terminado dentro de tu proyecto, con todo
lo que tiene dentro:

```
assets/            los dibujos del mundo: suelos, árboles, casas, el cavernícola,
                   los aldeanos, los animales, los cultivos...
assets/ui/         la fuente de píxeles, el tema, los iconos, los pictogramas
                   y el mapa
assets/interior/   las habitaciones por dentro
assets/intro/      los dos cuadros de la cinemática
assets/audio/      la música y los efectos
```

Cópiala desde fuera de Godot, con el Finder o la terminal. Al volver al editor,
la detecta e importa sola; tarda unos segundos la primera vez. Si algo no aparece
en el panel *FileSystem*, haz clic derecho sobre él y elige **Reimportar**.

Cada lección dirá qué dibujo usa cuando lo use por primera vez. De dónde sale
cada uno (casi todos de PixelLab, un generador de pixel art) lo cuenta el
apéndice.

### Compruébalo

En el panel *FileSystem* tienes que ver `assets/` con sus cuatro subcarpetas y
los PNG con su miniatura. Si ves los PNG con un icono genérico en vez de la
imagen, Godot aún no los ha importado: espera o reimporta.

Todavía no hay nada que ejecutar. Eso llega en la lección 1.

## Ajustes del proyecto y controles

Esta lección no cambia nada visible, pero sin ella el pixel art se ve borroso, la
pantalla tiene bandas negras y el cavernícola no responde al teclado. Todo se hace
en **Proyecto → Ajustes del proyecto**. Activa **Ajustes avanzados** (arriba a la
derecha) para ver todas las opciones.

### La pantalla

En **Display → Window**:

| Ajuste | Valor |
| --- | --- |
| Viewport Width | `960` |
| Viewport Height | `540` |
| Window Width Override | `1920` |
| Window Height Override | `1080` |
| Mode | `Fullscreen` (o `Windowed` mientras haces el curso) |
| Stretch → Mode | `canvas_items` |
| Stretch → Aspect | `expand` |
| Stretch → Scale Mode | `fractional` (el valor por defecto) |

El *viewport* es el lienzo en el que dibuja el juego: 960×540 píxeles. Con
casillas de 32 píxeles son 30×17 casillas en pantalla, y esa cifra decide a la vez
cuánto se ve y con cuánto detalle.

`canvas_items` escala ese lienzo al tamaño de la ventana. Lo que queda es decidir
**cuánto** se escala y **qué se hace con lo que sobra**, y son dos preguntas
distintas con dos ajustes distintos:

- **Scale Mode** decide el factor. `fractional` deja que sea cualquiera (3,75 en
  un portátil corriente); `integer` lo redondea hacia abajo a un entero. El
  redondeo deja los píxeles todos del mismo tamaño, pero en un portátil pasa de
  3,75 a 3 y deja más de un tercio de la pantalla en negro. A este tamaño, un
  píxel de 4 al lado de uno de 3 no se nota; un tercio de pantalla negra sí.
- **Aspect** decide qué pasa con la parte de la pantalla que no tiene la misma
  forma que 960×540. `expand` la rellena enseñando un poco más de mundo, en vez de
  poner bandas.

Si alguna vez ves bandas negras con todo bien puesto, mide en vez de dividir: el
tamaño real de la imagen del juego (`get_viewport().get_texture().get_image()`)
contra el de la ventana (`DisplayServer.window_get_size()`).

**Pantalla completa.** Elige `Fullscreen`, no `Exclusive Fullscreen`: el
exclusivo se lleva mal con el cambio de aplicación en macOS y no se ve mejor.
Mientras sigues el curso es más cómodo `Windowed`, porque vas a pulsar F5 muchas
veces. Los *Window Override* sólo cuentan en ventana: 1920×1080 es el doble
exacto del lienzo.

### El filtro de textura

En **Rendering → Textures**:

| Ajuste | Valor |
| --- | --- |
| Canvas Textures → Default Texture Filter | `Nearest` |

Por defecto Godot suaviza las texturas al escalarlas, que es lo correcto para
fotos y desastroso para pixel art: emborrona los bordes. `Nearest` coge el píxel
más cercano tal cual. **Es el ajuste que más se olvida**: si el juego se ve
borroso, vuelve aquí.

En **Rendering → Environment**, pon **Default Clear Color** a un gris azulado
oscuro (`#293038`): es lo que se ve donde no hay nada dibujado.

### El tema

En **GUI → Theme**, pon **Custom** a `res://assets/ui/theme.tres`. Es el tema de
toda la interfaz: la fuente de píxeles, los paneles y los botones. Puesto aquí,
cualquier etiqueta o botón lo usa sin que haya que decírselo.

### Los controles

Pestaña **Input Map**. El código nunca pregunta «¿está pulsada la W?», sino «¿está
pulsada la acción `move_up`?»: así se puede cambiar la tecla sin tocar el código.
Para cada acción: escribe el nombre, pulsa **Añadir** y luego el **+** de su fila
para asignarle teclas (pulsa la tecla en el diálogo y acepta).

| Acción | Teclas | Para qué |
| --- | --- | --- |
| `move_left` | `A` y `←` | andar |
| `move_right` | `D` y `→` | andar |
| `move_up` | `W` y `↑` | andar |
| `move_down` | `S` y `↓` | andar |
| `gather` | `E` | la tecla de acción: golpear, coger, hablar, construir, sembrar, tender puentes, dormir |
| `craft` | `I` | el inventario |
| `map` | `M` | el mapa |
| `rotate` | `R` | girar la valla que vas a poner (la rueda del ratón también) |
| `run` | `Mayús` | correr, mientras la tengas pulsada |
| `sneak` | `C` | agacharse y andar a hurtadillas, o volver a andar |
| `slot_1` … `slot_7` | `1` … `7` | la barra rápida: las herramientas y lo que llevas (semilla, plato u obra) |
| `slot_10` | `0` | las manos vacías, la primera casilla de la barra |

Son todas las del juego terminado. Las metemos ya para no tener que volver aquí:
cada lección dirá cuál empieza a usar. No hay tecla de construir, ni de sembrar, ni de dormir:
la de acción hace lo que pide el sitio donde estás y lo que llevas en las manos.

> Godot guarda estas teclas como *physical keycode*, por posición en el teclado y
> no por la letra impresa. En un teclado AZERTY, `WASD` sigue siendo el mismo
> bloque de cuatro teclas.

### Compruébalo

Todavía no hay escena que ejecutar. Cierra los ajustes y ábrelos otra vez: todo
lo que has puesto tiene que seguir ahí.

### Lo que queda en `project.godot`

Godot escribe todo esto en `project.godot`. No hace falta editarlo a mano (el
formato de las teclas es delicado), pero así queda la parte que nos importa:

```
[application]

config/name="Caveman Farmer"

[display]

window/size/viewport_width=960
window/size/viewport_height=540
window/size/mode=3
window/size/window_width_override=1920
window/size/window_height_override=1080
window/stretch/mode="canvas_items"
window/stretch/aspect="expand"

[gui]

theme/custom="res://assets/ui/theme.tres"

[rendering]

textures/canvas_textures/default_texture_filter=0
environment/defaults/default_clear_color=Color(0.16, 0.19, 0.22, 1)
```

`window/size/mode=3` es la pantalla completa (`0` ventana). La escena con la que
arranca el juego (`run/main_scene`) la elegimos en la lección 1.
