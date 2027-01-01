# Apéndice: de dónde sale el arte

En la lección 0 copiaste la carpeta `assets/` y a otra cosa. Este apéndice cuenta
cómo se hizo, por si quieres generar tus propios dibujos. No hace falta para
terminar el curso.

Casi todo el arte es de **[PixelLab](https://pixellab.ai)**, un generador de pixel
art que entiende de personajes en ocho direcciones, de animaciones, de tilesets y
de objetos con varios estados. Lo que devuelve se convierte en las hojas que lee el
juego con `tools/pixellab.py`, un script de Python sin dependencias que está en el
proyecto. Lo poco que no es de PixelLab está dibujado a mano, en texto, por otros
scripts de `tools/`.

Los originales que devuelve PixelLab se guardan en `art_src/`, que no va al
repositorio: son trece megas que el juego nunca carga. Nunca se edita nada en
`assets/` a mano: se regenera desde `art_src/`.

## Todos del mismo tamaño

El cavernícola y todos los aldeanos son personajes de PixelLab en el mismo lienzo
de 48 píxeles, porque son de la misma especie y tienen que medir lo mismo (unos 45
píxeles, sobre casillas de 32). Para un aldeano nuevo: un personaje `v3` de
`size: 48` con la descripción del cavernícola cambiando lo que le hace distinto
(el pelo, la ropa, lo que lleva encima), animado con la plantilla
`walking-8-frames`. El fotograma 0 de esa plantilla es la postura quieta en cada
dirección, que es todo lo que necesita el juego para tenerlo de pie.

```
python3 tools/pixellab.py art_src/pixellab/urko48 Walking villager_20.png \
    east south-east south south-west west north-west north north-east
```

Las ocho direcciones van en filas, en el orden de las agujas del reloj desde el
este, que es el orden de `Player`. Nada se refleja: cada dirección está dibujada.

## El cavernícola

Sus andares son animaciones `v3` («las piernas bien separadas al andar», «sigue
llevando el hacha en la mano»), no la plantilla: la plantilla juntaba la pierna
de atrás con la de delante de perfil y perdía la herramienta en el lado lejano.
Son siete andares apilados: con las manos vacías y con cada herramienta, cada uno
sacado de un *estado* del personaje que lleva esa herramienta.

```
python3 tools/pixellab.py art_src/pixellab/caveman48 \
    walk_v3,walk_v3_tool_0,walk_v3_tool_1,walk_v3_tool_2,walk_v3_tool_3,walk_v3_tool_4,walk_v3_tool_5 \
    player_walk.png --box 6 east south-east south south-west west north-west north north-east
```

`--box 6` recorta la hoja con la caja de los seis primeros andares, para que añadir
el séptimo no mueva ni un píxel de los anteriores.

El saco que lleva a la espalda (lección 44) es **equipo** de PixelLab
(`character_equipment`): tres sacos con `make_item` en la ranura `back` (medio,
lleno, flojo) y cinco cosas asomando por la boca en `shoulders` (madera,
piedra, hierba, pescado, carne), hechas con el saco medio puesto; cada uno
vestido con `dress_animation` sobre `walk_v3`. Se descargan como capas
(`/mcp/characters/<id>/outfit`) a `art_src/pixellab/caveman48_outfit/` y se
recortan sobre el lienzo de las caminatas, con su misma caja, en una hoja de
ocho bloques (el orden de `Player.FLAT`... `POKES`):

```
O=art_src/pixellab/caveman48_outfit/items; A=animations/walk-v3-5e34fb8b
python3 tools/pixellab.py art_src/pixellab/caveman48 \
    walk_v3,walk_v3_tool_0,walk_v3_tool_1,walk_v3_tool_2,walk_v3_tool_3,walk_v3_tool_4,walk_v3_tool_5 \
    player_sack.png --box 6 \
    --layer $O/back-saco-flojo-b2bbeea6/$A,$O/back-saco-692af39e/$A,$O/back-saco-lleno-886109c5/$A,$O/shoulders-asoma-madera-04e6a611/$A,$O/shoulders-asoma-piedra-92c757f4/$A,$O/shoulders-asoma-hierba-f5e2257c/$A,$O/shoulders-asoma-pescado-84a8a60a/$A,$O/shoulders-asoma-carne-0bca250a/$A \
    east south-east south south-west west north-west north north-east
```

Imprime el `offset` de los `Sprite2D` del saco, `(0, -27)`, y en qué filas lo ha
movido (abajo y a un lado) para que case con `player_walk.png`.

La piedra asomando, mirando al sureste, venía con un saco gris y sus correas
pintados encima del saco marrón. Sus nueve fotogramas
(`shoulders-asoma-piedra-.../south-east/frame_00N.png`) están retocados en
`art_src`: borrado todo lo que queda más de una fila por debajo del último
píxel claro de la piedra, que es donde empieza ese saco. No vuelvas a
descargar esa capa sin repetirlo.

La primera fila de las dos hojas (andar hacia el este con las manos vacías) ya no
es la de `walk_v3`, que juntaba las piernas y cambiaba de ropa a mitad del paso:
es otra animación `v3`, `walk_v4_east` ("legs stepping clearly apart, both legs
always visible... same fur hide and outfit in every frame", 8 fotogramas más el
de pie), añadida a la exportación local como carpeta y entrada de
`metadata.json`, y vestida con los ocho objetos (`dress_animation`, solo
`east`; capas en `.../animations/walk-v4-east-b7f3708c`). No se rehace la hoja:
se pegan sus nueve fotogramas en la fila 0 de `player_walk.png`, recortados del
lienzo de 76 en `(11, 13)` y 54x52, y los de cada capa en la fila de su bloque
de `player_sack.png` (0, 8, 16... 56), en `(13, 20)` y 50x36, que son las cajas
que ya tenían esas hojas. La piedra asomando hacia el este volvió a venir con
un saco gris y su correa dibujados alrededor: en sus nueve fotogramas queda solo
la roca, siete filas desde su píxel más alto y hasta tres columnas a su derecha.

Las acciones (golpear, coger, sembrar, talar, picar, pescar, dormir, labrar, no
poder más, entregar, lanzar, y los tres gestos de construir de la lección 90:
poner piedra, dar mazazos, subir paja) van en otra hoja, ocho filas por acción:

```
python3 tools/pixellab.py actions art_src/pixellab/caveman48 player_actions.png \
    raises,bends,crouches,chop_tool,mine_tool,grip_cast,kneels,grip_wait,hoe_tool,strain,offer,throw,build_floor,build_wall,build_roof \
    east south-east south south-west west north-west north north-east
```

La exportación local del cavernícola está retocada a mano: cuando se añade una
animación se copia su carpeta y su entrada de `metadata.json` a la exportación
que ya hay, en vez de descargarla entera otra vez (los fotogramas de las demás
cambiarían). Los de construir son animaciones v3 (`build_floor`: "kneels down
on one knee, lifts a heavy flat grey stone... sets it down firmly", con un
`direction_prompts` propio para el sur, que se quedaba de pie; `build_wall`:
"grips a heavy stone mallet in both hands... pounds it straight down";
`build_roof`: "holds a bundle of golden straw... lifts it high above his head",
con el este pedido otra vez porque la paja apenas se veía). Con el mazo y la
paja en alto la celda creció a 66x66; las filas de antes no cambiaron.

## El suelo

Cada tierra es un *tileset* de PixelLab en el formato de bloques de Godot (12×4
baldosas de 64 píxeles): una cara pobre y una rica, y todas las formas en que la
rica puede tocar a la pobre. Así es como el juego dibuja calvas, claros y manchas
sin repetir nunca el mismo trozo (lección 1).

```
python3 tools/pixellab.py tileset art_src/pixellab/tilesets/tileset_plain.png tileset_plain.png
```

El camino de piedra de la cantera (lección 79) es un tileset Wang de PixelLab
(`create_topdown_tileset`, modo `pro`, de 64 píxeles). Sus dos tierras son
grava pálida (abajo) y losas oscuras (arriba), y sólo se usan las losas. Como
el juego sólo dibuja una cara, `pixellab.py face` repite la baldosa de las
cuatro esquinas de losa en todas las casillas de la disposición de Godot:

```
python3 tools/pixellab.py face art_src/pixellab/tilesets/tileset_road_rock_wang.png 0,192 tileset_road_rock.png
```

Las piedras para cruzar los riachuelos son dos de los 64 candidatos de un
objeto de 32 píxeles ("a few flat wet stepping stones in a row"): una fila
atravesada y otra a lo largo.

```
python3 tools/pixellab.py objects art_src/pixellab/objects fords.png stepping_stones_across stepping_stones_up
```

La cascada (lección 81) es una imagen `create_image_pro` de 64x32 ("a low
wide waterfall seen in a top-down RPG: a short band of blue water pouring over
a ledge... fills the full width from the left border to the right border, no
rocks, no pillars, no pool"), el candidato 19 de 25, animada con
`animate_image` ("the water sheet pours steadily downward... white foam at the
bottom churning and splashing, seamless loop"), nueve fotogramas. Los
fotogramas se guardan en `art_src/pixellab/objects/waterfall_curtain/` con la
forma de un objeto exportado, para que `objects` la lea. Las de antes, de 48 y
de 64 píxeles (`waterfall`, `waterfall_wide`), tenían pilares de roca y una
poza cuadrada, y se guardan como historia.

```
python3 tools/pixellab.py objects art_src/pixellab/objects waterfall.png "waterfall_curtain@flowing"
```

Las cuevas (lección 85) son un tileset `pro` de 64 píxeles ("dark cave
floor of packed grey-brown earth with small pebbles and gravel" abajo, "solid
dark cave rock wall seen from above, rough craggy grey-brown stone" arriba),
usado como hoja Wang de dieciséis baldosas: su versión en formato de Godot
venía remuestreada al doble y no se podía reducir limpia. La boca es un objeto
de 96 píxeles, el primero de cuatro candidatos ("dark cave mouth entrance in a
rocky grey hillside, a large black opening framed by rough boulders").

```
python3 tools/pixellab.py crop art_src/pixellab/tilesets/tileset_cave_wang.png tileset_cave.png 0,0,256,256
python3 tools/pixellab.py objects art_src/pixellab/objects cave_mouth.png cave_mouth
```

El emblema de la productora (lección 84) es un objeto de 96 píxeles, vista de
lado ("front view emblem of a cheerful bearded caveman's head and shoulders,
both forearms raised at his sides with open palms facing up... like a weighing
scale"), el primero de cuatro candidatos, animado en v3 con ocho fotogramas
("alternately raises and lowers his two open palms like a weighing scale").

```
python3 tools/pixellab.py objects art_src/pixellab/objects ui/sixseven.png "sixseven_emblem@alternately"
```

Los maestros trabajando en su banco (lección 82) son una animación v3 de una
sola dirección de cada personaje, `work`, de ocho fotogramas más el de pie,
descrita por su oficio ("sawing wood with a long saw held in both hands...",
"raising a stone hammer high above the head...", etc.). Las de espaldas se
pidieron con golpes grandes, porque los gestos pequeños no se veían.

La de Urko se rehízo: la primera no parecía de carpintero. La nueva,
`work_adze` ("a carpenter shaping wood... gripping a short wooden adze with a
stone blade, he raises it to shoulder height and chops down hard"), empieza
con cinco fotogramas de pie; `--pick` se queda con el de reposo, la azuela
alzándose y el golpe, este repetido al final para que, de ida y vuelta, el
golpe se sostenga.

```
python3 tools/pixellab.py art_src/pixellab/urko48_work work_adze villager_20_work.png east --pick 0,4,5,5,6,7,8,8,8
python3 tools/pixellab.py art_src/pixellab/tarsa48_work work villager_21_work.png north
```

Dormidos en su cuarto (lección 86): otra animación v3 de cada uno, hacia el
este, "lies down on his side on the ground and falls asleep"; Urko, Ameka y
Ruma se quedaban agachados y se pidieron otra vez como `sleep_flat` ("lies
completely flat on the floor on his side, body fully horizontal"). Se usan
los tres últimos fotogramas.

```
python3 tools/pixellab.py art_src/pixellab/urko48_work sleep_flat villager_20_sleep.png east --pick 6,7,8
python3 tools/pixellab.py art_src/pixellab/tarsa48_work sleep villager_21_sleep.png east --pick 6,7,8
```

## Los objetos

Árboles, rocas, arbustos, flores, la hoguera, los puentes, los cultivos y las
casas son *objetos* de PixelLab de una dirección. Lo importante es que un objeto
puede tener **estados**: la roca entera y la roca rota a golpes, el árbol y su
tocón, la casa terminada y la casa a medias. Los estados se piden sobre el mismo
lienzo, así que todos encajan uno encima del otro.

Las casas se pidieron al revés: primero la terminada, y luego cada etapa quitándole
una cosa («quita el tejado», «quita las paredes»). Así todas son la misma casa.

```
python3 tools/pixellab.py objects art_src/pixellab/objects house.png \
    "home_00&home_01&home_02&...&home_12"
```

`&` pone una pieza en el mismo lienzo que la anterior; `+` en el siguiente hueco de
la fila; `@palabra` coge la animación cuyo nombre contiene esa palabra. El script
alinea cada pieza sobre su base y dice el `offset` que hay que poner al
`Sprite2D` (o la `BASE` si el nodo se dibuja él solo).

Los cuatro hallazgos que crecen (lección 43) son los mismos objetos que ya
pintaban los encargos, animados como los árboles y la roca: el tejo con
`swaying`, `shaking` y `tips`; el pino resinero con `sway` y `shaken`; el
lino con `swaying`; y la obsidiana con `shakes` y tres estados de desgaste
(`create_object_state`: «agrietada», «partida», «un montón de esquirlas»). Son
cuatro filas más al final de `props.png`, así que las once de antes salen
idénticas:

```
python3 tools/pixellab.py objects art_src/pixellab/objects props.png ... \
    "tree_yew@swaying+tree_yew@shaking+tree_yew@tips" "tree_resin@sway+tree_resin@shaken" \
    "flax@swaying" "obsidian+obsidian@shakes&obsidian_worn_1&obsidian_worn_2&obsidian_worn_3"
```

El primer pino resinero tenía la resina en gotas claras y brillantes, y al
animarlo PixelLab las hacía parpadear y saltar como chispas: parecía que el
árbol ardía. El de ahora es un estado del mismo objeto (`create_object_state`:
«vetas largas de resina ámbar, opacas, sin brillos ni gotas sueltas») animado
de nuevo; las animaciones se llaman `sway` y `shaken` porque así las cortó
PixelLab. El antiguo queda en `tree_resin_glowing`, como historia.

La valla, el cartel y el banco de Ruma se pidieron otra vez en un lienzo de
48 px, con cuerdas y sombreado como el resto. Un primer intento a 64 px
quedaba bonito pero demasiado grande: un tramo de valla ocupaba dos celdas.
La valla de arriba abajo es un estado de la de través (`create_object_state`:
«girada 90 grados, un poste abajo, el otro justo encima, los travesaños en
vertical»): la primera que se pidió iba en diagonal y no cerraba el lado de la
casilla. La antigua queda en `work_fence_v_diagonal`, como historia.

Las habitaciones son `create_room` de PixelLab: una pintura de 256×256 con
paredes, suelo y muebles. Como la pintura no sabe qué se puede atravesar, los pies
de los muebles se marcan a mano en `Interior.ROOMS`.

Los almacenes se ven vacíos, con un poco o llenos (lección 32). Los dibujos
vacíos y a medias son el rincón del almacén repintado con
`inpaint_image_pro_flash`, y `pixellab.py stores` los pone en fila con el
lleno:

```
D=art_src/pixellab/stores; P="python3 tools/pixellab.py stores $D"
$P assets/interior/carpentry.png interior/carpentry_store.png 8,76,72,96 carpentry_empty carpentry_half room
$P assets/interior/stoneyard.png interior/stoneyard_store.png 160,36,88,96 stoneyard_empty stoneyard_half room
$P assets/interior/granary.png interior/granary_store.png 8,36,80,140 granary_empty granary_half room
$P assets/interior/fishery.png interior/fishery_store.png 8,92,64,104 fishery_empty "fishery_empty+room@0,56,64,48" room
$P assets/interior/smokehouse.png interior/smokehouse_store.png 56,32,168,48 smokehouse_empty "smokehouse_empty+room@0,0,60,48" room
$P assets/interior/hut.png interior/cantina_store.png 128,28,72,56 room hut_half hut_full
```

Los almacenes que guardan dos cosas tienen un segundo montón (lección 47): un
trozo de suelo vacío al lado, recortado con algo de margen (96x96) y repintado
dentro del corte con un poco y con mucho; el vacío es la habitación:

```
$P assets/interior/carpentry.png interior/carpentry_oak.png 60,112,56,56 room carpentry_oak_half carpentry_oak_full
$P assets/interior/carpentry.png interior/carpentry_yew.png 140,128,56,56 room carpentry_yew_half carpentry_yew_full
$P assets/interior/stoneyard.png interior/stoneyard_obsidian.png 132,60,44,48 room stoneyard_obsidian_half stoneyard_obsidian_full
$P assets/interior/stoneyard.png interior/stoneyard_resin.png 48,176,44,48 room stoneyard_resin_half stoneyard_resin_full
$P assets/interior/granary.png interior/granary_herb.png 72,156,48,48 room granary_herb_half granary_herb_full
$P assets/interior/granary.png interior/granary_flax.png 20,176,48,48 room granary_flax_half granary_flax_full
```

Los pictogramas de los bocadillos son objetos pedidos con dos pictogramas ya hechos
como referencia de estilo, para que todos parezcan pintados en la misma pared:

```
python3 tools/pixellab.py objects art_src/pixellab/glyphs ui/glyphs.png \
    "house&wood&stone&herb&plot&arrow&plus&axe&pick&hoe&rod&fire&sleep&energy&full&tired&spear&meat&hello&bag&store&fist&oak&obsidian&flax&resin&yew&stamina&hunger&roast_meat&roast_fish&drowsy&paws&fossil"
```

El roble se pidió igual (un objeto de una dirección a 32 px, con la madera y la
piedra como referencia, eligiendo un candidato más oscuro que la madera). La
obsidiana, el lino, la resina y el tejo son el dibujo de su icono de encargo, copiado a
`art_src/pixellab/glyphs/<nombre>/rotations/<nombre>.png`. La cara de cansado
(`tired`) es otro objeto de una dirección a 32 px, con dormir y madera como
referencia: una cara ocre despeinada, con ojeras y una gota de sudor. Los seis
últimos (lección 87) se pidieron juntos, con la energía y dormir como
referencia: el pie que corre, el cuenco vacío, la carne y el pescado al fuego,
el ojo con sueño y las huellas.

## El puntero

Una punta de flecha de pedernal, un objeto de una dirección a 32 px (se eligió
uno de los candidatos), recortado como los demás objetos:

```
python3 tools/pixellab.py objects art_src/pixellab/objects ui/cursor.png cursor
```

## Los marcos

Un panel de madera gris atado con cuerda, un botón de tabla lisa y uno de
cerrar con una vuelta de cuerda en cada punta: tres hojas de PixelLab
(`create_ui_asset`, pedidas sobrias: pardos y grises apagados; la de cerrar, con
la de botones como referencia de estilo) recortadas pieza a pieza. `--rope` tiñe
solo la cuerda:

```
python3 tools/pixellab.py crop art_src/pixellab/ui/sober_frames.png ui/frame_panel.png 7,10,117,76 --rope 190,120,58
python3 tools/pixellab.py crop art_src/pixellab/ui/sober_buttons.png ui/frame_button.png 10,10,111,23
python3 tools/pixellab.py crop art_src/pixellab/ui/close_buttons.png ui/frame_close.png 10,9,112,25 --rope 190,120,58
```

El bocadillo (lección 53) es otra hoja de `create_ui_asset`: una losa de
arenisca con el borde cincelado y un pico abajo, pedida con el panel como
referencia de estilo. `balloon` la corta en dos: la losa, con el trozo de borde
que rompe el pico arreglado (para estirarla sin estirar el pico), y el pico
aparte con ese trozo de borde:

```
python3 tools/pixellab.py balloon art_src/pixellab/ui/speech_balloon.png ui/balloon.png ui/balloon_tail.png 84,72,90,55 123,123,13,11
```

## Lo que está dibujado a mano

Hay dibujos pequeños que es más fácil poner píxel a píxel que pedir y limpiar:

- **La fuente**: `python3 tools/make_font.py` dibuja las letras de `assets/ui/font.png`.
- **Algunos iconos** (el pez, la caña, la azada, la lanza):
  `python3 tools/make_icons.py`, una fila de texto por fila de píxeles.
- **Un dibujo por material**: los bocadillos usan los pictogramas y el marcador
  los iconos, y cada material tiene que ser el mismo dibujo en los dos sitios.
  `godot --headless --script res://tools/share_icons.gd` copia el elegido sobre
  el otro (la madera, la carne, el roble, la obsidiana, el lino, la resina y el tejo, de los pictogramas; la
  hierba, de los iconos).
  Hay que repetirlo después de regenerar cualquiera de los dos.
- **El mapa**: `godot --headless --script res://tools/draw_map.gd` lo dibuja desde el
  propio mundo (lección 27). Hay que repetirlo cada vez que cambia la geografía.

Y en el juego, mucho de lo pequeño no es imagen sino código que dibuja: las barras,
el reloj, los bocadillos, los números de los bocadillos, el brillo del fuego.

## La música y los sonidos

Un PNG generado no es un sprite, pero un mp3 generado sí es música: Godot importa
`.mp3` y `.ogg` tal cual y los ficheros van directos a `assets/audio/`.

El tema del menú es una **pieza**, con principio y final, y salió de
[Suno](https://suno.com) con *Instrumental* activado. Las cuatro camas de ambiente
(llanura, bosque, piedra, agua) tienen que **repetirse sin que te des cuenta**, y
salieron de [Stable Audio](https://stableaudio.com), que está entrenado en bucles.
Lo que más se nota si falta al pedirlas: sin fundido de entrada ni de salida (el
fundido lo hace el juego), sin gancho melódico ni subida, e instrumentos de la
época (tambores de marco, flauta de hueso, sonajas, un bordón grave).

Los efectos se recortan, se les quita el silencio de los extremos y se igualan de
volumen con `python3 tools/import_audio.py`.

## Si prefieres no generar nada

Hay bibliotecas de arte libre con tilesets cenitales listos:
[Kenney](https://kenney.nl/assets) (dominio público) y
[OpenGameArt](https://opengameart.org/) son los sitios habituales.

El taller de Ruma son estados del granero (lección 33), y sus obras,
`create_map_object` de 48 píxeles con iconos de `create_image_pixen` a 24. El
taller acabado se salía del lienzo por los lados: `inv_3w` es ese dibujo
centrado en 192 píxeles con los márgenes repintados por
`inpaint_image_pro_flash` (el cartel y la barandilla). Con la cantería acabada
se hizo lo mismo (`cant_6w`, a 224). El primer intento dejaba los aleros
deshilachados y el cobertizo cortado; el que vale pide en la descripción lo que
falta, «el alero acaba limpio en una tabla, con un poste de esquina sobre el
muro de piedra; el cobertizo de la derecha sigue y acaba en su propio poste», y
repinta solo 36 píxeles a cada lado (los 4 del borde cortado incluidos):

```
python3 tools/pixellab.py objects art_src/pixellab/objects stoneyard.png "home_00&cant_1&cant_2&cant_3&cant_4&cant_5&cant_6w"
```


La cantina de Brak (lección 30) es otro estado de la casa acabada
(`create_object_state`: «la cocina del pueblo, mismo tamaño y misma puerta,
muros de piedra con barro, una chimenea de piedra, ollas y cestos al pie de la
pared»), y sus muros sin techo, un estado de la cantina. El suelo es el de la
casa (`home_04`):

```
python3 tools/pixellab.py objects art_src/pixellab/objects cantina.png "home_00&home_04&coc_2&coc_3"
```

```
python3 tools/pixellab.py objects art_src/pixellab/objects inventor.png "home_00&inv_1&inv_2&inv_3w"
python3 tools/pixellab.py objects art_src/pixellab/objects works.png work_fence_h work_fence_v work_sign work_bench work_trap
python3 tools/pixellab.py objects art_src/pixellab/objects ui/works_icons.png icon_fence icon_sign icon_bench icon_trap
```

El oso de Dako (lección 34) es un personaje cuadrúpedo de PixelLab (la
plantilla del oso, a 64 píxeles), con sus ocho direcciones quieto y la
animación de andar; la trampa es la quinta obra:

```
python3 tools/pixellab.py art_src/pixellab/bear64 rotations,walk critter_bear.png east south-east south south-west west north-west north north-east
```

El homoterio (lección 87) es otro cuadrúpedo, en modo *pro*: la plantilla del
león a 92 píxeles, con el oso como `style_character_id` ("a prehistoric
scimitar-toothed cat... two long flat sabre fangs"). Su hoja tiene tres
bloques: quieto, `walk-8-frames` y `running-8-frames`. Las carreras y el
andar agachado del cavernícola son animaciones v3 suyas (`run_v3`, `sneak_v3`),
añadidas a mano a la exportación local `caveman48`:

```
python3 tools/pixellab.py art_src/pixellab/homotherium92 rotations,walk,run critter_homotherium.png east south-east south south-west west north-west north north-east
python3 tools/pixellab.py art_src/pixellab/caveman48 run_v3 player_run.png east south-east south south-west west north-west north north-east
python3 tools/pixellab.py art_src/pixellab/caveman48 sneak_v3 player_sneak.png east south-east south south-west west north-west north north-east
```

Los iconos de las barras son objetos de una dirección a 16 px, sin
referencia de estilo, elegidos entre los candidatos:

```
for n in energy stamina hunger sleep; do python3 tools/pixellab.py objects art_src/pixellab/objects ui/bar_$n.png bar_$n; done
```

Los iconos de los asados (lección 88) son los pictogramas `roast_fish` y
`roast_meat`, copiados a `art_src/pixellab/objects/icon_roast_*` y recortados:

```
python3 tools/pixellab.py objects art_src/pixellab/objects ui/icon_dish_4.png icon_roast_fish
python3 tools/pixellab.py objects art_src/pixellab/objects ui/icon_dish_5.png icon_roast_meat
```

El mercado (lección 89): los tres puestos son objetos de una dirección
(`stall_shells`, `stall_amber`, `stall_hides`), y el fósil y las cuatro cosas
que se venden son objetos de 32 px elegidos entre los candidatos (las
sandalias se pidieron dos veces, porque las primeras salían sobre una losa).
El fósil, copiado a `art_src/pixellab/glyphs/fossil`, es también el último
pictograma. Los mercaderes son personajes v3 a 48, solo de pie:

```
python3 tools/pixellab.py objects art_src/pixellab/objects market.png stall_shells stall_amber stall_hides
python3 tools/pixellab.py objects art_src/pixellab/objects ui/market_goods.png "fossil&good_waterskin&good_fang&good_firestone&good_sandals"
python3 tools/pixellab.py art_src/pixellab/trader_shells48 rotations trader_0.png east south-east south south-west west north-west north north-east
python3 tools/pixellab.py art_src/pixellab/trader_amber48 rotations trader_1.png east south-east south south-west west north-west north north-east
python3 tools/pixellab.py art_src/pixellab/trader_hills48 rotations trader_2.png east south-east south south-west west north-west north north-east
```

El mamut de Tarsa (lección 35) es un `create_map_object` de 144×128, el
esqueleto entero, y `create_object_state` suyos, uno por hueso: cada uno
pedido como el siguiente con un hueso menos (sin colmillos, sin cráneo, sin
las costillas de delante, sin costillas, solo patas y cadera, las cuatro patas,
tres, dos, una, la piedra sola); los huesos, dos objetos de 48 y un icono de
`create_image_pixen`:

```
python3 tools/pixellab.py objects art_src/pixellab/objects statue.png "mammoth_plinth&mammoth_1&mammoth_2&mammoth_3&mammoth_legs&mammoth_5&mammoth_6&mammoth_7&mammoth_noskull&mammoth_9&mammoth_full"
python3 tools/pixellab.py objects art_src/pixellab/objects bones.png bones_a bones_b
python3 tools/pixellab.py objects art_src/pixellab/objects ui/icon_bone.png icon_bone
```

La admiración de quien tiene un encargo para ti (lección 50) es un
`create_image_pixen` de 16×16, «un signo de admiración grueso, ocre, con un
lado más oscuro y contorno negro»:

```
python3 tools/pixellab.py objects art_src/pixellab/objects ui/icon_beckon.png icon_beckon
```

La nube del aldeano enfadado (lección 63) es otro `create_image_pixen`, de
24×24: «una nube de tormenta gris oscura, enfadada, con un rayo rojo en zigzag
debajo, contorno negro»:

```
python3 tools/pixellab.py objects art_src/pixellab/objects ui/icon_angry.png icon_angry
```

Los iconos de los botones del menú (lección 29) son cuatro `create_image_pixen`
de 24×24: dos pedernales echando chispa (nueva partida), un bastón con un hatillo
(continuar), una tablilla de piedra con signos (instrucciones) y la boca de una
cueva tapada con una piel (salir):

```
for n in play continue help quit; do python3 tools/pixellab.py objects art_src/pixellab/objects ui/icon_menu_$n.png icon_menu_$n; done
```

El de guardar del menú de Esc (lección 60) es uno más, de 24×24: «una vasija
de barro pequeña y redonda, sellada con una tapa de piel atada con cordel».
Antes se probó un palo de muescas, que salió demasiado fino para leerse:

```
python3 tools/pixellab.py objects art_src/pixellab/objects ui/icon_menu_save.png icon_menu_save
```

Las pestañas de las instrucciones y su botón de volver (lección 67) son tres
más, de 20×20: «una losa de piedra gris pequeña con una mano de ocre roja
pintada» (teclas), «una losa de piedra gris pequeña con una gran interrogación
tallada» (preguntas) y «un solo palo con punta de sílex, doblado en U, que
vuelve a la izquierda» (volver). La primera flecha salió como dos flechas
cruzadas:

```
for n in keys faq back; do python3 tools/pixellab.py objects art_src/pixellab/objects ui/icon_menu_$n.png icon_menu_$n; done
```

La barra de desplazamiento de las preguntas tiene como agarre un palo gris con
una ligadura de cuerda ocre cerca de cada punta (`create_image_pixen` de 32×64).
El tema (`theme.tres`) estira el centro y deja las dos puntas con su cuerda
(17 píxeles arriba y abajo); el carril es una ranura oscura lisa, porque los
carriles dibujados salieron o demasiado marrones o con una grieta:

```
python3 tools/pixellab.py objects art_src/pixellab/objects ui/scroll_grabber.png scroll_grabber
```

Los iconos de las herramientas de maestro (lección 36) son cinco
`create_image_pixen` de 24×24, uno por herramienta:

```
for n in axe pick rod hoe spear; do python3 tools/pixellab.py objects art_src/pixellab/objects ui/icon_${n}_master.png icon_${n}_master; done
```

Los sacos de Bruk (lección 55) son dos `create_image_pixen` de 24×24 sin fondo,
de lado y con contorno negro: «un saco pequeño de lino tejido, atado al cuello
con un cordel, medio lleno» y «un saco grande de lino abultado, lleno hasta
arriba, atado con un cordel grueso y con un remiendo de cuero»:

```
for n in 15 20; do python3 tools/pixellab.py objects art_src/pixellab/objects ui/icon_sack_$n.png icon_sack_$n; done
```

El pez que salta (lección 38) es un `create_1_direction_object` de 32 píxeles,
«una trucha plateada de perfil, curvada como saltando fuera del agua», con una
animación `v3` de ocho fotogramas coleteando en el sitio:

```
python3 tools/pixellab.py objects art_src/pixellab/objects fish.png "fish_leap@wriggle"
```
