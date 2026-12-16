# 51. Marcos de piedra

Hasta ahora los paneles y los botones eran rectángulos lisos: un fondo oscuro
con un borde de un píxel. Funcionaban, pero no parecían de este mundo. En esta
lección los cambiamos por **marcos de piedra y madera** dibujados por PixelLab,
y no hay que tocar ni una línea de código: todo pasa por el tema.

## Por qué basta con el tema

En la lección 1 pusimos `res://assets/ui/theme.tres` como tema de todo el
proyecto. Cada `PanelContainer` (el reloj, el HUD, la barra rápida, los botones
de la derecha, el diálogo de salir, el inventario) pide su estilo `panel` al
tema, y cada `Button` pide `normal`, `hover`, `pressed`... Si el tema cambia,
cambian todos a la vez, y ningún script se entera.

## Los dibujos

PixelLab tiene una herramienta para interfaz (`create_ui_asset`): se le pide una
hoja con varias piezas, aquí un panel y un botón de piedra gris con esquinas
atadas con cuerda y madera. Se dibujan juntas para que compartan paleta. La
primera hoja salió con bordes de veinte píxeles, demasiado gruesos para una
pantalla de 960x540; la segunda, pedida con bordes finos, es la que se usa.
Luego se recorta cada pieza tal cual (ver el apéndice de arte):

```
python3 tools/pixellab.py crop art_src/pixellab/ui/stone_frames_thin.png ui/frame_panel.png 11,11,104,67
python3 tools/pixellab.py crop art_src/pixellab/ui/stone_frames_thin.png ui/frame_button.png 10,103,106,25
```

## Un StyleBoxTexture

Abre `assets/ui/theme.tres` en el inspector. Donde había un **StyleBoxFlat**
para `PanelContainer/panel`, pon un **StyleBoxTexture** nuevo:

- **Texture**: `res://assets/ui/frame_panel.png`.
- **Texture Margin** 12 en los cuatro lados: es lo que mide el marco. Esas
  franjas no se estiran nunca; solo el centro y los lados crecen con el panel.
  Por eso un dibujo de 104x67 vale para el reloj y para el inventario.
- **Axis Stretch** horizontal y vertical en **Tile Fit**: los lados y el centro
  se repiten en vez de estirarse, así que la piedra no se emborrona ni los
  píxeles se vuelven rectángulos.
- **Content Margin** 12 a los lados y 10 arriba y abajo: el hueco entre el
  marco y lo que hay dentro.

Para `Button` lo mismo con `frame_button.png`: márgenes de textura 10 a los
lados y 8 arriba y abajo, **Tile Fit** solo en horizontal (el botón ya tiene la
altura justa) y contenido a 10 y 6. Los tres estados del botón usan **la misma
textura** con otro **Modulate**: `hover` un poco más claro y cálido
(`1.35, 1.25, 1.1`), `pressed` más oscuro (`0.85, 0.82, 0.78`) y con el
contenido un píxel más abajo, para que parezca hundido. El estilo `focus` sigue
siendo un StyleBoxFlat, el recuadro dorado: tiene que verse bien encima de
cualquier marco.

Arranca el juego: el reloj, el HUD, la barra rápida, los botones de la derecha,
el mapa de la esquina, el inventario y el diálogo de salir llevan todos el
marco nuevo.
