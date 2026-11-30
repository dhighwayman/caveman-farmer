# Curso: Caveman Farmer desde cero

Construye este juego paso a paso, desde instalar Godot hasta tener un mundo de
280 por 280 casillas repartido en trece zonas — llanada, río, mar, bosque,
cantera, cumbres, páramo, marisma, ciénaga — por el que un cavernícola anda, tala,
pesca, siembra, cruza puentes y duerme junto al fuego, y que te va enseñando a
jugar él solo. No hace falta saber Godot ni GDScript.

El arte ya está hecho: en la lección 0 copias los PNG y te olvidas. Si te
interesa cómo se generaron, está el apéndice al final.

## Lecciones

| # | Lección | Al terminar tienes |
| --- | --- | --- |
| [0](00-instalacion.md) | Instalar Godot y crear el proyecto | Una ventana que abre |
| [1](01-ajustes.md) | Ajustes del proyecto y controles | La base para que el pixel art se vea nítido |
| [2](02-rejilla-y-suelo.md) | La rejilla y el suelo | Un campo de hierba |
| [3](03-jugador-y-andar.md) | El jugador, la cámara y el ciclo de andar | Un cavernícola que camina en tres direcciones |
| [4](04-casilla-y-plantar.md) | La casilla activa y plantar en ella | Un recuadro bajo tus pies y cultivos que crecen |
| [5](05-el-borde.md) | Río, bosque y colisiones | El juego jugable |
| [6](06-salir-del-juego.md) | `Esc` y el diálogo de salir | Pausa y confirmación |
| [7](07-menu-y-fuente.md) | Menú, créditos y la interfaz de píxeles | El juego terminado, con su fuente y su portada |
| [8](08-recursos.md) | Talar, romper y recoger | Recursos y contadores |
| [9](09-energia-y-tiempo.md) | Energía y el paso del tiempo | Barra de energía y ciclo día/noche |
| [10](10-animaciones.md) | Las animaciones del cavernícola | Golpear, coger y sembrar |
| [11](11-orilla-y-linde.md) | La orilla y la linde del bosque | Un borde que no miente |
| [12](12-herramientas-y-taller.md) | Herramientas, barra rápida y taller | Crafteo, durabilidad y un gesto por herramienta |
| [13](13-cansancio-y-casa.md) | Cansarse, dormir y construir una casa | Un día que acaba y una choza de pie |
| [14](14-pesca-y-orilla.md) | Peces en el río y bajar a la orilla | Se pesca con los pies en la arena, y solo donde burbujea |
| [15](15-el-mundo-grande.md) | Un mundo cincuenta veces mayor | Trece zonas, un río con vados y un puente que tiendes tú |
| [16](16-pensamientos.md) | Un cavernícola que piensa | Un tutorial que va dentro del personaje |
| [17](17-hoguera-y-descanso.md) | La hoguera, el descanso y la espera | Dormir cuesta fuego, y dos animaciones que duran |
| [18](18-el-mapa.md) | Un mapa del mundo | `M`, y lo que el mapa destapó de la geografía |
| [19](19-azada-y-semillas.md) | La azada, las semillas y cuatro cultivos | Un campo que devuelve más de lo que metiste |
| [20](20-la-musica.md) | La música de cada sitio | Cinco piezas para trece zonas, con fundido cruzado |
| [21](21-botones.md) | Botones en pantalla | Un botón que pulsa la tecla, y nada más |
| [22](22-el-mapa-pintado.md) | El mapa, pintado | Lo que se gana, lo que se pierde y lo que se conserva |
| [23](23-los-efectos.md) | Los efectos de sonido | Quince ruidos, y la herramienta que los arregla |
| [24](24-lecciones-y-sangrado.md) | Lo que no se puede perder, y un sangrado | Una pista que te para, y celdas que no se pisan |
| [25](25-quieto-y-apuntar.md) | Quedarse quieto, apuntar a la cosa y llenar la pantalla | Tres detalles que solo se ven al final |
| [26](26-labrar-y-avisos.md) | Labrar, semillas en la barra y avisos que no paran el juego | Un principio que no agobia |
| [27](27-arboles-solidos.md) | Árboles que estorban, y la casilla que miras | Un bosque que es un bosque |
| [28](28-la-gente.md) | La gente, que es una tabla como todo lo demás | Veinte vecinos, y ya no estás solo |
| [29](29-menos-ruido.md) | Menos ruido: una vecina, ninguna tarjeta, y tú en el mapa | Tres cambios que quitan |
| [30](30-ocho-direcciones.md) | Ocho direcciones, y girar por el medio | Se le ve andar en diagonal |
| [31](31-suelo-de-dos-caras.md) | El suelo, de dos caras | Claros, calvas y manchas, y ningún trozo igual a otro |
| [32](32-arboles-que-caen.md) | Árboles que se mecen, y que caen | Tres especies, golpes que se notan y un tocón |
| [33](33-cultivos-que-maduran.md) | Cultivos que maduran a la vista | Un campo listo que se mece |
| [34](34-hoguera-y-choza.md) | La hoguera, la choza y lo que salta al golpear | Fuego, humo, astillas y burbujas |
| [35](35-acciones-de-ocho-lados.md) | Las acciones, desde los ocho lados | Tala, pesca y duerme mirando a donde mira |
| [36](36-orillas-de-arena.md) | Orillas de arena | El río y el mar con su borde de PixelLab |
| [37](37-flores-y-puente.md) | Flores, rastrojo y un puente de tablones | Un prado con flores y un puente de verdad |
| [38](38-todos-del-mismo-tamano.md) | Todos del mismo tamaño | Él y los aldeanos, de la misma especie y la misma altura |
| [39](39-restos-y-hierbas.md) | Restos, hierbas, tocones y menos de todo | Lo que dejas se recoge, y lo recogido tarda un día |
| [40](40-hogueras-y-troncos.md) | Hogueras que se apagan, troncos que no son muros | Un campamento al que se vuelve, y un bosque que se cruza |
| [41](41-ver-y-guardar.md) | Ver a través, saber dónde y guardar la partida | Te ves detrás de los árboles, sabes dónde labras y pescas, y puedes volver mañana |
| [42](42-sin-tirones.md) | Sin tirones al andar | La pantalla se desliza sin saltos |
| [43](43-herramientas-y-fronteras.md) | Herramientas en la mano, la caña dibujada, fronteras y el mapa | Andas con lo que llevas, labras con la azada, el sedal llega al agua y el mapa es el juego |
| [44](44-el-claro-y-la-casa.md) | El claro, la hoguera, una casa que se levanta y las rutinas | Despiertas junto al fuego en un claro, la casa grande se construye dando vueltas a su alrededor y los aldeanos siguen rutinas escritas en texto |
| [45](45-la-cinematica.md) | Hace 12.000 años: la cinemática del principio | Un plano pixelado que baja del cielo por las montañas hasta el páramo y se funde con el juego en la hoguera donde despiertas; las hogueras cortan el paso |
| [46](46-cuerpos-flores-huellas.md) | Cuerpos, flores de pie, huellas y campos que tardan días | Los aldeanos tienen cuerpo, las flores se ordenan como los árboles, todos dejan huellas que se borran y los cultivos tardan días del reloj del juego |
| [47](47-paseos-nuevos.md) | Paseos nuevos: dos piernas y la herramienta en la mano | Los seis paseos rehechos con el modo v3 de PixelLab: se ven las dos piernas de lado y la herramienta en todas las direcciones |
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

Si editas una lección y rompes algo, esto lo detecta. Los veintiocho puntos de
control arrancan limpios, y los ficheros que produce la última lección son
idénticos byte a byte a los del juego terminado que tienes al lado.

Una lección intermedia puede repartir una versión de un fichero que el juego
terminado ya no tiene — `main.gd` aparece en doce lecciones —, y eso está bien:
lo único que se exige de una versión intermedia es que arranque limpia. Lo que
tiene que coincidir con el repositorio es **la última aparición** de cada
fichero.

## Convenios

- Las rutas van desde la raíz del proyecto: `scripts/grid.gd`.
- `res://` es como Godot llama a esa raíz.
- Los nombres de nodo importan: el código los busca por nombre con `$Ground`,
  así que si escribes `ground` en minúscula, no lo encontrará.
