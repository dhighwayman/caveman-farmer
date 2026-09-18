# 28. La gente, que es una tabla como todo lo demás

Hasta ahora estabas solo en 78400 casillas. En esta lección aparecen veinte
personas: diez en una aldea a un paseo de donde despiertas, y diez repartidas
por donde está su oficio.

- Veinte hojas de sprite **dibujadas**, no generadas, desde una tabla.
- Una tabla nueva en el juego, `Folk`, que es la décima.
- Un nodo que pasea sin necesitar ni física ni caminos.
- Y un pensamiento: la primera vez que ves a alguien.

## El arte no se dibuja veinte veces

Veinte personas no son veinte dibujos. Son seis decisiones tomadas veinte
veces: qué edad, qué constitución, qué color de piel, qué pelo, qué ropa y a
qué se dedica. Una tabla de esas decisiones no se puede desincronizar de sí
misma; veinte hojas hechas a mano, sí.

```bash
python3 tools/make_villagers.py             # escribe assets/villager_NN.png
python3 tools/make_villagers.py preview 3   # ...una en texto, para ver la rejilla
```

Cada hoja tiene **exactamente la forma** de `player_walk.png`: ocho fotogramas
de andar a lo ancho, `SIDE`/`FRONT`/`BACK` a lo alto, celdas de 26x36 y los pies
en el borde de abajo. Eso no es una coincidencia bonita, es la decisión que hace
que un aldeano no necesite montaje propio.

Y una cosa sale mejor que en la hoja del jugador, sin mérito ninguno: la fase es
nuestra. Te acordarás de que `Player.STANDING` es `[2, 0, 2]`, tres números
distintos, porque el generador que dibujó al cavernícola puso las piernas juntas
donde le dio la gana y el número hubo que **medirlo** después. Aquí el paso es un
coseno, así que los dos contactos caen en los fotogramas 0 y 4 y el paso de apoyo
cae en el 2 en las tres filas. Un solo número.

## Dónde vive cada uno

Ésta era la parte con trampa. Una casilla elegida mirando el mapa es una casilla
que resulta estar en el río, o dentro de un árbol, o encima de un vecino.

Así que no se eligieron: se **buscaron**. Para cada uno, a partir del sitio donde
se le quería, hacia fuera, hasta que `World` dijera que sí a las tres preguntas
—se puede pisar, no hay nada creciendo, no hay nadie ya— y la casilla que salió
es la que está escrita en la tabla. Escritas y no buscadas al arrancar, porque la
respuesta no puede cambiar mientras no cambien los números del mundo, que es el
mismo trato que hace `World.FORDS`.

Diez viven a medio minuto de donde despiertas y diez están fuera: la cantera, el
bosque profundo, la marisma. Ese reparto es el asunto. Una aldea que se ve entera
de una vez es una aldea que no tiene nada detrás, y un mundo de este tamaño se
puede permitir gente a la que hay que ir a buscar.

## Un paseo que no necesita caminos

Un aldeano da **un paso de una casilla cada vez**, y solo a una casilla que ya ha
preguntado si se puede pisar. De ahí salen tres cosas gratis:

- No hace falta buscar caminos. Nunca hay una ruta que calcular.
- No se puede quedar atascado a medias en un sitio imposible.
- No hace falta física ni colisiones, porque no hay nada que resolver.

Las diagonales se quedan fuera a propósito: un aldeano que puede ir en diagonal
corta la esquina de una poza, y lo que hace que esto no necesite un camino es que
cada paso sea una casilla que ha comprobado.

Fíjate en cómo pregunta:

```gdscript
var can_stand := Callable()
```

No lo averigua él. Se lo dan hecho. Que una casilla se pueda pisar depende de los
tablones que hayas puesto y de los árboles que hayas talado, y eso es de `main.gd`,
no suyo. Es la misma regla de siempre: **un script manda sobre el estado**.

## Atravesables, de momento

No llevan colisión. Un cuerpo sólido que además se mueve es una cosa que te puede
dejar encajonado contra el río, y aquí no hay nada que una colisión tenga que
resolver. Se puede pasar a través de ellos, que es la misma respuesta que da un
arbusto. El día que tengan algo que decir habrá que volver sobre esto.

## Quién está cerca, sin barrer nada

`_stream_folk` es el único transmisor que **no** recorre el cuadrado buscando qué
le toca. Hay veinte personas y la tabla dice dónde vive cada una, así que la
pregunta "¿quién hay cerca?" son veinte comparaciones en vez de dos mil quinientas
consultas de casilla —y siguen siendo veinte cuando el mundo crezca.

Se sueltan igual que las props, y vuelven de pie en su casa en vez de donde
estaban paseando. Ese salto no lo ve nadie: el cuadrado vivo llega veinticinco
casillas más allá del borde de la pantalla, así que cuando a un aldeano se le
olvida lleva un buen rato sin verse.

## El pensamiento va donde ya se sabía

Como todos. `_notice` ya recorría lo que hay alrededor por orden de importancia,
así que la línea nueva es una más en esa lista. Y pregunta a los aldeanos que ya
están montados, no a la tabla: eso es la diferencia entre **ver** a una persona y
saber que vive una cerca. Una choza detrás de una loma con alguien dentro no es un
encuentro.

## Qué deberías ver

1. Arranca y anda hacia el nordeste: en menos de medio minuto hay gente.
2. La primera vez que te acercas a uno, el pensamiento: *no estoy solo*.
3. Quédate quieto y míralos: se mueven, paran, vuelven a andar, y no todos a la
   vez.
4. Ninguno se mete en el agua ni se planta dentro de un árbol.
5. Vete lejos y vuelve: siguen ahí, aunque no exactamente donde los dejaste.
6. Abre el mapa y camina hasta la cantera: allí hay dos más, y no son los mismos.

## Ficheros al terminar

<<<scripts/folk.gd>>>

<<<scripts/villager.gd>>>

<<<scenes/villager.tscn>>>

<<<scripts/thought.gd>>>

<<<scripts/main.gd>>>
