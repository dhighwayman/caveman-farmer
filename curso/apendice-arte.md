# Apéndice: de dónde sale el arte

En la lección 0 copiaste los PNG y a otra cosa. Este apéndice cuenta cómo se
hicieron, por si quieres generar los tuyos. No hace falta para terminar el
curso.

Todo el arte del juego se generó con **Nano Banana** (el modelo de imagen de
Google) y se procesó con `tools/import_art.py`, un script de Python sin
dependencias que está en el proyecto terminado.

## Por qué hace falta procesarlo

Un generador de imágenes no te da sprites listos. Da PNG de 1400 píxeles con
problemas muy concretos, y los mismos cada vez:

**El fondo transparente no es transparente.** Si pides fondo transparente, te
devuelve el damero gris de Photoshop *pintado en los píxeles*. La imagen es 100%
opaca.

**La paleta acaba dibujada.** Si le pasas una lista de colores hexadecimales, hay
una probabilidad alta de que te la dibuje como leyenda con muestras y etiquetas
en un lado de la imagen.

**Nada tiene el tamaño que pides.** Pides tiles idénticos y salen de anchos
distintos. Pides proporción 2:1 y sale 1,85:1.

**Nada es realmente seamless.** Por mucho que insistas en que la textura tiene
que repetirse sin costura, el patrón se rompe en el borde.

## Qué hace el script

Los comandos, todos sobre imágenes que dejas en `art_src/`:

```
python3 tools/import_art.py inspect   art_src/foo.png   # ¿qué ha encontrado?
python3 tools/import_art.py character art_src/foo.png
python3 tools/import_art.py crops     art_src/foo.png
python3 tools/import_art.py actions   art_src/foo.png   # golpear, coger, sembrar
python3 tools/import_art.py long      art_src/foo.png   # descansar, esperar
python3 tools/import_art.py props     art_src/foo.png   # árboles, menas, arbustos
python3 tools/import_art.py tiles     art_src/foo.png   # arte isométrico
python3 tools/import_art.py ground    art_src/foo.png   # arte cenital plano
python3 tools/import_art.py terrain   art_src/foo.png   # ...el de las otras zonas
python3 tools/import_art.py house     art_src/foo.png   # suelo, pared y paja
python3 tools/import_art.py icons     art_src/foo.png   # iconos del HUD
python3 tools/import_art.py edges                       # sin imagen: ver abajo
```

`house` es el único que saca **más piezas que paneles**: de las tres del dibujo
(losas, troncos apilados, paja con su caballete) salen tres texturas, y la del
tejado se recorta a un lado del caballete en vez de por el medio. La lección 13
cuenta por qué, y lo que pasó al intentar sacar el caballete también.

Todos llevan por defecto el tamaño que usa este juego, así que una llamada pelada
reproduce el fichero que hay en `assets/`. Los tamaños solo se pasan a mano cuando
quieres cambiar la escala del mundo:

```
python3 tools/import_art.py tiles art_src/foo.png 32       # lado del tile
python3 tools/import_art.py props art_src/foo.png 80 6    # alto de celda, columnas
```

Las técnicas que resuelven los cuatro problemas de arriba:

**Recorte del fondo por inundación.** Se toman muestras del borde de la imagen
para aprender de qué tonos es el fondo, y se rellena hacia dentro desde los
bordes. Funciona con damero, con negro o con blanco sin cambiar nada. Y a
diferencia de aplicar un umbral a toda la imagen, no puede comerse los contornos
oscuros que están *dentro* de un sprite, porque solo alcanza lo que está conectado
con el exterior.

**Anclaje por partes, no por caja.** Los fotogramas se centran por el centroide
de cabeza y hombros en el caso del personaje (si los centraras por su caja, los
brazos al balancearse desplazarían el cuerpo) y por la base del tallo en el caso
de las plantas (que se ensanchan al crecer).

**Reconstrucción de la geometría en los tiles isométricos.** El generador se negó
sistemáticamente a dibujar un rombo plano: devolvía losas 3D con pared lateral.
Da igual, porque la cara superior de un tile isométrico *es* un cuadrado del
mundo, solo que dibujado girado. El script localiza los vértices del rombo y lo
des-rota. Los tiles cuadrados del suelo del campo salieron así.

**Costura forzada.** Se desplaza una copia de la textura media casilla, lo que
pone su centro justo donde estaba la costura, y se funde hacia ella solo en un
margen del 25%. Los bordes opuestos acaban siendo columnas contiguas del
original, que encajan solas. El centro no se toca, así que sigue nítido.

**Agrupar por cercanía, no por huecos.** Para una hoja de fotogramas en rejilla
basta partir por las filas y columnas vacías. Para una fila de objetos sueltos no:
la copa del árbol vuela por encima de la pila de leños que tiene al lado, así que
no hay ninguna columna vacía entre los dos y llegan como un solo fotograma. `props`
mete los píxeles opacos en una rejilla gruesa de 16 píxeles y une las celdas que
se tocan,
que es una forma barata de dilatar la silueta. Lo que agrupa pasa a ser **la
distancia entre píxeles**, no cómo se alinean las cajas: tres guijarros a cinco
píxeles siguen siendo un objeto, y el árbol y los leños, lejos en línea recta, no.

**Cuantización a paleta.** La que más se nota, y la que menos se ve venir, porque
el arreglo parece una pérdida de información. Promediar un original de 1400
píxeles hasta 30 deja casi cada píxel de un color ligeramente distinto: medido en
la hoja de recursos de este juego, 2250 píxeles opacos salían con **1818 colores
distintos**. Ni una superficie plana en todo el sprite, así que se ve blando por
muchos píxeles que le pongas — el problema no era la resolución. Un *median cut* a
24 tonos devuelve las manchas planas con las que estaba dibujado y las formas
aparecen de golpe. Una sola paleta por hoja, no una por fotograma, para que un
ciclo de andar no titile y los seis recursos vivan en el mismo mundo.

**Contorno redibujado.** El original lleva contornos, pero a estas reducciones se
promedian y desaparecen, y sin ellos un sprite se disuelve sobre un suelo de tono
parecido. Se vuelve a dibujar un borde de un píxel con un tono oscurecido de la
propia paleta del sprite. Los tiles se cuantizan pero **no** se contornean: un
borde alrededor de cada casilla es justo la rejilla oscura que `strip_border`
existe para quitar.

