# Curso: Caveman Farmer desde cero

Construye este juego paso a paso, desde instalar Godot hasta tener un mundo de
280 por 280 casillas repartido en dieciséis zonas (la llanada, el bosque, la
cantera, las cumbres, el páramo, la marisma, la ciénaga, el río, el mar, los
lagos...) por el que un cavernícola anda, tala, pica, caza, pesca, siembra,
levanta un pueblo con los vecinos que le enseñan cada herramienta, y duerme
junto al fuego. No hace falta saber Godot ni GDScript.

El arte ya está hecho: en la lección 0 copias los PNG y te olvidas. Si te
interesa cómo se generaron, está el apéndice al final.

## Lecciones

El curso no repite la historia de cómo se hizo el juego: va en el orden en que lo
harías sabiendo ya cómo acaba. Cada lección sólo añade código que llega intacto
al final, y cada una termina con algo que puedes ejecutar y ver.

| # | Lección | Al terminar tienes |
| --- | --- | --- |
| [0](00-instalacion-y-ajustes.md) | Instalar Godot y ajustar el proyecto | Godot instalado, el arte dentro, pixel art nítido, pantalla llena y todas las teclas |
| [1](01-el-mundo-y-el-cavernicola.md) | La rejilla, el mundo y el cavernícola | Un mundo de dieciséis zonas que es una función, y él andando por él |
| [2](02-fronteras.md) | Fronteras | Tierras de bordes torcidos que se mezclan |
| [3](03-el-agua.md) | El agua | Orillas de arena y agua que no se puede pisar |
| [4](04-caminos-y-el-claro.md) | Caminos, arroyos y el claro | Senderos, arroyos que se vadean y el claro del pueblo |
| [5](05-el-reloj.md) | El reloj | Días de ocho momentos que tiñen el mundo |
| [6](06-lo-que-crece.md) | Lo que crece | Árboles, rocas y arbustos que no se atraviesan |
| [7](07-prados-y-abejas.md) | Prados y abejas | Flores que se mecen con el viento, y abejas |
| [8](08-animales.md) | Animales | Conejos y ardillas que huyen |
| [9](09-acciones.md) | Acciones | Golpear, coger, y lo que cae y vuelve a crecer |
| [10](10-energia.md) | Energía y cansancio | Cada golpe cuesta |
| [11](11-la-bolsa.md) | La bolsa | Diez de cada cosa, y sudar al no poder más |
| [12](12-la-casa.md) | La casa | Una casa que pide sus materiales y se levanta dando vueltas |
| [13](13-pensar-en-dibujos.md) | Pensar en dibujos | Lo que él cae en la cuenta, en pictogramas |
| [14](14-fuego-y-sueno.md) | Fuego y sueño | La hoguera del claro, y dormir a su lado |
| [15](15-la-habitacion.md) | La puerta y la habitación | Una casa que tiene dentro |
| [16](16-la-primera-manana.md) | La primera mañana | La cinemática y el despertar |
| [17](17-aldeanos.md) | Aldeanos | Gente con rutinas escritas en texto, y huellas |
| [18](18-hablar-con-dibujos.md) | Hablar con dibujos | Bocadillos de pictogramas |
| [19](19-herramientas.md) | Herramientas y el primer maestro | La barra rápida, el inventario y Urko, que te enseña el hacha |
| [20](20-urko.md) | Urko y la carpintería | Su taller, su banco, y lo que cambia de manos a la vista |
| [21](21-tarsa-y-los-almacenes.md) | Tarsa y los almacenes | La cantería, y dónde dejar lo que no cabe |
| [22](22-pescar.md) | Pescar | Ameka, la caña y el pesquero |
| [23](23-el-campo.md) | El campo | Bruk, la azada, cultivos que maduran por días y el granero |
| [24](24-ruma.md) | Ruma y la hoguera que se lleva | Un fuego que se planta donde haga falta, se apaga y se reaviva |
| [25](25-dako-y-la-caza.md) | Dako y la caza | La lanza, la carne y el ahumadero |
| [26](26-puentes.md) | Puentes | Tablones sobre el agua |
| [27](27-el-mapa.md) | El mapa | El mundo dibujado desde el mundo, con niebla |
| [28](28-la-musica.md) | La música | Una pieza por clase de sitio |
| [29](29-menus-y-guardar.md) | Menús y partida guardada | La portada, el menú, salir y volver mañana |
| [30](30-la-cantina.md) | La cantina | Brak el cocinero, la cosecha y platos que devuelven las fuerzas |
| [31](31-los-encargos.md) | Los encargos | Cosas que buscar por el mundo para cada aldeano, marcadas en el mapa |
| [32](32-almacenes-que-se-llenan.md) | Almacenes que se llenan | El montón de cada almacén, vacío, a medias o lleno |
| [33](33-ruma-el-inventor.md) | Ruma, el inventor | Un taller para Ruma, y vallas, carteles y bancos que pones tú |
| [34](34-el-oso.md) | El oso | Un rastro que seguir, una trampa de Ruma y carne para Dako |
| [35](35-el-mamut.md) | El mamut de Tarsa | Diez huesos por el mundo y una estatua en la plaza |
| [36](36-herramientas-de-maestro.md) | Herramientas de maestro | Una herramienta mejor para cada maestro, pagada con lo que traen los encargos |
| [37](37-dialogos-en-yarn.md) | Diálogos en Yarn | Las palabras de Urko, escritas en un guion de Yarn Spinner en vez de en su fila |
| [38](38-peces-que-saltan.md) | Peces que saltan | Sombras bajo el agua, saltos con salpicón y una pesca con picadas y el pez en el sedal |
| [39](39-la-presa.md) | La presa | Lo que cazas se queda en el suelo, y vas a recoger su carne |
| [40](40-esc-para-cerrar.md) | Esc para cerrar | Las pistas se quitan con Esc en cuanto las has leído |
| [41](41-el-oso-ataca.md) | El oso ataca | El oso pisa el suelo, carga si te acercas y cae en la trampa tras una noche |
| [42](42-renombrar-partidas.md) | Renombrar partidas | Un botón junto a cada partida guardada para cambiarle el nombre |
| [43](43-tejos-resina-lino-obsidiana.md) | Tejos, resina, lino y obsidiana | Cuatro hallazgos que crecen en el mundo, se trabajan y se acumulan |
| [44](44-el-saco-y-el-puntero.md) | El saco y el puntero | Lo que llevas se ve: un saco de PixelLab, una capa sobre las siete caminatas; una punta de flecha de PixelLab como puntero del ratón, a la escala de la ventana |
| [45](45-almacenes-en-el-inventario.md) | Lo que hay en los almacenes | La mochila dice lo que llevas encima, y lo guardado aparte |
| [46](46-el-raton.md) | El ratón | Un clic lleva al cavernícola allí, y junto a algo, el puntero dice qué hará el clic |
| [47](47-roble-y-obsidiana.md) | Roble, obsidiana y sus montones | Dos materiales nuevos que comparten hueco en la bolsa con la madera y la piedra; cada cosa que guarda un almacén tiene su propio montón |
| [48](48-una-interfaz-de-madera.md) | Una interfaz de madera, y más callada | Los paneles y botones son marcos de PixelLab, solo cambiando el tema; el HUD solo cuenta lo que llevas, y un clic deja una marca en el suelo |
| [49](49-lino-resina-y-tejo.md) | Lino, resina y tejo | Dos hallazgos que pasan a ser materiales, compartiendo hueco en la bolsa; el último hallazgo que crece pasa a ser madera, en el hueco de la madera |
| [50](50-la-admiracion.md) | La admiración | Quien tiene un encargo para ti lo lleva encima de la cabeza, y en el mapa |
| [51](51-el-cartel-de-obra.md) | El cartel de obra | Los bocadillos se escriben letra a letra, la primera mañana dice por qué una casa, y cada edificio dice lo que le falta en un cartel |
| [52](52-el-roble-espera.md) | El roble espera, y el tejo y la resina al almacén | No hay robles hasta que Urko tiene su carpintería; la carpintería guarda también el tejo y la cantería la resina |
| [53](53-un-guion-para-el-pueblo.md) | Un guion para el pueblo, sobre piedra | Todos los maestros hablan desde Yarn, con una historia común; los bocadillos y los pensamientos, sobre una losa de PixelLab |
| [54](54-un-hud-mas-ligero.md) | Un HUD más ligero | La esquina solo cuenta la bolsa, la energía baja a la barra y los botones se quedan en dibujo y tecla |
| [55](55-sacos-mas-grandes.md) | Sacos más grandes | Bruk cose sacos de lino para llevar quince y veinte de cada cosa |
| [56](56-vallas-a-mano.md) | Vallas a mano | Las vallas se giran, se ve dónde irán y se ponen con el ratón |
| [57](57-quien-habla-se-para.md) | Quien habla se para | Quien te habla se queda quieto mirándote; una tecla escribe la frase entera y Esc la disuelve |
| [58](58-el-lino-y-el-rastrojo.md) | El lino al granero y arar el rastrojo | El lino se guarda con la hierba, en su propio montón; la azada abre surco donde quedaba el rastrojo de la hierba o el lino |
| [59](59-instrucciones-a-mano.md) | Las instrucciones a mano, y bancos enteros | Un botón en el menú de Esc muestra las teclas sin salir de la partida; los artesanos enseñan todo lo que saben hacer |
| [60](60-la-mochila-en-columnas.md) | La mochila en columnas, y el 7 para lo que llevas | Los recursos que comparten hueco, en columna; las semillas cuentan, y lo que no cabe se pierde; la energía, junto a la barra rápida; el 7 lleva semilla, plato u obra |
| [61](61-el-pueblo-come.md) | El pueblo come | Cada aldeano explica lo que el pueblo gasta al día de los almacenes; si falta algo se enfadan y no trabajan, no dan encargos ni ayudan a construir; junto al reloj, el consumo y los almacenes |
| [62](62-una-hilera-en-la-mochila.md) | Una hilera en la mochila | La cosecha, los platos y las obras van en una sola fila de 10 huecos, pilas de 10; sin hueco, no entra más |
| [63](63-cinco-al-dia.md) | Cinco al día | Cada aldeano trae 5 cargas al día al almacén, una a una, y el marcador lo enseña; luego, estanque, paseo o charla; enfadados no trabajan y llevan una nube; la valla dice cómo se gira |
| [64](64-la-gente-en-el-minimapa.md) | La gente en el minimapa | Cada aldeano despierto es un punto en el mapa de la esquina, con la admiración si tiene algo para ti; nadie bajo la niebla |
| [65](65-llueve.md) | Llueve | Cada día, despejado o lluvia al azar (un 10 % de lluvia); la lluvia se ve caer y oscurece el mundo, el reloj lo dice y se guarda |
| [66](66-el-fuego-de-los-vecinos.md) | El fuego de los vecinos | De noche arden las hogueras pintadas del pesquero y del ahumadero |
| [67](67-preguntas-frecuentes.md) | Preguntas frecuentes | Las instrucciones, en dos pestañas: las teclas y las preguntas de quien se ha atascado |
| [68](68-el-pueblo-avisa.md) | El pueblo avisa | La víspera se sabe qué faltará; con hambre el pueblo queda descontento y trabaja menos, y sólo al segundo día se enfada |
| [69](69-una-mochila-de-huecos.md) | Una mochila de huecos | Todo va en huecos, una pila de hasta veinte de una cosa en cada uno; los sacos dan más huecos y «Guardar todo» lo lleva a los almacenes |
| [70](70-hablar-por-hablar.md) | Hablar por hablar | Cada vecino te cuenta su historia un capítulo al día y tú le contestas; saludan al pasar, charlan entre ellos y cuentan historias junto a la hoguera |
| [71](71-el-saco-basta.md) | El saco basta | La esquina que contaba la mochila se va: lo que recoges sale como «+n» donde lo coges, y cuando la mochila es el problema tiembla el botón de Inventario |
| [72](72-las-flores-se-apartan.md) | Las flores se apartan | Cada pisada, suya o de un vecino, inclina las flores cercanas hacia donde va quien pasa, y vuelven con un vaivén |
| [73](73-orillas-y-caminos.md) | Orillas y caminos | El agua muerde la orilla con espuma y arena mojada, el talud es del color de lo que hay, y el borde de los caminos se deshilacha |
| [74](74-un-minimapa-con-detalle.md) | Un minimapa con detalle | La esquina dibuja el mapa cercano a su tamaño, con cada árbol y roca |
| [75](75-briznas-de-hierba.md) | Briznas de hierba | Matas de hierba de PixelLab sueltas por la llanada, que se mecen y se apartan como las flores |
| [76](76-pajaros.md) | Pájaros | Gorriones y petirrojos de PixelLab picotean en la llanada o se posan en los árboles, y salen volando hacia fuera de la pantalla al acercarte |
| [77](77-un-camino-del-mismo-ancho.md) | Un camino del mismo ancho | El camino se dobla desplazando la línea entera, y deja de ensancharse y estrecharse |
| [78](78-un-vecino-que-te-lleva.md) | Un vecino que te lleva | Los vecinos hablan de uno en uno, y quien te pide algo te ofrece llevarte, en lugar de una flecha en el mapa |
| [79](79-agua-orillas-y-caminos.md) | Agua, orillas y caminos | Orillas despejadas, riachuelos con borde y piedras para cruzar, camino de piedra, playa ancha, bordes del mapa y fronteras que se funden |
| [80](80-caras-en-el-minimapa.md) | Caras en el minimapa | Tú y los vecinos sois fichas con vuestra cara en el minimapa |
| [81](81-alturas-y-cascadas.md) | Alturas y cascadas | La tierra sube en bancales con caras de roca, los arroyos caen en cascada y quien cruza un escalón trepa o salta |
| [82](82-los-maestros-en-casa.md) | Los maestros en casa | Quien estaba en la calle entra detrás de ti, y en casa cada maestro trabaja en su banco |
| [83](83-el-almacen-se-ve.md) | El almacén se ve | La cosecha y el grano vuelan al almacén, y el panel del pueblo marca lo guardado |
| [84](84-la-productora.md) | La productora | El emblema animado de Six-Seven Productions al arrancar |
| [85](85-las-cuevas.md) | Las cuevas | Laberintos oscuros al pie de los riscos, con roca y obsidiana que picar |
| [86](86-dormir-en-casa.md) | Dormir en casa | De noche los maestros duermen en su cuarto junto a su fuego |
| [87](87-correr-y-agacharse.md) | Correr y agacharse | El aguante, correr, ir agachado y el homoterio, del que hay que huir |
| [88](88-hambre-y-sueno.md) | Hambre y sueño | Comer crudo o asado en un fuego, caer rendido sin dormir, y las cuatro barras juntas |
| [89](89-el-mercado.md) | El mercado | Un poblado lejano en la costa, fósiles como moneda y cosas raras que se compran una vez |
| [90](90-construir.md) | Construir con gestos propios | Poner la piedra de rodillas, clavar postes a mazazos y subir la paja |
| [A](apendice-arte.md) | Apéndice: de dónde sale el arte | Cómo generar tus propios dibujos |

