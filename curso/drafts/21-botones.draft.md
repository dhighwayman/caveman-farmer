# 21. Botones en pantalla

El juego tiene once teclas y la única forma de descubrirlas es que el cavernícola
te las cuente o que abras el menú. Esta lección pone seis botones en pantalla: las
dos cosas que haces todo el rato —**Actuar** y **Sembrar**— y las cuatro que abren
algo: **Taller**, **Mapa**, **Construir** y **Dormir**.

Es corta y casi toda cabe en una idea.

## La idea: un botón pulsa la tecla

Lo primero que se le ocurre a cualquiera es que el botón llame a `main.gd`. Y
entonces aparece el problema: `E` no significa una cosa. Con las manos vacías es
talar, con la caña es lanzar el sedal, con la hoguera es dejarla en el suelo, y
sobre una planta madura es cosechar. `B` construye la casa **o** tiende un puente
según dónde estés. Todo eso son reglas que viven en `main.gd`, y un botón que
llame directamente a `_on_gather_requested` tiene que o bien repetirlas o bien
saltárselas.

Así que el botón no llama a nada. **Pulsa la tecla**:

```gdscript
func _tap(action: StringName) -> void:
	var press := InputEventAction.new()
	press.action = action
	press.pressed = true
	Input.parse_input_event(press)

	await get_tree().process_frame

	var let_go := InputEventAction.new()
	let_go.action = action
	let_go.pressed = false
	Input.parse_input_event(let_go)
```

`Input.parse_input_event` mete el evento por la tubería de entrada de Godot, la
misma por la que entra el teclado. `_unhandled_input` lo recibe igual y
`event.is_action_pressed("craft")` es cierto para los dos. **Ninguna regla del
juego se entera de que existen los botones**, y no hay un segundo camino que
mantener sincronizado con el primero.

Fíjate en que hay que **soltar** la tecla también. La pulsación es lo que oye todo
el que escucha eventos; la soltada es lo que evita que la acción se quede pulsada
para siempre, que en una dirección te llevaría andando fuera del mapa.

### La función parecida que no sirve

`Input.action_press()` está justo al lado en la documentación y **no vale**. Pone
el estado de la acción para quien lo consulte —que es lo que lee
`Input.get_axis` para andar— pero no despacha ningún evento, así que nadie que
escuche en `_unhandled_input` se entera nunca. Si la pruebas, los cuatro botones
de abrir cosas no hacen nada y no hay ningún error que lo explique.

## La trampa del foco

Esta cuesta diez minutos de no entender nada:

```gdscript
	button.focus_mode = Control.FOCUS_NONE
```

Un `Button` coge el foco del teclado al pulsarlo, y un botón con foco se traga la
tecla que representa: pulsas `E` una vez con el ratón y a partir de ahí **cada `E`
es «activar el botón que tiene el foco»** en vez de «golpear». El botón se
autoactiva en bucle y el cavernícola no vuelve a talar un árbol.

## Los seis, en una tabla

```gdscript
const PADS := {
	&"do": [
		{"label": "Actuar", "key": "E", "action": &"gather",
			"icon": preload("res://assets/ui/icon_act.png")},
		{"label": "Sembrar", "key": "Espacio", "action": &"plant",
			"icon": preload("res://assets/ui/icon_sow.png")},
	],
	&"open": [
		{"label": "Taller", "key": "I", "action": &"craft",
			"icon": preload("res://assets/ui/icon_workshop.png")},
		...
	],
}
```

Dos grupos, porque no todas las teclas son iguales: dos se pulsan todo el rato y
cuatro de vez en cuando, y esa es toda la jerarquía que hace falta — las primeras
son más grandes y van a mano derecha.

Cada botón lleva **una imagen, la palabra y la tecla**. Los tres hacen cosas
distintas: la imagen es a lo que apuntas con el ratón, la palabra es lo que te
dice cuál es, y la tecla es cómo aprendes a dejar de usar el ratón.

Los seis iconos salen de un lote propio, `import_art.py button_icons`, a 24
píxeles. Un lote aparte y no metidos en el de las herramientas por lo mismo que
`terrain` no es `ground`: **el lote es lo que comparte paleta**, y estos seis están
dibujados juntos para que se lean como un juego de seis.

Y no se escalan nunca (`expand_icon = false`). Se importan a 24 y el botón se
construye alrededor, que es el mismo trato que tienen las ranuras de la barra
rápida.

<<<scripts/key_pad.gd>>>

## En el editor

En `scenes/hud.tscn`, dos `PanelContainer` anclados a las esquinas de abajo, cada
uno con un `BoxContainer` dentro que lleva el script:

| Nodo | Anclaje | `pad` | Dirección |
| --- | --- | --- | --- |
| `Do/Keys` | Abajo a la derecha | `do` | En fila |
| `Open/Keys` | Abajo a la izquierda | `open` | **En columna** |

Los dos son `BoxContainer` y el script decide cuál va en vertical:

```gdscript
	vertical = pad == DOWN
```

Eso no es un apaño de última hora, aunque empezó siéndolo: con los iconos puestos,
cuatro botones en fila abajo a la izquierda llegaban hasta la barra rápida, que
está centrada ahí. Pero la forma resultante es mejor de todas formas — **los dos
que pulsas todo el rato quedan bajo la mano derecha, y los cuatro que abren cosas
son una columna que ojeas en vez de una fila que lees**.

## Compruébalo

Pulsa F5.

1. Abajo a la izquierda, cuatro botones en columna, cada uno con su dibujo;
   abajo a la derecha, dos. En medio, la barra rápida, sin tocarse con ninguno.
2. Pulsa **Mapa** con el ratón: se abre el mapa. Ciérralo con `Esc`.
3. Pulsa **Actuar** encima de un árbol: da el golpe. Con la caña en la orilla, el
   mismo botón lanza el sedal. Esa es toda la gracia: el botón no sabe nada de eso.
4. Pulsa **Actuar** con el ratón y después pulsa `E` en el teclado. Tiene que
   volver a golpear. Si en vez de eso no pasa nada, te has dejado el
   `focus_mode`.
5. Pulsa **Dormir** lejos del fuego: la barra de energía parpadea y el cavernícola
   se queja, exactamente igual que con `R`.

Y el modo que los importa, que es `tool_icons` con otros nombres y otro tamaño:

<<<@import_art_v1.py as tools/import_art.py>>>

## Ficheros al terminar

<<<scripts/key_pad.gd>>>

<<<scenes/hud.tscn>>>

## Y ahora qué

Con los botones, lo único que queda sin tocar del arranque es el mapa, que enseña
el mundo tal cual sale de muestrear `World.zone_at`: honesto y bastante feo.