**Tiles de transición calculados, no dibujados.** El único comando sin imagen de
entrada es `edges`, y por una razón de fondo: una transición entre dos materiales es
direccional (cuatro lados y cuatro esquinas por frontera), y sobre todo **tiene que
encajar al píxel** con los tiles que ya existen. Un generador no puede dibujar algo
que cuadre con una imagen que no ha visto. Así que se calculan: se copia el vecino
desde las *mismas coordenadas* — eso es lo que hace que encaje — con un límite que
serpentea, y tres serpenteos distintos por borde para que la frontera no delate su
periodo cada 32 píxeles. Está contado con los tropiezos en la
[lección 11](11-orilla-y-linde.md).

**Escala compartida o escala individual, según para qué.** `props` y `character`
escalan todos los fotogramas por un mismo factor, porque ahí el tamaño relativo
*es* información: un árbol tiene que empequeñecer a un guijarro. `icons` hace lo
contrario y escala cada uno por su cuenta para que llene su celda, porque un
guijarro dibujado a su tamaño real al lado de un número no se vería.

## Los prompts

El patrón que funcionó, tras varios intentos:

- **Adjunta imágenes de referencia** de lo que ya tengas. Vale mucho más que
  describir la paleta con hexadecimales, y de paso evita que te dibuje la leyenda.
- **Pide fondo negro puro**, no transparente. Es más fácil de recortar limpiamente
  que un damero, y el script lo maneja igual.
- **Prohíbe explícitamente lo que no quieres**: «no checkerboard, no colour
  swatches, no legend, no labels, no text».
- **Da ejemplos numéricos concretos.** «Exactamente el doble de ancho que de alto»
  lo ignoraba; «si mide 400 de ancho debe medir exactamente 200 de alto» ya no.
- **Para texturas repetibles, define qué significa**: que el borde izquierdo
  continúe en el derecho y el superior en el inferior.
- **Prohíbe el degradado** en tiles de suelo. Un sombreado de esquina a esquina se
  repite en cada casilla y dibuja una rejilla visible sobre todo el campo.
- **Pide separación entre fotogramas de todas formas.** Aunque `props` agrupe por
  cercanía, cuanto más aire haya entre objetos menos hay que afinar nada.

Los prompts de los primeros lotes están en el historial del proyecto. Los tres de
las lecciones 8 y 10 van aquí enteros, porque son los que mejor enseñan el patrón.

### Los recursos del campo (`props.png`)