## Cómo está escrito

Cada lección te dice qué hacer **en el editor de Godot**, porque es así como se
aprende la herramienta. Los scripts van como texto para copiar.

Un fichero nuevo va **entero**. Uno que ya tenías va entero si cambia casi todo,
y si no, como un bloque de **cambios**: sólo las funciones, variables y
constantes que cambian o se añaden. La lección 2 explica cómo se aplica.

Los `.tscn` son escenas: normalmente no se escriben a mano, pero mirarlos es la
forma más rápida de comprobar que tu árbol de nodos coincide con el del curso.
Si algo no te funciona, compara con ese bloque.

Cada lección acaba con algo que puedes **ejecutar y ver**. Si al pulsar F5 no
ves lo que dice el apartado «Pruébalo», no sigas a la siguiente.

## Comprobar el curso

Los bloques de fichero de cada lección no son una copia a mano del código: los
genera `tools/curso.py` a partir del juego terminado, quitándole lo que añaden
las lecciones siguientes (`tools/cortes/`). `curso/verificar.py` hace el camino
contrario: los extrae, construye el proyecto lección a lección en un directorio
temporal, arranca Godot en cada una, y al final comprueba que lo construido es
**idéntico byte a byte** al juego que tienes al lado.

```
python3 curso/verificar.py
```

## Convenios

- Las rutas van desde la raíz del proyecto: `scripts/grid.gd`.
- `res://` es como Godot llama a esa raíz.
- Los nombres de nodo importan: el código los busca por nombre con `$Ground`,
  así que si escribes `ground` en minúscula, no lo encontrará.
- Los comentarios del código están en inglés y explican el porqué; el texto del
  juego, en español.