> Top-down pixel art game sprites, viewed from a high three-quarter angle, in the
> same style, palette and lighting as the attached reference images.
>
> Draw exactly six separate objects in one horizontal row, left to right, in this
> order:
> 1. a broadleaf tree with a thick brown trunk and a rounded green canopy
> 2. a small stack of two cut logs lying on the ground, pale end grain showing
> 3. a boulder of grey rock with pale mineral veins running through it
> 4. three small loose grey pebbles
> 5. a round leafy bush covered in small red berries
> 6. the same bush stripped bare: berries gone, sparse leaves, twigs showing
>
> Relative sizes matter and must be exact. The tree is by far the tallest. If the
> tree is 400 pixels tall, then the bush is about 130 pixels tall, the stripped
> bush about 110, the boulder about 120, the log stack about 90 and the pebbles
> about 60. Do not scale them all to the same height.
>
> All six stand on the same invisible ground line: the bottom of every object sits
> on one horizontal line across the image.
>
> Background: pure solid black (#000000) everywhere, including between the
> objects. Leave a black gap of at least 80 pixels between neighbouring objects so
> that none of them touch or overlap. No shadow under the objects, no ground
> plane, no grass, no horizon.
>
> No checkerboard, no transparency pattern, no colour swatches, no legend, no
> labels, no text, no numbers, no watermark, no frame, no border. Nothing in the
> image except the six objects on black.
>
> Crisp pixel art with hard edges and a limited palette. No soft airbrushed
> gradients, no glow, no blur.

Las dos cosas que hacen falta ahí y que no son obvias: **las alturas relativas
con números**, porque el modelo por defecto dibuja los seis del mismo tamaño y el
script conserva la proporción que le des; y **la línea de suelo común**, porque el
anclaje mira el 20% inferior del fotograma.

Lo del hueco de 80 píxeles se pidió y no se cumplió, y es instructivo por qué: el
modelo mide la distancia entre los objetos *a la altura donde están*, y la copa del
árbol vuela por encima del hueco. Se puede insistir, o se puede arreglar en el
importador, que es lo que se hizo — de ahí el agrupado por cercanía de arriba.

### Los iconos del contador (`icons.png`)

> Three pixel art icons in one horizontal row, left to right, in the same style
> and palette as the attached reference images:
> 1. a single cut log seen from the side, with the pale end grain showing
> 2. a single grey rock
> 3. a sprig of green herb with three leaves and one small red berry
>
> Each one is a bold, chunky, readable silhouette, because it will be shown at
> 16x16 pixels next to a number. Keep the detail minimal.
>
> Draw the three at roughly the same size: if the log is 300 pixels wide, the rock
> and the sprig should each fit inside a box of about 300 by 300 pixels.
>
> Background: pure solid black (#000000). Leave a black gap of at least 100 pixels
> between icons so they never touch. No shadows.
>
> No checkerboard, no transparency pattern, no colour swatches, no legend, no
> labels, no text, no numbers, no watermark, no frame. Nothing but the three icons
> on black.
>
> Crisp pixel art, hard edges, limited palette, no gradients, no glow, no blur.

Aquí el orden **sí** importa y el tamaño relativo **no**, justo al revés que
arriba: el script nombra los ficheros por posición (`icon_wood`, `icon_stone`,
`icon_herb`) y luego escala cada icono para que llene su celda.

Y aquí sí aparece la marca del generador. Por mucho que el prompt la prohíba,
Gemini estampa su destello de cuatro puntas en la esquina inferior derecha, en un
gris de 77 exacto en los tres canales. Es opaco, así que el recorte del fondo no lo
toca y llega como una figura más. `icons` sabe cuántos iconos espera, y como las
figuras vuelven ordenadas de izquierda a derecha, el destello es siempre la última:
sobra, se descarta y lo dice por pantalla. En la hoja de recursos no hace falta
nada, porque ahí el destello salió lo bastante apagado como para que el recorte del
fondo se lo llevara solo.

### Las acciones del cavernícola (`player_act.png`)

> Pixel art sprite sheet of the SAME caveman character as in the attached reference
> image, in the same style, palette, proportions and lighting. He is bare-handed,
> seen from the same high three-quarter side view, facing right.
>
> Draw 12 frames in 3 rows of 4, left to right, top to bottom.
>
> Row 1 - SWING, bringing both fists down onto something in front of him:
>   1. standing, both arms raised high above his head, leaning back slightly
>   2. arms coming down, torso starting to bend forward
>   3. impact: arms fully down and forward at knee height, torso bent, one foot
>      forward and braced
>   4. recovering, arms halfway back up, torso straightening
>
> Row 2 - PICK, bending down to pick something off the ground:
>   1. standing, starting to lean forward
>   2. bent over, one arm reaching down towards the ground
>   3. crouched low, hand at ground level, closing on the object
>   4. standing back up, holding the object against his chest
>
> Row 3 - PLANT, crouching to press a seed into the soil:
>   1. standing, starting to crouch
>   2. crouched on one knee, one hand reaching towards the ground
>   3. crouched, both hands pressing down at ground level
>   4. standing back up, brushing his hands together
>
> In every frame his feet stay in the same place on the ground, and he is the same
> height whenever he is standing, so the sprite does not drift between frames.
> Within each row the bottom of his feet sits on one common horizontal line.
>
> All 12 poses are the same character at exactly the same scale as the reference: if
> he is 250 pixels tall standing in the reference, he is 250 pixels tall standing in
> the first frame of every row.
>
> Background: pure solid black (#000000) everywhere, including between the frames.
> Leave a black gap of at least 60 pixels between neighbouring frames, both
> horizontally and vertically, so that no two frames touch. No shadows, no ground
> plane, no horizon.
>
> No checkerboard, no transparency pattern, no colour swatches, no legend, no
> labels, no text, no numbers, no watermark, no frame borders, no grid lines.
> Nothing in the image except the 12 poses on black.
>
> Crisp pixel art with hard edges and a limited palette. No soft airbrushed
> gradients, no glow, no blur.

Tres cosas de este prompt que salieron bien y merecen copiarse:

**La rejilla explícita.** «12 frames in 3 rows of 4» más el orden «left to right,
top to bottom» sale exactamente en ese orden, que es el que `Vframes = 3` espera.

**Describir cada pose por separado**, numerada. Pedir «una animación de golpear»
devuelve cuatro dibujos parecidos; pedir los cuatro momentos concretos devuelve una
animación.

**Decir dónde está el impacto.** El fotograma 3 de cada fila es el que llega, y por
eso `IMPACT` vale lo mismo para las tres.

Y una que no se cumplió: pedimos fondo negro y llegó **blanco**. Da igual, el
recorte por inundación aprende el tono del borde y funciona igual con blanco que con
negro — es justo la razón de no usar un umbral fijo.

### Las acciones con herramienta (`player_tool.png`)

Las tres primeras filas son a mano desnuda. Cuando el hacha, el pico y la caña
dejaron de ser un descuento invisible y pasaron a tener animación propia, hicieron
falta tres filas más: **hachazo, picotazo y lanzar el sedal**.

Y van en un **fichero aparte**, no en seis filas del mismo. La razón es el tamaño:
Gemini devuelve lienzos de unos 1400x768, y ahí caben doce fotogramas con el
cavernícola dibujado a 250 píxeles de alto, que es lo que hace que el reescalado a
36 salga limpio. Veinticuatro fotogramas en el mismo lienzo lo dejan a 120, y
además la coherencia del personaje se va deshaciendo cuanto más largo es el encargo.
Dos hojas de doce son dos encargos cortos.

Lo importante del prompt es **adjuntar la hoja de acciones que ya tienes** como
referencia, no solo el retrato: así el personaje sale del mismo tamaño, y eso es
justo lo que no se puede arreglar después sin que crezca al golpear.

> Pixel art sprite sheet of the SAME caveman character as in the attached reference
> sheet, in the same style, palette, proportions, lighting and size. Same high
> three-quarter side view, facing right. Here he is holding a tool.
>
> The three tools are primitive and made of the same materials in every frame:
>   - the axe is a wooden handle with a grey stone head lashed to it with cord
>   - the pick is a wooden handle with a grey stone bar lashed across its end
>   - the rod is a long bent wooden stick with a pale cord hanging from its tip
>
> Draw 12 frames in 3 rows of 4, left to right, top to bottom.
>
> Row 1 - CHOP, felling a tree with the axe:
>   1. standing, axe raised high above his head in both hands, leaning back
>   2. the axe coming down, torso starting to bend forward
>   3. impact: the axe head striking at knee height in front of him, torso bent,
>      one foot forward and braced
>   4. recovering, standing straight again, the axe held low across his body
>
> Row 2 - MINE, breaking rock with the pick:
>   1. standing, pick raised high behind his shoulder in both hands
>   2. the pick swinging down and forward, torso starting to bend
>   3. impact: the pick head striking the ground in front of him at knee height,
>      torso bent, knees flexed
>   4. recovering, standing straight again, the pick resting on his shoulder
>
> Row 3 - CAST, throwing a fishing line with the rod:
>   1. standing upright, the rod held vertical in front of him in one hand
>   2. the rod pulled back over his shoulder, both hands on the grip, leaning back
>   3. the cast: the rod whipped forward and down, its tip low and pointing forward,
>      a thin pale line flying out ahead of him
>   4. standing, the rod held out in front at a shallow angle, the line hanging
>      from its tip, waiting
>
> In every frame his feet stay in the same place on the ground, and he is the same
> height whenever he is standing, so the sprite does not drift between frames.
> Within each row the bottom of his feet sits on one common horizontal line.
>
> All 12 poses are the same character at exactly the same scale as the reference
> sheet: if he is 250 pixels tall standing there, he is 250 pixels tall standing
> here. The tool is drawn at a believable size for a man to hold, not oversized.
>
> Background: pure solid black (#000000) everywhere, including between the frames.
> Leave a black gap of at least 60 pixels between neighbouring frames, both
> horizontally and vertically, so that no two frames touch. No shadows, no ground
> plane, no horizon.
>
> No checkerboard, no transparency pattern, no colour swatches, no legend, no
> labels, no text, no numbers, no watermark, no frame borders, no grid lines.
> Nothing in the image except the 12 poses on black.
>
> Crisp pixel art with hard edges and a limited palette. No soft airbrushed
> gradients, no glow, no blur.

Dos cosas que este prompt hace y el otro no hacía falta que hiciera:

**Describe la herramienta antes de las poses**, con sus materiales. Si no, el hacha
cambia de forma entre fotogramas, y una herramienta que muta a mitad del golpe se
ve más que un brazo mal dibujado. Además así coincide con el icono dibujado a mano
de la barra rápida, que es de mango marrón y cabeza gris por decisión de
`Toolkit.draw_icon`: el mismo objeto en los dos sitios.

**El fotograma 3 sigue siendo el impacto**, también en la fila de la caña, donde
«impacto» es el momento en que sale el sedal. `IMPACT` vale 2 para las seis filas
porque las seis se describieron así.

Y una advertencia: el `frame_h` de `tools` es **el mismo 36 que `actions`** solo si
el personaje llegó del mismo tamaño. Se comprueba en un segundo comparando su altura
de pie con la de `player_walk.png`; si sale más alto o más bajo, se corrige con el
argumento y ya.

### Los cinco suelos de las zonas (`terrain`)

La lección 15 necesita cinco texturas de suelo que no existían. Van en un lote
aparte de las cuatro primeras (`ground`) y no en un `GROUND_NAMES` de nueve, por
una razón práctica: el generador dibuja bien cuatro o cinco paneles y mal diez, y
**el lote es lo que comparte paleta**. Dos encargos cortos salen mejor que uno
largo.

Adjunta como referencia los tiles que ya tienes: `tile_grass.png`,
`tile_rock.png`, `tile_water.png` y `tile_sand.png`.

> Top-down pixel art ground textures for a 2D farming game, seen from directly
> above, completely flat, with no perspective and no 3D side walls. Same style,
> palette family and lighting as the attached reference tiles.
>
> Draw exactly five separate square panels in one horizontal row, left to right,
> in this order:
> 1. FOREST FLOOR: dry fallen leaves, moss patches and a few twigs over dark brown
>    earth. Muted browns, ochres and desaturated greens.
> 2. MOUNTAIN SNOW: trodden snow with bare grey rock breaking through it and cold
>    blue-grey shadows in the hollows.
> 3. PEAT BOG: near-black wet mud, small pools of stagnant greenish water, and
>    tufts of dead yellow grass.
> 4. DEEP OPEN SEA: dark blue water with small gentle waves, clearly darker and
>    more saturated than a shallow river.
> 5. TIDAL MARSH: flat grey-green silt, wet and featureless, with a few thin
>    streaks of standing water and sparse reed stubble.
>
> Every panel is exactly square and all five are the same size: if a panel is 300
> pixels wide it is exactly 300 pixels tall.
>
> Each panel must be a seamless repeating texture: the detail is spread evenly over
> the whole square, nothing is centred or framed, the left edge continues into the
> right edge and the top into the bottom. No corner-to-corner gradient, no
> vignette, no shading that makes the middle brighter than the edges - a gradient
> repeats in every tile and draws a visible grid across the whole field. Flat, even
> lighting. No outline or border drawn around a panel.
>
> Background: pure solid black (#000000) everywhere, with a black gap of at least
> 80 pixels between neighbouring panels.
>
> No checkerboard, no transparency pattern, no colour swatches, no legend, no
> labels, no text, no numbers, no watermark, no frame, no grid lines. Nothing in
> the image except the five squares on black.
>
> Crisp pixel art with hard edges and a limited palette. No soft airbrushed
> gradients, no glow, no blur.

Lo que hay que insistir aquí, y está puesto tres veces de tres maneras distintas,
es **que no haya degradado**. Un sombreado de esquina a esquina en un tile que se
repite dibuja una rejilla sobre toda una zona, y como las zonas ahora son enormes,
se ve mucho más que en el campo de 40 por 40. El `flatten_shading` del script
arregla parte, pero no lo que el propio dibujo traiga de fábrica.

Y después de importarlos hay que volver a calcular las franjas de transición, que
ahora son dos, porque el agua del río y la del mar son tiles distintos:

```
python3 tools/import_art.py terrain art_src/terrain.png
python3 tools/import_art.py edges
```

### Los cuatro cultivos (`crop.png`)

Doce dibujos: cuatro cultivos en tres etapas cada uno. El comando ya existía desde
la lección 4 y no hay que tocarlo — `crops` agrupa por huecos y respeta el orden de
lectura, así que doce fotogramas con `columns = 3` salen como cuatro filas de tres.

Adjunta `crop.png` y `props.png` de referencia.

> Top-down pixel art game sprites of growing crops, viewed from a high
> three-quarter angle, in the same style, palette and lighting as the attached
> reference images.
>
> Draw exactly 12 plants in 4 rows of 3, left to right, top to bottom. Each row is
> one crop at three stages of growth: a sprout, a half-grown plant, and a ripe
> plant ready to harvest. Within a row the plant clearly gets taller and fuller
> from left to right, and only the ripe one shows what it produces.
>
> Row 1 - EINKORN WHEAT: 1. two thin green shoots; 2. a taller tuft of green
> blades; 3. upright golden stalks with a full ripe ear of grain at the top.
> Row 2 - BARLEY: 1. two thin green shoots; 2. a taller tuft, slightly bluer green
> than the wheat; 3. pale straw-coloured stalks with a drooping ear and long
> bristly whiskers hanging from it.
> Row 3 - LENTILS: 1. a tiny pair of round leaves; 2. a low bushy plant with many
> small round leaves; 3. the same bush, yellowing, hung with small flat brown pods.
> Row 4 - PEAS: 1. a tiny shoot with one curling tendril; 2. a leafy plant with
> several curling tendrils; 3. the same plant, deep green, hung with three or four
> fat green pods.
>
> The four crops must be clearly different from each other at a glance by
> silhouette and colour: golden and upright, pale and drooping, low and brown,
> leafy and green.
>
> All 12 plants are rooted on an invisible ground line at the bottom of their own
> frame: the base of every stem sits on that line, and the plant grows upwards from
> it. No pot, no soil mound, no tile, no ground plane, no shadow.
>
> Relative sizes matter: if a ripe wheat stalk is 300 pixels tall, a sprout is
> about 90 pixels tall. Do not scale them all to the same height.
>
> Background: pure solid black (#000000) everywhere, including between the frames.
> Leave a black gap of at least 60 pixels between neighbouring plants, both
> horizontally and vertically, so that no two frames touch.
>
> No checkerboard, no transparency pattern, no colour swatches, no legend, no
> labels, no text, no numbers, no watermark, no frame borders, no grid lines.
>
> Crisp pixel art with hard edges and a limited palette. No soft airbrushed
> gradients, no glow, no blur.

Lo que hay que vigilar al recibirlo es **la fila de brotes**. Pedir «un brote» tres
veces devuelve tres plantas pequeñas iguales; lo que hace que las cuatro filas se
distingan desde la primera etapa es haber descrito el brote de cada una por
separado — dos briznas, dos briznas más azuladas, dos hojas redondas, un zarcillo.
A treinta píxeles solo sobrevive una de esas diferencias, pero una basta.

La azada **no** lleva prompt: su icono va dibujado a mano en `make_icons.py`, como
la caña y el pez. La lección 19 cuenta por qué no se regeneró el lote entero.

### Las dos acciones largas (`player_long.png`)

Sentarse a dormir y esperar a que pique. Van en una **tercera** hoja por lo mismo
que la segunda: doce fotogramas del personaje son lo que cabe en el lienzo del
generador, así que dos filas son un encargo corto y el personaje vuelve coherente.

Adjunta `player_act.png` **y** `player_tool.png` como referencia, para que salga
del mismo tamaño y con la misma caña.

> Pixel art sprite sheet of the SAME caveman character as in the attached reference
> sheets, in the same style, palette, proportions, lighting and size. Same high
> three-quarter side view, facing right.
>
> Draw 8 frames in 2 rows of 4, left to right, top to bottom.
>
> Row 1 - REST, sitting down on the ground to sleep. He is bare-handed:
>   1. standing, knees beginning to bend, arms lowering
>   2. crouching, one hand reaching down to the ground beside him
>   3. sitting on the ground, knees drawn up, forearms resting on them, head still
>      up
>   4. asleep sitting: head fallen forward onto his chest, shoulders slumped, eyes
>      closed
>
> Row 2 - WAITING WITH THE ROD, standing still while the line is in the water. He
> holds the same primitive fishing rod as in the reference: a long bent wooden stick
> with a pale cord hanging from its tip.
>   1. standing, rod held out low in both hands in front of him, cord hanging down
>   2. the same pose, the rod tip dipped very slightly lower
>   3. the same pose, the rod tip back up, shoulders a little higher as he breathes
>      in
>   4. the same pose, the rod tip dipped again
>
> Row 2 is a loop: frame 4 must lead back into frame 1, and the four frames differ
> only by a few pixels of rod tip and shoulders. His feet never move.
>
> In every frame of both rows his feet stay in the same place on the ground, and
> within each row the bottom of his feet sits on one common horizontal line. He is
> the same scale as the reference: if he is 250 pixels tall standing there, he is
> 250 pixels tall standing in the first frame of row 1.
>
> Background: pure solid black (#000000) everywhere, including between the frames.
> Leave a black gap of at least 60 pixels between neighbouring frames, both
> horizontally and vertically. No shadows, no ground plane, no horizon, no fire, no
> water, no fish - only the character.
>
> No checkerboard, no transparency pattern, no colour swatches, no legend, no
> labels, no text, no numbers, no watermark, no frame borders, no grid lines.
>
> Crisp pixel art with hard edges and a limited palette. No soft airbrushed
> gradients, no glow, no blur.

Dos cosas de este prompt que no estaban en los otros dos.

**Decir que la fila 2 es un bucle, y de cuánto.** «Los cuatro fotogramas se
diferencian en unos pocos píxeles de la punta de la caña» es lo que evita cuatro
poses distintas donde hacía falta una respiración. Pedir «una animación de esperar»
devuelve un hombre haciendo cuatro cosas.

**Prohibir el decorado explícitamente.** Al pedir «sentarse a dormir» y «esperar a
que pique», el generador quiere dibujar una hoguera y un río, porque es lo que
acompaña a esas dos frases. Y no valen: el fuego lo dibuja `campfire.gd` y el agua
es una casilla del mundo.

La hoguera y el puente, por cierto, no tienen prompt. Se dibujan con `_draw()`,
como la choza y los círculos de los peces.

### El ciclo de andar (`player_walk.png`)

Tres encargos, uno por dirección, que se importan **juntos** porque el lote es lo
que comparte paleta:

```
python3 tools/import_art.py character art_src/andar_lado.png \
    art_src/andar_frente.png art_src/andar_espalda.png
```

Este salió bien al tercer intento, y los dos fallos enseñan más que el acierto.

**Intento 1: «de lado» no era de lado.** La hoja original se pidió sin decir nada
de la vista, y el generador dibujó las tres mirando a cámara — con lo que andar a
la derecha y andar hacia abajo se veían **iguales**. El arreglo es insistir en lo
que significa un perfil, y describirlo por lo que *no* se ve:

> He is seen from the SIDE, walking to the right. This is a profile: his shoulders
> are in line with each other, one arm is in front of his body and the other is
> hidden behind it, and you can see only ONE eye and ONE ear. His nose and beard
> are in silhouette. He is NOT facing the viewer.

**Intento 2: tres personajes distintos.** Se pidieron las tres por separado
adjuntando la hoja vieja, así que cada una se ancló por su cuenta: salieron con
proporciones de 0,29, 0,49 y 0,62 de ancho entre alto. Escaladas todas a la misma
altura, de lado era un palo y de espaldas un barril.

La medida es la que hay que fijar, y hay que fijarla **con un número**:

> Measured across his widest point including his arms, he is 0.6 times as wide as
> he is tall. If he is 400 pixels from the sole of his foot to the top of his hair,
> he is about 240 pixels wide across the shoulders and arms.

Se comprueba en dos segundos antes de importar nada, midiendo las cajas que
devuelve `find_frames`. Si la proporción no está entre 0,50 y 0,72, la hoja no
sirve y no hay arreglo de código: un barril y un palo no pueden parecer el mismo
hombre.

**Intento 3, el que funcionó: menos realismo, no más.** El segundo intento vino
mejor dibujado que lo que había —músculos sombreados, pelo hebra a hebra, dedos— y
**se leía peor**. A 34 píxeles de alto el realismo no cabe: un torso con músculos
son tres píxeles de sombra que la cuantización se come, y una cara con proporciones
reales son dos píxeles de ojo.

Lo que sobrevive a ese tamaño es la silueta y las manchas grandes. Así que el
encargo bueno pide exagerar:

> This is a CARTOON CHARACTER, not a realistic human. Exaggerate him:
> - His head, including his hair, is about one third of his total height. It is
>   deliberately too big for his body.
> - His hair and beard are one solid rounded mass with a clear outline, not
>   individual strands.
> - His shoulders are wide and his legs are short and thick.
> - His hands and feet are simple rounded shapes, not drawn finger by finger.
> - His nose is big and his brow is heavy. Two dark dots and a line are enough for
>   his face.
>
> Draw him with flat areas of colour and hard edges: about four tones for skin and
> four for the hide, each a clear shape with a visible boundary. No muscle
> definition, no soft shading inside a limb, no rendering of individual fibres or
> hairs. **Detail here means clearer shapes, not more of them.**

Esa última frase es el encargo entero, y sirve para cualquier sprite de este
juego.

Hay un efecto secundario que no se ve venir: el tercer intento vino con la figura
a unos **210 píxeles** en la fuente, contra los 500 del segundo. Menos píxeles de
origen para la misma altura final significa **menos reescalado**, y por tanto más
detalle que llega vivo. Una fuente enorme no es mejor fuente.

Y el ciclo, que es igual en las tres:

> Draw 8 frames in ONE horizontal row, left to right: a complete walk cycle.
> 1. contact: right leg forward heel down, left leg back toe down, arms opposite
> 2. down: weight over the front leg, body at its lowest, knees bent
> 3. pass: legs together, the back leg swinging through, body rising
> 4. up: body at its highest, pushing off the back toe
> 5. contact again, mirrored
> 6. down, mirrored
> 7. pass, mirrored
> 8. up, mirrored
>
> Frame 8 leads back into frame 1. His head bobs down in frames 2 and 6 and up in
> 4 and 8, by a small amount.
>
> In every frame his body stays centred on the same vertical line, and the bottom
> of the lower foot sits on one common horizontal line across the whole row.
>
> Leave at least 80 pixels of empty black above and below the row, and draw
> nothing else anywhere on the canvas: no second row, no extra legs, no labels, no
> text.

Ese último párrafo se ganó a pulso: dos de las tandas trajeron **contenido de más
que no cabía en el lienzo** — una segunda fila de piernas debajo del ciclo, y los
nombres de los iconos escritos en inglés. Se arregla recortando la banda sobrante
de la fuente antes de importar, que son dos líneas, pero sale limpio de origen si
lo pides.

### Los iconos de los botones (`button_icons`)

Seis objetos, uno por botón de pantalla, dibujados juntos para que compartan
paleta y se lean como un juego.

> Six pixel art user interface icons in one horizontal row, in the same style,
> palette and lighting as the attached reference images. Carved-stone-age tone:
> everything is wood, stone, bone, hide or fire.
>
> Left to right, in this order:
> 1. WORKSHOP: a flat stone slab work surface seen at a slight angle, with a stone
>    axe head and a coil of cord lying on it
> 2. MAP: a piece of tanned hide, slightly curled at one corner, with a winding
>    river and three simple hills scratched on it in dark lines
> 3. BUILD: a small hut frame of three lashed wooden poles with a bundle of thatch
>    leaning against it
> 4. SLEEP: a crescent moon over a rolled-up sleeping hide
> 5. ACT: a clenched fist gripping a stone axe, raised
> 6. SOW: an open hand tipping four seeds down into a small furrow of soil
>
> All six are the same visual weight: each one fills about the same amount of its
> square, with no icon much larger or busier than the others. Each is a single
> clear silhouette that reads at a glance when shrunk to 24 pixels - one object,
> not a scene, with a strong outline and no fine detail smaller than two pixels.
>
> Each icon sits in its own square. Background: pure solid black (#000000)
> everywhere, including between the icons. Leave a black gap of at least 80 pixels
> between neighbouring icons so that none of them touch.
>
> No checkerboard, no transparency pattern, no colour swatches, no legend, no
> labels, no text, no numbers, no watermark, no frame, no border, no grid lines.
>
> Crisp pixel art with hard edges and a limited palette. No soft airbrushed
> gradients, no glow, no blur.

Las dos frases que hacen el trabajo aquí son **«one object, not a scene»** y **«no
fine detail smaller than two pixels»**. A 24 píxeles, un icono que es una escenita
es una mancha marrón, y cualquier detalle de un píxel se lo come la cuantización.

Y una que no se cumplió, otra vez: pese a prohibir el texto seis veces, llegó con
el nombre de cada icono escrito debajo **en inglés**. No pasa nada — se recorta la
banda de abajo de la fuente antes de importar, que es dos líneas, y el detector se
queda con los seis de arriba.

### Los veinte aldeanos (`villager_NN.png`)

Éstos son el caso raro: **ya existen antes de pedirlos**. Los dibuja
`tools/make_villagers.py` a partir de una tabla, y esa versión dibujada no es un
hueco a la espera de arte de verdad, es la **referencia** con la que se pide el
arte de verdad.

```
python3 tools/villager_prompts.py              # el índice de los veinte
python3 tools/villager_prompts.py 13           # los tres encargos de uno
python3 tools/villager_prompts.py 13 lado      # solo ése, pelado
python3 tools/villager_prompts.py 13 lado | pbcopy
```

Nombrar la vista imprime el encargo y nada más: ni cabecera, ni raya, ni el
comando de después. Los tres juntos son algo que se lee; uno pelado es algo que
se pega, y una cabecera pegada en un modelo de imagen es una cabecera que va a
intentar dibujar.

El generador de prompts sale de la misma tabla que los dibujó, y eso es el
asunto entero. Un encargo escrito a mano es un encargo que dice «pelo oscuro» de
alguien a quien el dibujo puso rubio, y entonces la hoja nueva es un
desconocido que se ha quedado con un nombre. Aquí la descripción no puede
contradecir al dibujo porque no hay dos sitios donde mirar.

La referencia se saca aparte, y no es el PNG del juego a pelo:

```
python3 tools/villager_prompts.py ref 13   # escribe art_src/ref_13.png
```

Dos razones, y las dos se ven en cuanto lo intentas. La primera es que
`assets/villager_13.png` mide 208x108 píxeles: eso es un sello, y no es algo que
puedas darle a un modelo de imagen esperando que distinga de qué color lleva el
pelo. La tarjeta va ampliada doce veces, por vecino más próximo y por un factor
entero —cualquier interpolación convierte los bloques planos y los bordes duros
en justo el sombreado suave que el encargo prohíbe en un párrafo entero—.

La segunda es que la tarjeta lleva **solo el frente y la espalda**, y deja fuera
la fila de lado a propósito. Los aldeanos dibujados son honestos en casi todo y
en eso no: su «lado» es apenas más estrecho que su frente, porque dibujar un
perfil de verdad a 26x36 no merecía las columnas. Adjuntarlo sería enseñarle al
modelo exactamente el primer fallo que se cuenta más arriba —las tres vistas
mirando a cámara, con lo que andar a la derecha y andar hacia abajo se veían
iguales—. El perfil va descrito con palabras, que es lo que lo arregló.

Lo que vuelve entra por un modo que **no elige su propia celda**:

```
python3 tools/import_art.py villagers \
    art_src/13_lado.png art_src/13_frente.png art_src/13_espalda.png 13 31
```

El `13` es a quién sustituye y el `31` es `frame_h`, que es **la edad**: 34 llena
la celda como un adulto, 31 es un mayor o un joven, 25 es un niño. Lo imprime el
propio encargo, y son la columna `tall` de `make_villagers.AGES`. Si te lo saltas
te sale un niño del tamaño de su padre.

Dos cosas se aprendieron con el cavernícola y aquí están puestas de serie.

**La proporción se comprueba sola.** Más arriba se cuenta que las tres hojas del
personaje volvieron a 0,29, 0,49 y 0,62 de ancho entre alto, y que eso es un
palo, un hombre y un barril que no hay escalado que arregle. El modo `villagers`
lo mide al entrar y lo dice:

```
  13_lado.png: 152x220, ancho/alto = 0.69  [ok, se quiere 0.50-0.72]
  13_frente.png: 152x219, ancho/alto = 0.69  [ok, se quiere 0.50-0.72]
  13_espalda.png: 152x440, ancho/alto = 0.35  [FUERA DE RANGO, se quiere 0.50-0.72]
     esta hoja no sirve: pide de nuevo fijando la proporción con un número, no
     con palabras.
```

Una comprobación que hay que acordarse de hacer es una comprobación que alguien
se salta a las dos de la mañana, y ésta es la única que no tiene arreglo después.

**El primer encargo real salió 1 de 3, y los tres fallos están corregidos en el
prompt.** Ameka, con Nano Banana 2, adjuntando su tarjeta:

- **La de lado salió mejor que el dibujo.** Un perfil de verdad, con zancada de
  verdad. Eso es lo que se venía a buscar y funciona.
- **La de lado también trajo diez fotogramas en vez de ocho.** El importador
  reparte las tres fuentes como una sola lista, así que una fuente de diez
  empuja la hoja a cuatro filas y no hay forma de recortar por fuente: hay que
  cortarla antes de que entre. Ahora el encargo dice «exactamente 8 figuras, ni
  9 ni 10 ni 12, cuéntalas antes de terminar».
- **La de espaldas venía recortada.** `inspect` lo cantó sin necesidad de
  mirarla: las ocho cajas en `y=0` y con la altura entera del lienzo, 352 de
  352. La cabeza estaba cortada, así que el centroide de cabeza y hombros se
  ancló sobre lo que quedaba y lo que salió es una cuña con dos antenas. Los
  «80 píxeles de negro arriba y abajo» no bastaron; ahora el encargo pide que
  **el lienzo sea más alto que la figura** y que nada toque los bordes.
- **La de frente traía sombra en el suelo.** Manchas negras bajo los pies que el
  recorte se quedó por ser contenido. Prohibida ahora por su nombre.
- **Y el pelo largo a 36 píxeles es una capa negra.** Se comió la silueta entera
  de frente: un agujero con forma de persona en vez de una persona. El encargo
  exige ahora que los hombros, los brazos y el torso sigan viéndose separados
  del pelo, sea cual sea el peinado.

**Y la zancada se mide, no se mira.** El segundo intento salió con las tres
hojas limpias y con un andar que *parecía* andar. Contando el hueco entre los
dos pies fotograma a fotograma, comparado con el del propio jugador:

```
jugador   5  2  0  3  4  1  0  0
generada  3  2  2  1  1  2  1  2
```

Los pies **no se juntan nunca**. La zancada tiene la mitad de amplitud y no
cierra, así que el fotograma de apoyo no existe y `Villager.STANDING`, que vale
2 porque el dibujo lo puso ahí, cae en una pose a medio paso: un aldeano quieto
se queda tieso a mitad de zancada, que es el error del que se habla en la
lección 10. El encargo pide ahora los dos extremos con un número —en el contacto
los pies a un tercio de la altura de la figura, en el apoyo juntos o solapados—
y dice por qué: un andar en el que los pies están a la misma distancia en los
ocho fotogramas no es un andar, es una figura que resbala por el suelo.

Es la misma clase de comprobación que la proporción, y por la misma razón: a
ojo, esa hoja pasaba.

Una más, de logística: el generador entrega **JPEG**, y aquí no hay decodificador
de JPEG. Además un JPEG de arte plano trae ruido alrededor de cada borde duro,
que es justo lo que el recorte y el cuantizador no necesitan. Guarda en PNG si el
generador te deja, y si no:

```
sips -s format png entrada.jpeg --out salida.png
```

El importador lo dice él solo si le pasas un JPEG, en vez de ignorarlo en
silencio y parecer que ha funcionado.

**No llevan nada en las manos.** El encargo lo prohíbe expresamente, y no es
manía: cualquier cosa sostenida cambia la silueta fotograma a fotograma, y eso
rompe las dos medidas de las que vive el importador —el ancho que acaba de
comprobar y el centroide de cabeza y hombros por el que centra—. El oficio se
lleva en una banda cruzada al pecho, que es un color y no un objeto.

### Y después

```
python3 tools/import_art.py inspect art_src/props.png   # ¿cuántos ve?
python3 tools/import_art.py props   art_src/props.png
python3 tools/import_art.py icons   art_src/icons.png
python3 tools/import_art.py actions art_src/acciones.png
python3 tools/import_art.py tools   art_src/acciones_tool.png 38
python3 tools/import_art.py crops   art_src/crops.png
python3 tools/import_art.py long    art_src/largas.png
python3 tools/import_art.py terrain art_src/terrain.png
python3 tools/import_art.py edges
```

Anota los argumentos que usaste, y no de adorno: cuando la lección 24 arregló el
ancho de celda hubo que volver a importar las tres hojas del personaje, y el `38`
de `tools` se había perdido. Recuperarlo costó probar cinco valores contra el PNG
ya commiteado hasta que uno salió idéntico. **El comando con el que se generó un
asset es parte del asset.**

`inspect` usa la detección por huecos, la de las hojas en rejilla, así que en una
fila de objetos sueltos puede dar de menos: con la imagen de este juego dice 5,
porque junta el árbol con los leños. No es un fallo — sirve para ver que la imagen
se ha leído y que el fondo se ha recortado. El número que hay que mirar es el que
imprime `props`, que sí agrupa por cercanía:

```
6 shapes found
wrote assets/props.png (336x84)
frame cell = 56x84, 6 columns, 1 rows -> offset = (0, -42), 25 colours
```

Si ahí no dice 6, sube o baja el `gap` de `find_shapes`: más alto junta objetos que
deberían ir sueltos, más bajo desmonta uno en trozos. Y el `offset` que imprime es
el que va en el `Sprite2D` de `scenes/prop.tscn`.

## La música

El arte pasa por `import_art.py` porque un PNG generado no es un sprite. Un mp3
generado **sí** es música, así que con el audio no hay tubería: Godot importa
`.mp3` y `.ogg` tal cual y los ficheros van directos a `assets/audio/`.

Las cinco piezas se hicieron con dos servicios distintos, porque son dos problemas
distintos. El tema del menú tiene que ser una **pieza**, con principio y final, y
para eso va bien [Suno](https://suno.com) con *Instrumental* activado. Las cuatro
camas de ambiente tienen que **repetirse sin que te des cuenta**, y para eso va
mejor [Stable Audio](https://stableaudio.com), que está entrenado en bucles y te
deja fijar la duración.

Lo que hay que pedir en las cuatro camas, y es lo que más se nota si falta:

- **Sin fundido de entrada ni de salida.** El fundido lo hace el juego al cambiar
  de zona; uno grabado dentro del fichero hace que el bucle respire raro cada vez
  que da la vuelta.
- **Sin gancho melódico y sin subida.** Una cama tiene que poder sonar cuatro
  minutos sin que la reconozcas. Todo lo que se te quede es algo que vas a odiar
  al tercer día de juego.
- **Instrumentación de la época**: tambores de marco, flauta de hueso, sonajas,
  percusión de manos, bordón grave. Nada de cuerdas, piano ni sintetizadores.

Los cinco prompts, tal cual se usaron:

```
MENÚ - Suno, Instrumental ON:
Slow prehistoric ceremonial theme. Deep frame drums on a steady heartbeat pulse, a
low breathy bone flute carrying a simple five-note melody, a distant male drone
hum, stone rattles. Sparse, patient, awed. No modern instruments, no strings, no
piano, no synth pads. Raw and ancient.

LLANURA - Stable Audio, loopable:
Warm pastoral ambient loop. Soft wooden flute phrases with long gaps between them,
gentle hand drum, light wind, birdsong far away. Open, unhurried, hopeful. No
melody hook, no build, no drop, constant energy throughout. Seamless loop, no fade
in or out.

BOSQUE - Stable Audio, loopable:
Dark close ambient loop. Low log drum heartbeat, dry wood knocks, a low drone,
muffled rustling. Enclosed, watchful, a little uneasy. Very sparse, no melody, no
build. Seamless loop, no fade in or out.

PIEDRA - Stable Audio, loopable:
Cold sparse ambient loop. Struck stone tones with long decay, a thin high drone,
distant wind over rock, occasional low rumble. Empty, vast, hard. Almost no rhythm,
no melody. Seamless loop, no fade in or out.

AGUA - Stable Audio, loopable:
Open airy ambient loop. Soft water movement, a high breathy bone whistle held long,
light shell rattles, wide slow drone. Calm, spacious, salt air. No rhythm, no
melody hook. Seamless loop, no fade in or out.
```

Pedí 75 segundos por cama y llegaron de dos a cuatro minutos. Mejor: cuanto más
larga es una cama, menos se nota que se repite, y el coste es un fichero de cinco
megas en vez de dos.

## Si prefieres no generar nada

Hay bibliotecas de arte libre con tilesets cenitales listos:
[Kenney](https://kenney.nl/assets) (dominio público) y
[OpenGameArt](https://opengameart.org/) son los sitios habituales. Un tileset ya
hecho por alguien que sabe dibujar te ahorrará todo este apéndice.
