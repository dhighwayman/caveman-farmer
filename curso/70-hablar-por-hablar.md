# 70. Hablar por hablar

Hasta ahora los vecinos solo hablaban cuando tenían algo que pedirte: un oficio
que enseñarte, un edificio, un encargo. Una vez instalados, hablar con ellos
fuera de su taller daba siempre la misma frase, el consejo de su oficio. Y entre
ellos se decían cinco frases sueltas, las mismas para todos.

En esta lección el pueblo empieza a hablar por hablar, sin misiones nuevas: solo
historia y trato.

- **Cada vecino tiene una historia**, en capítulos (`Urko_Recuerdo1`,
  `Urko_Recuerdo2`...). Cada día que hablas con alguien te cuenta el siguiente,
  y **tu personaje le contesta**: las frases de `Yo` salen en un globo sobre tu
  cabeza. El último capítulo cierra la amistad.
- Cuando ya te ha contado lo de hoy, te dice **una frase según el momento**:
  con hambre, con lluvia, junto al fuego al atardecer o un comentario cualquiera,
  y de vez en cuando el consejo de su oficio de siempre.
- **Te saludan al pasar**, una vez por momento del día, sin pararte.
- **Charlan entre ellos lo que tienen escrito**: cada pareja tiene sus
  conversaciones, y hay otras que vale para cualquiera.
- **Al atardecer, junto a la hoguera**, si estás cerca, los que están sentados
  cuentan una historia entre todos.

Todas las palabras siguen en Yarn, en `data/dialogos/`. El código solo decide
cuál toca.

## Las palabras

Cada vecino gana en su `.yarn` cinco **montones** (`Saludo`, `Charla`, `Lluvia`,
`Fuego` y `Hambre`), de los que se dice una frase al azar, y tres
**recuerdos**, que se leen enteros. En un recuerdo, las líneas de `Yo:` las dice
tu personaje. Este es el de Urko; los demás siguen igual:

<!-- código: data/dialogos/urko.yarn -->
**`data/dialogos/urko.yarn`**

```text
// Urko, el carpintero: enseña el hacha y quiere una carpintería.
// Un nodo por momento (Dialogue.MOMENTS). Los dibujos de cada frase van en
// su etiqueta #signos:, separados por comas; una tecla, {tecla("gather")}.
//
// La historia del pueblo: hace años, el invierno largo y un oso enorme
// echaron al clan de este claro. Urko, el más viejo, se quedó a cuidar el
// fuego, que no se ha apagado nunca. Los demás se desperdigaron, y vuelven
// uno a uno al ver humo nuevo.

title: Urko_Conoce
---
Urko: Así que eras tú. Llevo días viendo humo nuevo desde mi rincón, y no me lo creía.
Urko: Soy Urko. Cuando el invierno largo vació este claro, yo me quedé. Alguien tenía que cuidar el fuego.
Urko: Tantas lunas avivándolo para nadie... y llegas tú y levantas una casa. El clan diría que es una señal.
Urko: Pero con esas manos no llegarás lejos. Con un hacha talarías un árbol en cuatro golpes, y yo sé hacerlas.
===

title: Urko_Cuenta
---
Urko: El hacha no se cansa, pero el brazo sí. Si se te rompe, ven a mi carpintería: con madera y piedra te hago otra. #signos:wood,arrow,axe
===

title: Urko_Gracias
---
Urko: ¡Mírala! Mi carpintería, con su techo y su banco. Hacía años que no dormía bajo algo que no goteara.
Urko: Gracias por tu esfuerzo. Entra siempre que quieras: allí te hago hachas, y puedes guardar tu madera. #signos:wood,arrow,axe
Urko: Y ahora que hay dos casas, el humo se verá desde más lejos. Quién sabe quién más volverá.
===

title: Urko_Banco
---
Urko: Este es mi banco. Aquí te hago un hacha cuando la necesites: háblame {tecla("gather")} y elige qué fabricar.
===

title: Urko_Monton
---
Urko: Y esa pila es para tu madera. Déjala {tecla("gather")} al pasar: la guardada la puedes gastar en cualquier sitio.
===

// Lo que dice cuando no hay nada que pedirte (lección 70). Saludo, Charla,
// Lluvia, Fuego y Hambre son montones: se dice una frase al azar. Cada
// Recuerdo es un capítulo de su historia, uno al día que habléis; lo que
// dice Yo lo dice tu personaje.

title: Urko_Saludo
---
Urko: ¡Eh, tú! Ven a verme cuando quieras, que a mi edad las visitas se agradecen.
Urko: ¿Ya trabajando? Así se levanta un pueblo. #signos:hello
Urko: Buenas, muchacho. Hoy me crujen menos las rodillas.
Urko: Ahí va el que despertó el claro. #signos:hello
===

title: Urko_Charla
---
Urko: Antes en este claro se oían niños todo el día. Ahora se oyen hachas. No está mal, para empezar.
Urko: La madera de roble es dura y terca, como yo. Por eso nos llevamos bien.
Urko: Cuando era joven tumbaba un árbol antes del mediodía. Ahora tardo un poco más. Bastante más.
Urko: Si ves un árbol con la corteza roída, no lo tales: ahí come algún bicho, y también tiene derecho.
Urko: Me gusta ver tu casa desde la mía. Por las noches veo tu fuego y duermo mejor.
===

title: Urko_Lluvia
---
Urko: Lluvia. A los árboles les viene bien, y a mis huesos fatal.
Urko: Con este tiempo la madera pesa el doble. Mejor dejarla secar bajo techo.
Urko: Cuando llovía, el clan entero se metía en la casa grande y se contaban historias. Echo de menos el ruido.
===

title: Urko_Fuego
---
Urko: Doce inviernos cuidando este fuego. Y ahora hay quien se sienta conmigo.
Urko: Mira cómo chisporrotea. Está contento, el fuego. Lo sé porque lo conozco. #signos:fire
Urko: Siéntate un rato. El trabajo puede esperar hasta mañana.
===

title: Urko_Hambre
---
Urko: Las tripas me suenan más que el hacha. Mira a ver qué falta en los almacenes.
Urko: Un viejo con hambre es un viejo gruñón. Y yo ya era gruñón antes.
===

title: Urko_Recuerdo1
---
Urko: ¿Sabes qué es lo más difícil de cuidar un fuego tú solo? No es la leña. Es la noche.
Yo: ¿La noche?
Urko: Las noches largas, sin nadie con quien hablar. Al final le hablaba al fuego.
Urko: No contesta, pero escucha mejor que mucha gente. #signos:fire
Yo: Pues ahora me tienes a mí. Y yo contesto.
Urko: Ja. Eso ya lo veo. Hablas casi tanto como el fuego crepita.
===

title: Urko_Recuerdo2
---
Urko: En aquel poste de la plaza hice una marca por cada invierno que pasé solo. Doce marcas.
Yo: Doce inviernos... ¿Nunca pensaste en irte tú también?
Urko: Cada invierno. Pero pensaba: si me voy, el fuego se apaga, y si se apaga, nadie volverá.
Urko: Era una idea tonta. Un fuego no hace volver a nadie.
Yo: A mí me trajo. Y detrás de mí vinieron los demás.
Urko: ... Sí. Este invierno no haré ninguna marca.
===

title: Urko_Recuerdo3
---
Urko: El clan tenía un nombre para quien devuelve el fuego a un sitio vacío: el que despierta.
Urko: Se lo daban a muy poca gente. Mi abuelo lo contaba de una mujer que vino del norte, hace mucho.
Yo: ¿Y qué pasó con ella?
Urko: Que se quedó, y el claro tuvo pueblo durante generaciones. Por eso lo cuento.
Urko: Tú eres el que despierta, muchacho. Y para mí, algo más: un amigo. #signos:hello,house
===
```
<!-- /código -->

<!-- código: data/dialogos/tarsa.yarn -->
**`data/dialogos/tarsa.yarn`**

```text
// Tarsa, la cantera: enseña el pico y quiere una cantería. Talló las piedras
// del viejo pueblo, y la del mamut de la plaza.

title: Tarsa_Conoce
---
Tarsa: Vi el humo desde los riscos y pensé: o Urko se ha vuelto loco, o el claro vuelve a vivir.
Tarsa: Soy Tarsa. Antes del invierno largo, yo tallaba la piedra de este pueblo. Las del hogar las puse yo.
Tarsa: Urko dice que trabajas como un buey. Con un pico sacarías piedra de las rocas sin dejarte las manos.
===

title: Tarsa_Cuenta
---
Tarsa: La piedra tiene vetas, como la madera: golpéala por donde quiere romperse. Si se te rompe el pico, búscame en la cantería. #signos:stone,arrow,pick
===

title: Tarsa_Gracias
---
Tarsa: Mi cantería... Huele a polvo de piedra, como antes. No sabes cuánto lo echaba de menos.
Tarsa: Gracias por tu esfuerzo. Entra siempre que quieras: allí te hago picos, y puedes guardar tu piedra. #signos:stone,arrow,pick
Tarsa: Algún día te contaré lo del mamut que había en la plaza. Pero hoy no: hoy toca celebrarlo.
===

title: Tarsa_Banco
---
Tarsa: Aquí labro los picos. Háblame {tecla("gather")} cuando necesites uno y elige qué fabricar.
===

title: Tarsa_Monton
---
Tarsa: Y ese montón es para tu piedra. Déjala {tecla("gather")} aquí: la guardada la puedes gastar en cualquier sitio.
===

// Lo que dice cuando no hay nada que pedirte (lección 70); ver urko.yarn.

title: Tarsa_Saludo
---
Tarsa: ¡Hola! Tienes polvo de piedra en el pelo. Te queda bien. #signos:hello
Tarsa: ¿Has visto qué vetas tiene la roca del este? Preciosas.
Tarsa: Buenas. Si Urko te cuenta algo de mí, no te lo creas.
Tarsa: ¡Eh! Cuidado con los dedos cuando piques, que luego no se pega nada. #signos:pick
===

title: Tarsa_Charla
---
Tarsa: Cada piedra tiene una forma dentro. Yo solo le quito lo que sobra.
Tarsa: Urko dice que soy terca. Urko le habla a un fuego. Tú dirás quién está peor.
Tarsa: Mi madre tallaba cuencos de piedra tan finos que se veía la luz a través. Yo aún no he aprendido.
Tarsa: Cuando el pueblo tenga muros de piedra, ningún invierno nos echará otra vez.
Tarsa: La obsidiana corta como un diente de lobo. Trátala con respeto. #signos:obsidian
===

title: Tarsa_Lluvia
---
Tarsa: La lluvia limpia la piedra y se ven mejor las vetas. Es el mejor día para elegir roca.
Tarsa: Con agua la piedra resbala. Ve con cuidado por los riscos.
===

title: Tarsa_Fuego
---
Tarsa: Esas piedras del hogar las tallé yo, hace años. Aguantaron todo este tiempo. #signos:stone,fire
Tarsa: Al fuego se le ven otras caras a la gente. A Urko se le ve hasta simpático.
===

title: Tarsa_Hambre
---
Tarsa: Con el estómago vacío se me tuerce el cincel. Hace falta llenar los almacenes.
Tarsa: Picar piedra sin comer es como picar con los dientes.
===

title: Tarsa_Recuerdo1
---
Tarsa: Mi madre me enseñó a escuchar la piedra. Le das un golpecito y te dice por dónde quiere partirse.
Yo: ¿Y a mí me lo dirá?
Tarsa: Si dejas de darle como si te debiera algo, a lo mejor.
Tarsa: Prueba un día: golpe suave, oreja cerca. La piedra buena canta; la mala, tose. #signos:stone
===

title: Tarsa_Recuerdo2
---
Tarsa: Te prometí contarte lo del mamut. El invierno antes del invierno largo, el clan cazó uno enorme.
Tarsa: Con sus huesos levanté una figura en la plaza. Tardé una estación entera. Era lo mejor que había hecho nunca.
Yo: ¿Y qué le pasó?
Tarsa: Cuando nos fuimos, se cayó. Los animales se llevaron los huesos por todo el valle.
Tarsa: Durante años pensé que lo mejor de mí se había quedado tirado ahí. Ahora pienso que solo estaba esperando.
===

title: Tarsa_Recuerdo3
---
Tarsa: ¿Sabes de qué tengo miedo? De que vuelva un invierno así.
Yo: Si vuelve, esta vez estaremos juntos. Con casas de verdad.
Tarsa: Eso mismo me dijo Urko. Pero en tu boca me lo creo más.
Tarsa: No se lo digas. Se le subiría a la cabeza.
Tarsa: Eres buena gente. Si alguna vez quieres aprender a tallar, ya sabes dónde estoy. #signos:hello,pick
===
```
<!-- /código -->

<!-- código: data/dialogos/ameka.yarn -->
**`data/dialogos/ameka.yarn`**

```text
// Ameka, la pescadora: enseña la caña y quiere un pesquero. Cuando el clan
// se deshizo bajó al mar.

title: Ameka_Conoce
---
Ameka: ¡Eh, tú! ¿Eres el que ha despertado el claro? Desde la playa se veía un humo, luego dos, luego tres.
Ameka: Soy Ameka. Cuando el clan se deshizo, yo bajé al mar. Viví de caracolas y de lo que el agua quiso darme.
Ameka: Pero el mar es traicionero, y estos ríos están llenos de truchas. Con una caña podrías sacarlas. Yo sé hacerlas.
===

title: Ameka_Cuenta
---
Ameka: Los peces no son tontos: si dejan de picar, cambia de orilla. Y fíjate en dónde saltan, que ahí hay banco. #signos:rod
===

title: Ameka_Gracias
---
Ameka: ¡Un pesquero de verdad, con sus rejillas! Mi abuela tenía uno igual, junto a este mismo río.
Ameka: Gracias por tu esfuerzo. Entra siempre que quieras: allí te hago cañas, y puedes guardar tu pescado. #signos:rod
===

title: Ameka_Banco
---
Ameka: Aquí remiendo sedales y hago cañas. Háblame {tecla("gather")} cuando necesites una y elige qué fabricar.
===

title: Ameka_Monton
---
Ameka: Y en esas rejillas puedes dejar tu pescado. Déjalo {tecla("gather")}: el guardado lo puedes gastar en cualquier sitio.
===

// Lo que dice cuando no hay nada que pedirte (lección 70); ver urko.yarn.

title: Ameka_Saludo
---
Ameka: ¡Hola! Hoy el río viene alegre, se nota en el ruido. #signos:hello
Ameka: ¿Qué tal? Hueles a madera. Mejor que a pescado, eso seguro.
Ameka: ¡Eh! Si vas al río, mira dónde saltan las truchas. #signos:rod
Ameka: Buenas. Hoy he visto una garza. Eso es que hay pesca.
===

title: Ameka_Charla
---
Ameka: El río nunca es el mismo dos días seguidos. Por eso nunca me aburro de mirarlo.
Ameka: En el mar el agua sabe a sal y a soledad. Aquí sabe a montaña. Me gusta más.
Ameka: Mi abuela decía que los peces oyen las risas. Por eso ella pescaba callada y yo no pesco nada.
Ameka: Las truchas grandes se esconden bajo las raíces. Son listas, como las abuelas.
Ameka: Algún día haré una barca. Pequeña, para ir río abajo y volver.
===

title: Ameka_Lluvia
---
Ameka: ¡Lluvia! Los peces suben a comer los bichos que caen al agua. Buen día para la caña. #signos:rod
Ameka: Ya estoy mojada de todas formas. Qué más da un poco más.
===

title: Ameka_Fuego
---
Ameka: En la playa encendía un fuego pequeño cada noche, solo para tener algo que mirar.
Ameka: Este fuego huele a pino. El de la playa olía a algas. Prefiero este.
===

title: Ameka_Hambre
---
Ameka: Una pescadora con hambre... ¡qué vergüenza! Hay que llenar el almacén.
Ameka: Hasta los peces me miran con pena hoy.
===

title: Ameka_Recuerdo1
---
Ameka: Mi abuela tenía su pesquero justo donde está el mío. Yo de pequeña le robaba las truchas de las rejillas.
Yo: ¿Y no te pillaba?
Ameka: Siempre. Me hacía limpiarlas todas. Así aprendí.
Ameka: Ahora cada vez que limpio una trucha me acuerdo de ella. Es como si siguiera aquí. #signos:rod
===

title: Ameka_Recuerdo2
---
Ameka: ¿Quieres saber cómo era la playa? Arena hasta donde llega la vista, y el mar que no para de hablar.
Ameka: Al principio me gustaba. Luego me di cuenta de que hablaba solo, como yo.
Yo: ¿Por qué no volviste antes?
Ameka: Porque no había a qué volver. Hasta que vi tu humo. Y luego otro. Y luego otro.
Ameka: Guardo una caracola de aquella playa. Si te la pones en la oreja, se oye el mar. Pero ya no me hace falta.
===

title: Ameka_Recuerdo3
---
Ameka: Le he puesto nombre a una poza del río, la de las piedras blancas.
Yo: ¿Cómo se llama?
Ameka: La poza del que despierta. Por ti. Es donde mejor pican.
Ameka: No te rías. En el clan se ponían nombres a las pozas por la gente que se quería.
Ameka: Así que ya lo sabes. #signos:hello,rod
===
```
<!-- /código -->

<!-- código: data/dialogos/bruk.yarn -->
**`data/dialogos/bruk.yarn`**

```text
// Bruk, el labrador: enseña la azada y quiere un granero. Se llevó las
// semillas de los campos del clan y no se atrevió a sembrarlas.

title: Bruk_Conoce
---
Bruk: Huele a pescado y a humo. Igual que antes. Por fin.
Bruk: Soy Bruk. Me fui con el invierno largo, pero me llevé esto: una bolsa de semillas de los campos del clan.
Bruk: Las he guardado todos estos años sin atreverme a sembrarlas. Con una azada abrirías surcos, y la tierra haría el resto.
===

title: Bruk_Cuenta
---
Bruk: Ara {tecla("gather")} con la azada, siembra {tecla("gather")} y ten paciencia: en unos días la tierra devuelve más de lo que le das. #signos:hoe,plot
===

title: Bruk_Gracias
---
Bruk: Un granero. ¿Sabes lo que significa? Que este invierno nadie en el claro pasará hambre.
Bruk: Gracias por tu esfuerzo. Entra siempre que quieras: allí te hago azadas, y puedes guardar tus semillas y tu hierba. #signos:hoe,plot
===

title: Bruk_Banco
---
Bruk: Aquí te hago una azada cuando la necesites. Háblame {tecla("gather")} y elige qué fabricar.
===

title: Bruk_Monton
---
Bruk: Y en esas tinajas guardo semillas y hierba. Déjalas {tecla("gather")}: lo guardado lo puedes sembrar o gastar en cualquier sitio.
===

// Lo que dice cuando no hay nada que pedirte (lección 70); ver urko.yarn.

title: Bruk_Saludo
---
Bruk: Buenas. La tierra está blanda hoy. Buena para la azada. #signos:hello,hoe
Bruk: ¿Cómo van tus surcos? Riégalos con paciencia.
Bruk: Hola. No pises lo sembrado, que lo noto desde aquí.
Bruk: Eh. Hoy huele a tierra mojada. Me gusta.
===

title: Bruk_Charla
---
Bruk: Una semilla parece poca cosa. Pero dentro lleva un campo entero, plegado.
Bruk: No hablo mucho. Las plantas tampoco, y crecen igual.
Bruk: Mi padre sabía cuándo sembrar mirando a las golondrinas. Yo aún las miro, pero no me dicen nada.
Bruk: El lino es terco: crece donde quiere. Como alguno que yo me sé.
Bruk: Lo mejor del campo es la espera. Lo peor, también.
===

title: Bruk_Lluvia
---
Bruk: Lluvia. Hoy la tierra bebe sola, y yo descanso. #signos:plot
Bruk: Cada gota es una semilla que no se seca. No me quejo.
===

title: Bruk_Fuego
---
Bruk: Al fuego se me cierran los ojos. Es lo que tiene madrugar.
Bruk: Antes tostábamos granos en las brasas y los comíamos calientes. Sabían a fiesta.
===

title: Bruk_Hambre
---
Bruk: Tanto grano guardado durante años, y ahora pasamos hambre. Hay que llenar los almacenes.
Bruk: Con hambre la azada pesa como un tronco.
===

title: Bruk_Recuerdo1
---
Bruk: ¿Sabes cuántas semillas había en la bolsa? Las contaba cada noche. Trescientas doce.
Yo: ¿Cada noche?
Bruk: Por si faltaba alguna. Por si se las comían los ratones. Por si me equivocaba al sembrarlas.
Bruk: Era más fácil contarlas que sembrarlas. Contar no da miedo. #signos:plot
===

title: Bruk_Recuerdo2
---
Bruk: El invierno largo heló los campos del clan antes de la cosecha. Mi padre se quedó mirándolos un día entero.
Bruk: Luego me dio la bolsa y me dijo: guárdala, que esto no se acaba aquí.
Yo: Y la guardaste.
Bruk: Demasiado tiempo. Él quería que la sembrara, no que la contara.
Bruk: Ahora cada surco que abres es un poco suyo. Lo pienso cada mañana.
===

title: Bruk_Recuerdo3
---
Bruk: Tú sembraste sin miedo. Yo no habría sido capaz solo.
Yo: Tú me diste la azada. Sin ella no habría sembrado nada.
Bruk: Pues entre los dos, entonces. Como debe ser.
Bruk: Ya no cuento las semillas. Cuento los amigos. Y tú eres el primero. #signos:hello,hoe
===
```
<!-- /código -->

<!-- código: data/dialogos/ruma.yarn -->
**`data/dialogos/ruma.yarn`**

```text
// Ruma, el guardián del fuego: enseña la hoguera y quiere un taller, donde
// inventa. Huyó del oso como todos, y Urko cuidó su fuego por él.
// Su taller no guarda nada: no tiene nodo Ruma_Monton.

title: Ruma_Conoce
---
Ruma: Así que es verdad. El fuego del claro sigue vivo.
Ruma: Soy Ruma. Yo era el guardián de ese fuego. Cuando llegó el oso, huí como todos... y Urko lo mantuvo vivo por mí.
Ruma: No puedo devolverle esos años, pero a ti puedo enseñarte algo: a hacer una hoguera que puedas llevar contigo.
===

title: Ruma_Cuenta
---
Ruma: Una hoguera arde una noche entera. Dormir {tecla("gather")} junto a ella te devuelve las fuerzas, estés donde estés. #signos:fire
===

title: Ruma_Gracias
---
Ruma: Mi taller... Aquí dentro se me ocurren cosas. Llevaba años con la cabeza llena y las manos vacías.
Ruma: Gracias por tu esfuerzo. Entra cuando quieras: allí te hago hogueras, y te enseño a hacer vallas, carteles y bancos. #signos:fire
===

title: Ruma_Banco
---
Ruma: En este banco invento cosas. Háblame {tecla("gather")} y elige qué hacer: lo que hagas lo llevas en el inventario, y desde allí lo pones donde quieras.
===

// Lo que dice cuando no hay nada que pedirte (lección 70); ver urko.yarn.

title: Ruma_Saludo
---
Ruma: ¡Hola! Tengo una idea nueva. Bueno, tengo cinco, pero una es buena. #signos:hello
Ruma: ¿Qué tal? ¿Se te ha roto algo? Me encanta arreglar cosas rotas.
Ruma: Buenas. Hoy el viento viene del norte. Las hogueras tirarán bien. #signos:fire
Ruma: ¡Eh! ¿Has visto cómo arde la resina? Es como fuego que gotea.
===

title: Ruma_Charla
---
Ruma: Si atas dos palos en cruz, aguantan más que uno solo. Lo mismo pasa con la gente.
Ruma: He pensado en una piedra redonda que ruede. Pero no sé para qué serviría. Ya se me ocurrirá.
Ruma: El fuego necesita tres cosas: leña, aire y alguien que lo cuide. La tercera es la más difícil.
Ruma: Me gusta tu valla. Bueno, mi valla. Bueno, nuestra valla.
Ruma: Urko y yo no hablamos de aquella noche. No hace falta. Él sabe, y yo sé que sabe.
===

title: Ruma_Lluvia
---
Ruma: La lluvia apaga las hogueras de fuera. La que está en el corazón, no. Esa frase es mía, puedes usarla. #signos:fire
Ruma: Con lluvia invento mejor. No hay nada que hacer fuera y la cabeza se pone a dar vueltas.
===

title: Ruma_Fuego
---
Ruma: Míralo. Doce años sin apagarse. Y no fui yo quien lo cuidó. #signos:fire
Ruma: Ese chasquido es la resina. Cuando lo oigo me acuerdo de cuando era aprendiz.
===

title: Ruma_Hambre
---
Ruma: Sin comer no se me ocurre nada. Bueno, se me ocurre comer. Faltan cosas en los almacenes.
Ruma: Inventaría algo para no tener hambre, pero tengo demasiada hambre para inventar.
===

title: Ruma_Recuerdo1
---
Ruma: Yo era el guardián del fuego. Era lo único que tenía que hacer: no dejar que se apagara.
Ruma: Y la noche del oso, eché a correr como todos. Ni siquiera miré atrás.
Yo: Tenías miedo. Cualquiera lo habría tenido.
Ruma: Urko también tenía miedo, y se quedó.
Ruma: No te lo cuento para que me consueles. Te lo cuento porque eres el primero al que se lo cuento.
===

title: Ruma_Recuerdo2
---
Ruma: Todos esos años lejos, inventaba cosas en la cabeza. Trampas, cuencos, tejados. Y no hacía ninguna.
Yo: ¿Por qué no?
Ruma: Porque no tenía para quién. Una valla sin pueblo es solo un montón de palos.
Ruma: Ahora tengo un taller y gente que usa lo que hago. Tú usas lo que hago. #signos:house
Ruma: No sabes lo que es eso para alguien como yo.
===

title: Ruma_Recuerdo3
---
Ruma: Ayer le di las gracias a Urko. Por fin. Por el fuego.
Yo: ¿Y qué te dijo?
Ruma: Que ya era hora, y que le debía doce inviernos de leña. Luego se rió. Hacía años que no le oía reír.
Ruma: Eso también te lo debo a ti. Trajiste de vuelta el fuego, y con él a todos nosotros.
Ruma: Cuando quieras inventamos algo juntos. Los amigos inventan mejor. #signos:hello,fire
===
```
<!-- /código -->

<!-- código: data/dialogos/dako.yarn -->
**`data/dialogos/dako.yarn`**

```text
// Dako, el cazador: enseña la lanza y quiere un ahumadero. Lleva desde el
// invierno largo siguiendo al oso que echó al clan del claro.

title: Dako_Conoce
---
Dako: Quieto. No te muevas... Vale, era una ardilla. Perdona: son muchos años durmiendo con un ojo abierto.
Dako: Soy Dako, el cazador del clan. Fue un oso, ¿sabes? Uno enorme bajó al claro aquel invierno, y todos huyeron.
Dako: Lo sigo desde entonces. Pero eso es para otro día. Con una lanza tendrías carne de conejo y de ardilla.
===

title: Dako_Cuenta
---
Dako: Acércate despacio y contra el viento: un animal quieto es más fácil de cazar {tecla("gather")} que uno que huye. #signos:spear
===

title: Dako_Gracias
---
Dako: Un ahumadero. La carne aguantará el invierno colgada ahí, y ya no tendré que comerla cruda en el monte.
Dako: Gracias por tu esfuerzo. Entra siempre que quieras: allí te hago lanzas, y puedes guardar tu carne. #signos:spear
Dako: Y cuando estés listo, ven a hablarme del oso. Tengo un plan, y Ruma tendrá que echarnos una mano.
===

title: Dako_Banco
---
Dako: Aquí te hago una lanza cuando la necesites. Háblame {tecla("gather")} y elige qué fabricar.
===

title: Dako_Monton
---
Dako: Y ahí cuelga la carne, al humo. Deja la tuya {tecla("gather")}: la guardada la puedes gastar en cualquier sitio.
===

// Lo que dice cuando no hay nada que pedirte (lección 70); ver urko.yarn.

title: Dako_Saludo
---
Dako: Te he oído llegar desde lejos. Pisa más suave. #signos:hello
Dako: Buenas. Hay rastro de conejo junto al camino.
Dako: Eh. No te muevas... nada, era el viento. Hola.
Dako: Hola. Hoy el bosque está tranquilo. Demasiado tranquilo.
===

title: Dako_Charla
---
Dako: Un buen cazador pasa más tiempo mirando que tirando.
Dako: Las ardillas se ríen de mí. Lo sé. Las oigo.
Dako: El conejo no huye porque sea cobarde. Huye porque es listo. Aprende de él.
Dako: Dormir bajo techo es raro. Oigo demasiado poco. Pero me acostumbro. #signos:house,sleep
Dako: Nunca caces más de lo que el pueblo puede comer. El bosque lo recuerda.
===

title: Dako_Lluvia
---
Dako: Con lluvia se borran los rastros. Hoy no se caza bien.
Dako: La lluvia tapa el olor. Hoy los animales no te oirán llegar. #signos:spear
===

title: Dako_Fuego
---
Dako: Al fuego es el único sitio donde duermo con los dos ojos cerrados.
Dako: Hace años que no me sentaba con nadie a mirar las llamas. Se me había olvidado cómo era.
===

title: Dako_Hambre
---
Dako: Un cazador con hambre caza mal: se le nota la prisa. Hay que llenar los almacenes.
Dako: Sin carne en el ahumadero no hay quien piense en otra cosa.
===

title: Dako_Recuerdo1
---
Dako: ¿Ves esta cicatriz en el hombro? Me la hizo el oso, la noche que bajó al claro.
Yo: ¿Te enfrentaste a él?
Dako: Me puse entre él y los demás mientras huían. Era joven y bastante tonto.
Dako: Aguanté lo justo para que salieran todos. Luego eché a correr yo también. #signos:spear
===

title: Dako_Recuerdo2
---
Dako: Desde entonces sigo su rastro. No por venganza, aunque al principio sí.
Dako: Siguiéndolo aprendí a leer el bosque: dónde come, dónde duerme, cuándo tiene miedo.
Yo: ¿Un oso tiene miedo?
Dako: Todo lo que vive tiene miedo de algo. Hasta los osos. Hasta yo.
Dako: Saberlo me hizo mejor cazador. Y creo que mejor persona.
===

title: Dako_Recuerdo3
---
Dako: Muchos años cazando solo. Me había acostumbrado a no hablar con nadie.
Dako: Y ahora vengo al claro y hay alguien que me pregunta qué tal el día. Tú.
Yo: Pues qué tal el día, Dako.
Dako: Bien. Mejor que bien. Gracias por preguntar.
Dako: Si algún día te pierdes en el bosque, silba dos veces. Iré a buscarte. Es lo que se hace por un amigo. #signos:hello,spear
===
```
<!-- /código -->

<!-- código: data/dialogos/brak.yarn -->
**`data/dialogos/brak.yarn`**

```text
// Brak, el cocinero: no es del clan. Llega oliendo tu primera cosecha y
// quiere una cantina, donde cocina lo que siembras.

title: Brak_Conoce
---
Brak: ¡Ese olor! Trigo recién cortado... Llevo tres valles siguiéndolo con la nariz.
Brak: Soy Brak, y cocino. No soy de vuestro clan, pero un pueblo que siembra es un pueblo que necesita un cocinero.
Brak: Ayúdame a levantar una cantina y te cocino todo lo que coseches. Te lo prometo por mi cucharón.
===

title: Brak_Cuenta
---
Brak: Tráeme lo que coseches: con trigo, cebada, lentejas y guisantes hago platos que levantan a un muerto. #signos:plot,arrow,full
===

title: Brak_Gracias
---
Brak: ¡Mi cantina! Con su fuego y sus vasijas. Esta noche cena todo el pueblo, y tú el primero.
Brak: Gracias por tu esfuerzo. Entra siempre que quieras: allí te cocino, y puedes guardar tu cosecha. #signos:plot,arrow,full
===

title: Brak_Banco
---
Brak: Aquí, junto al fuego, te cocino lo que traigas. Háblame {tecla("gather")} y elige un plato: comértelo te devuelve las fuerzas al momento.
===

title: Brak_Monton
---
Brak: Y en esas vasijas puedes guardar tu cosecha. Déjala {tecla("gather")}: la guardada también me sirve para cocinar.
===

// Lo que dice cuando no hay nada que pedirte (lección 70); ver urko.yarn.

title: Brak_Saludo
---
Brak: ¡Hola! Tienes cara de hambre. Ven luego a la cantina. #signos:hello,full
Brak: ¡Buenas! Hoy huele a tomillo por todo el claro.
Brak: ¡Eh, tú! ¿Qué has cosechado hoy? Cuéntamelo todo.
Brak: Saludos. Mi cucharón y yo te deseamos un buen día.
===

title: Brak_Charla
---
Brak: Un guiso es como un pueblo: cada cosa por separado no es gran cosa, pero juntas...
Brak: En mi valle comíamos sopa de pescado todos los días. Todos. Por eso me fui.
Brak: Ameka me trae los peces más gordos. Dice que es casualidad. Yo creo que me quiere.
Brak: La cebada tostada sabe a avellana. Pruébala un día.
Brak: Nunca te fíes de un cocinero delgado. Yo no lo estoy, así que puedes fiarte.
===

title: Brak_Lluvia
---
Brak: ¡Día de lluvia, día de guiso! El cuerpo pide algo caliente. #signos:full
Brak: Con este tiempo la leña de la cantina tira peor. Tendré que soplar más.
===

title: Brak_Fuego
---
Brak: Fuego, gente alrededor y algo al calor. No necesito más para ser feliz.
Brak: ¿Ves cómo se ríen? Eso no lo da la carne. Lo da comer juntos.
===

title: Brak_Hambre
---
Brak: ¡Un cocinero en un pueblo con hambre! Esto no puede ser. Llena los almacenes, por favor.
Brak: Con las vasijas vacías no hay magia que valga.
===

title: Brak_Recuerdo1
---
Brak: Mi clan vivía junto a un lago, tres valles más allá. Gente buena, pero solo sabían hacer sopa de pescado.
Yo: ¿Y por eso te fuiste?
Brak: Me fui porque quería probar todo lo que crece. El trigo, las lentejas, la miel...
Brak: Mi madre me dio su cucharón y me dijo: vuelve cuando sepas cocinar algo que no sea pescado. #signos:full
===

title: Brak_Recuerdo2
---
Brak: He cocinado en muchos sitios. Para cazadores, para pastores, para gente que no me dio ni las gracias.
Brak: Pero nunca me había quedado en ninguno. Siempre faltaba algo.
Yo: ¿Y aquí qué tiene?
Brak: Aquí comen juntos, alrededor del fuego. Y alguien siembra lo que yo cocino. Eso no lo había visto nunca.
===

title: Brak_Recuerdo3
---
Brak: Un día volveré a mi valle a ver a mi madre. Le llevaré algo de tu cosecha.
Brak: Y cuando me pregunte dónde aprendí a cocinar, le diré: en un claro donde la gente se cuida.
Yo: Dile que vuelva contigo. Aquí cabe más gente.
Brak: ¿Lo dices en serio? Entonces tú y yo somos amigos de verdad. Te guardo siempre el mejor plato. #signos:hello,full
===
```
<!-- /código -->

Lo que se dicen entre ellos va en un fichero nuevo, `corrillos.yarn`. Un
`Corrillo_Tarsa_Urko_1` es una charla entre esos dos, con los nombres en orden
alfabético; un `Corrillo_1` vale para cualquier pareja: `A` es quien empieza y
`B` quien contesta, así que no puede decir de quién se trata. Un `Fuego_1` es
una historia para el corro de la hoguera, y solo se cuenta si están sentados
todos los que hablan en ella:

<!-- código: data/dialogos/corrillos.yarn -->
**`data/dialogos/corrillos.yarn`**

```text
// Lo que se dicen los vecinos entre ellos (lección 70).
//
// Corrillo_<A>_<B>_<n>: lo que charlan esos dos cuando tienen el día hecho,
// con los dos nombres en orden alfabético; se dicen en orden, el primero que
// no hayas oído. Corrillo_<n>: para cualquier pareja; A es quien empieza y B
// quien contesta, así que no digas de quién se trata.
// Fuego_<n>: un cuento al atardecer, en el corro de la hoguera, si estás
// cerca y están sentados todos los que hablan en él.

title: Corrillo_Tarsa_Urko_1
---
Tarsa: Urko, ¿sigues hablándole al fuego?
Urko: Solo cuando no hay nadie más listo con quien hablar.
Tarsa: Entonces le hablarás mucho.
Urko: Cada día menos. Ahora estás tú. #signos:fire
===

title: Corrillo_Tarsa_Urko_2
---
Urko: Las piedras del hogar aguantaron doce inviernos sin una grieta.
Tarsa: Claro. Las tallé yo.
Urko: Y yo las cuidé.
Tarsa: Entonces el mérito es de las dos cosas. Como siempre contigo, viejo.
===

title: Corrillo_Ameka_Urko_1
---
Ameka: Urko, ¿te acuerdas de mi abuela?
Urko: Cómo olvidarla. Me tiró una trucha a la cabeza por pisarle las rejillas.
Ameka: ¡Eso hacía conmigo también!
Urko: Era su forma de querer. Puntería no le faltaba. #signos:rod
===

title: Corrillo_Ameka_Tarsa_1
---
Ameka: Tarsa, ¿me tallarías un anzuelo de piedra?
Tarsa: Un anzuelo de piedra pesaría como un puño. Los peces se reirían de ti.
Ameka: Los peces ya se ríen de mí.
Tarsa: Bueno, ven luego a la cantería y probamos con hueso.
===

title: Corrillo_Ameka_Bruk_1
---
Bruk: Ameka, ¿las tripas de pescado sirven para la tierra?
Ameka: Mi abuela las enterraba junto a las plantas. Decía que crecían más.
Bruk: Pues guárdamelas.
Ameka: Eres el primero que me pide tripas. Me caes bien, Bruk. #signos:plot
===

title: Corrillo_Bruk_Urko_1
---
Urko: Bruk, tu padre estaría orgulloso de esos campos.
Bruk: Mi padre habría sembrado hace años.
Urko: Tu padre también tardaba en decidirse. Lo heredaste de él.
Bruk: ... Eso no me lo había dicho nadie.
===

title: Corrillo_Ruma_Urko_1
---
Ruma: Urko. Tengo que decirte algo desde hace doce años.
Urko: Pues dilo, que a mi edad no puedo esperar otros doce.
Ruma: Gracias. Por el fuego. Por quedarte cuando yo me fui.
Urko: Ya era hora, muchacho. Me debes doce inviernos de leña.
Ruma: ¿Te estás riendo?
Urko: Hacía años que no lo hacía. No te acostumbres. #signos:fire
===

title: Corrillo_Ruma_Urko_2
---
Urko: Ruma, ¿qué es eso que llevas?
Ruma: Una piedra redonda. Rueda.
Urko: ¿Y para qué sirve?
Ruma: Aún no lo sé. Pero algún día servirá para algo grande.
Urko: Eso mismo decía yo de ti.
===

title: Corrillo_Bruk_Ruma_1
---
Ruma: Bruk, si hago un palo con muchos dientes, ¿podrías arar más deprisa?
Bruk: Podría arañar la tierra más deprisa. Arar es otra cosa.
Ruma: Entonces lo llamo arañador.
Bruk: Llámalo como quieras, pero no me lo dejes en el campo. #signos:hoe
===

title: Corrillo_Dako_Ruma_1
---
Dako: Ruma, aquella noche te vi correr.
Ruma: Lo sé. Todos me vieron.
Dako: No lo digo para reprochártelo. Yo también corrí. Con un zarpazo en el hombro, pero corrí.
Ruma: Entonces somos dos que corrieron.
Dako: Y dos que han vuelto. Eso es lo que cuenta.
===

title: Corrillo_Dako_Tarsa_1
---
Tarsa: Dako, ¿has visto huesos grandes en el bosque?
Dako: Algunos. ¿Buscas algo en concreto?
Tarsa: Un mamut. Por piezas.
Dako: Eso sí que es un rastro difícil. Si veo alguno, te aviso. #signos:stone
===

title: Corrillo_Dako_Urko_1
---
Urko: Dako, ¿duermes ya de un tirón?
Dako: Casi. Me despierto dos veces y miro el fuego.
Urko: Yo me despertaba cinco.
Dako: Entonces voy mejor que tú, viejo. #signos:sleep
===

title: Corrillo_Brak_Bruk_1
---
Brak: Bruk, ¿cuándo vienen las lentejas?
Bruk: Cuando la tierra quiera.
Brak: ¿Y no le puedes meter prisa a la tierra?
Bruk: Nadie le mete prisa a la tierra. Ni siquiera un cocinero con hambre. #signos:plot
===

title: Corrillo_Ameka_Brak_1
---
Brak: Ameka, esta trucha es la mejor que he cocinado nunca.
Ameka: La saqué de la poza de las piedras blancas.
Brak: Pues tráeme diez más de esa poza.
Ameka: Las truchas no salen por encargo, Brak. #signos:rod
===

title: Corrillo_Brak_Urko_1
---
Urko: Brak, en mi tiempo el clan no tenía cocinero. Cada uno se asaba lo suyo.
Brak: ¿Y qué tal salía?
Urko: Quemado por fuera y crudo por dentro.
Brak: Entonces menos mal que llegué. #signos:full
===

title: Corrillo_1
---
A: ¿Qué tal el día?
B: Largo, pero bueno. Hay más gente en el claro cada luna.
A: Da gusto ver humo en tantas casas. #signos:house
===

title: Corrillo_2
---
A: ¿Has visto al nuevo trabajar? No para.
B: Alguien tenía que despertar este sitio.
A: Pues que no se canse, que aún falta mucho. #signos:energy
===

title: Corrillo_3
---
A: Esta noche hay que ir al fuego.
B: Como todas las noches.
A: Por eso mismo. Es lo que hace un pueblo. #signos:fire
===

title: Corrillo_4
---
A: ¿Te acuerdas de lo callado que estaba esto antes?
B: Solo se oía el río.
A: Ahora no se oye ni el río. Prefiero el ruido.
===

title: Corrillo_5
---
A: Hoy he visto un conejo enorme junto al río.
B: ¿Cómo de enorme?
A: Así de enorme.
B: Eso no es un conejo. Eso es una cabra. #signos:spear
===

title: Corrillo_6
---
A: ¿Crees que vendrá más gente del clan?
B: Si ven humo, vendrán. El humo llama.
A: Entonces habrá que hacer más casas. #signos:house,plus
===

title: Fuego_1
---
Urko: ¿Sabéis por qué este fuego no se apaga? Os lo cuento.
Urko: El primer fuego del clan lo trajo un rayo, en un árbol de este mismo claro.
Tarsa: Y tu abuelo lo cogió con las manos, ¿no? Siempre lo cuentas así.
Urko: Con una rama, Tarsa. Con las manos no se coge un rayo.
Urko: Desde entonces, siempre ha habido alguien cuidándolo. Ahora somos todos. #signos:fire
===

title: Fuego_2
---
Tarsa: Os voy a contar lo del mamut que había en esta plaza.
Tarsa: Era tan alto que los niños se subían a su lomo para ver el río.
Urko: Y alguno se caía, que me acuerdo.
Tarsa: Ese eras tú, Urko. Y ya no eras un niño.
Urko: ... Era para comprobar que aguantaba. #signos:stone
===

title: Fuego_3
---
Ameka: Mi abuela decía que el río es una serpiente que baja a beber al mar.
Urko: Y que si la enfadas, se sale de la cama.
Ameka: Por eso se le dejaba siempre la primera trucha del año.
Urko: Este año habrá que dejársela. Que hemos tenido suerte. #signos:rod
===

title: Fuego_4
---
Bruk: En el clan había una fiesta cuando se recogía el primer grano.
Tarsa: Bailábamos alrededor de este mismo fuego hasta el amanecer.
Bruk: Tú no bailabas. Tú dabas pisotones.
Tarsa: Con ritmo, Bruk. Pisotones con ritmo.
Bruk: Este año habrá que volver a hacerla. #signos:plot,fire
===

title: Fuego_5
---
Ruma: Cuando era aprendiz, mi maestra me hizo dormir una luna entera junto al fuego.
Urko: Me acuerdo. Te dormías y se apagaba.
Ruma: Solo una vez.
Urko: Tres veces. Las conté.
Ruma: Por eso tú te quedaste a cuidarlo, y no yo. Ahora lo entiendo. #signos:fire
===

title: Fuego_6
---
Dako: Aquella noche el oso bajó por el camino del este. Grande como una casa.
Ruma: Más grande. Yo lo vi.
Dako: Tú lo viste de espaldas, Ruma, porque ibas corriendo.
Ruma: Visto de espaldas también era muy grande.
Dako: ... Eso es verdad. #signos:spear
===

title: Fuego_7
---
Brak: En mi valle se cuenta que la primera sopa la hizo un pez que se cayó a una olla.
Bruk: ¿Y quién puso la olla al fuego?
Brak: Eso no lo cuenta nadie. Es un detalle.
Bruk: Pues es el detalle importante.
Brak: Por eso tú siembras y yo cocino, Bruk. #signos:full
===
```
<!-- /código -->

El proyecto de Yarn ya recoge cada `.yarn` de la carpeta, así que no hay nada
más que añadir. Al importar (`godot --headless --import`), `ysc` lo compila.

## Quién dice cada línea

`Dialogue` tiraba el nombre de quien habla (`text_without_character_name`).
Ahora `turns` devuelve cada línea con su hablante, `[hablante, página]`, y
`lines` la usa quedándose solo con las páginas. `by_turns` agrupa lo que dice
cada uno antes de que conteste el otro.

Los saludos, las charlas y las historias del fuego los dice gente que va a lo
suyo y no puede esperar a que se lea un nodo, así que `_keep_all` los lee todos
una vez al empezar la partida. `kept` los devuelve ya leídos, y `pick` saca una
frase al azar de un montón. `series` encuentra los nodos numerados (`Fuego_1`,
`Fuego_2`...) hasta el primero que no exista: para añadir una historia basta con
escribirla.

<!-- código: scripts/dialogue.gd -->
**`scripts/dialogue.gd`**

```gdscript
class_name Dialogue
extends YarnDialoguePresenter

## What people say, read out of Yarn Spinner scripts (`data/dialogos/`).
##
## Words are the one kind of content that is better written as a script than
## as a column: a line wants to be read beside the line before it, by somebody
## who is not reading GDScript. So a villager's moments - meeting you, telling
## you about their trade, thanking you, showing you their bench and their heap -
## are Yarn nodes, `<Name>_<Moment>`, and this node is the presenter that hears
## them. It shows nothing itself: it gathers every line of a node into the
## pages `Speech` already knows how to show (`lines`), so the balloon, the font
## and the pictograms are the game's, and Yarn only decides the words.
##
## A line's pictograms are its `#signos:` tag, `Bubble.GLYPHS` names with
## commas; a key is `{tecla("gather")}`, Yarn's own interpolation calling
## `KeyPad.keyed`, because `{gather}` on its own would be read as a variable.
## Everybody's words are here; `has` is for a moment not everybody has, like
## a heap to show in a room that keeps nothing.
##
## Some nodes are a **pool** (`POOLS`): one of their lines is said, picked at
## random - a hello in passing, a word about the rain. Those, the pairs' chats
## (`Corrillo_<A>_<B>_<n>`, the two names in alphabetical order, or
## `Corrillo_<n>` for anybody, spoken by `A` and `B`) and the tales round the
## fire (`Fuego_<n>`) are read once when the game starts (`kept`), because they
## are said by people going about their day, who cannot wait for a reading. A
## line spoken by `Yo` is his own, said over his head (`turns`).

## The Yarn project: every `.yarn` beside it.
const PROJECT := "res://data/dialogos/aldea.yarnproject"

## A `Folk.KINDS` column, as the moment a node is named after.
const MOMENTS := {&"meets": "Conoce", &"tells": "Cuenta", &"thanks": "Gracias",
	&"bench": "Banco", &"heap": "Monton", &"hails": "Saludo", &"chats": "Charla",
	&"rain": "Lluvia", &"fireside": "Fuego", &"hungry": "Hambre"}
## The moments that are a pool of lines, one said at a time.
const POOLS := [&"hails", &"chats", &"rain", &"fireside", &"hungry"]
## Who says the lines that are his own, in a node with more than one speaker.
const ME := "Yo"
## The two speakers of a chat written for any pair: whoever starts it, and the
## other one.
const FIRST := "A"
const SECOND := "B"

## The tag a line's pictograms are written in.
const SIGNS := "signos:"

var _runner := YarnDialogueRunner.new()
## The lines of the node being read: `[speaker, page]`.
var _pages: Array = []
## Node -> its lines, for the nodes said by people going about their day.
var _kept := {}


func _ready() -> void:
	_runner.yarn_project = load(PROJECT)
	_runner.presenters = [self]
	add_child(_runner)
	_runner.add_function("tecla", _key)
	_keep_all.call_deferred()


## The node for what `who` says at `moment`.
static func node_of(who: int, moment: StringName) -> String:
	return "%s_%s" % [Folk.KINDS[who]["name"], MOMENTS[moment]]


## The `n`th chapter of somebody's story (`Recuerdo1`, from one), told you a
## day at a time.
static func chapter(who: int, n: int) -> String:
	return "%s_Recuerdo%d" % [Folk.KINDS[who]["name"], n]


## The `n`th chat written for these two.
static func pair_chat(a: int, b: int, n: int) -> String:
	var names := [Folk.KINDS[a]["name"], Folk.KINDS[b]["name"]]
	names.sort()
	return "Corrillo_%s_%s_%d" % [names[0], names[1], n]


## The `n`th chat written for any two.
static func any_chat(n: int) -> String:
	return "Corrillo_%d" % n


## The `n`th tale told round the fire at dusk.
static func tale(n: int) -> String:
	return "Fuego_%d" % n


## Every node of a numbered series that is written, from one until the first
## that is not: `series(tale)`.
func series(name: Callable) -> Array[String]:
	var found: Array[String] = []
	var n := 1
	while has(name.call(n)):
		found.append(name.call(n))
		n += 1
	return found


## Whether a node is written.
func has(node: String) -> bool:
	return _runner.has_yarn_node(node)


## Every line of a node, a page each: its words first, then its pictograms.
## One reading at a time: a second waits for the first to finish.
func lines(node: String) -> Array:
	return (await turns(node)).map(func(turn: Array) -> Array: return turn[1])


## Every line of a node with who says it, `[speaker, page]`.
func turns(node: String) -> Array:
	while _runner.is_running():
		await get_tree().process_frame
	_pages = []
	await _runner.run_dialogue(node)
	return _pages


## A node read when the game started, `[speaker, page]` a line; empty if it is
## not written, or not read yet.
func kept(node: String) -> Array:
	return _kept.get(node, [])


## One line of a pool, picked at random; empty if there is none.
func pick(node: String) -> Array:
	var pool := kept(node)
	return [] if pool.is_empty() else pool.pick_random()[1]


## The lines of a node grouped by turns, `[speaker, pages]`: what one says
## before the other answers.
static func by_turns(lines: Array) -> Array:
	var turns := []
	for line: Array in lines:
		if turns.is_empty() or turns[-1][0] != line[0]:
			turns.append([line[0], []])
		turns[-1][1].append(line[1])
	return turns


## Reads every pool, chat and tale once, so people can say them without
## waiting.
func _keep_all() -> void:
	var nodes: Array[String] = []
	for who: int in Folk.KINDS:
		for moment: StringName in POOLS:
			if has(node_of(who, moment)):
				nodes.append(node_of(who, moment))
		for other: int in Folk.KINDS:
			if other > who:
				nodes += series(func(n: int) -> String: return pair_chat(who, other, n))
	nodes += series(any_chat)
	nodes += series(tale)
	for node in nodes:
		_kept[node] = await turns(node)


func run_line(line: YarnLine, _token: YarnCancellationToken = null) -> void:
	var page: Array = [line.text_without_character_name]
	for tag in line.metadata:
		if tag.begins_with(SIGNS):
			page += Array(tag.trim_prefix(SIGNS).split(",")).map(
				func(sign: String) -> StringName: return StringName(sign))
	_pages.append([line.character_name, page])


## `{tecla("gather")}`: the key the action is on, as `KeyPad` writes it.
static func _key(action: String) -> String:
	return KeyPad.keyed("{%s}" % action)
```
<!-- /código -->

## Tu personaje contesta

En `main.gd`, `_talk` ya no acaba en el consejo del oficio: llama a
`_chat_with`. Si hoy esa persona aún no te ha contado nada (`_told_on`) y le
queda un capítulo, te lo cuenta; si no, dice una frase del montón que toque.
Qué capítulos has oído se guarda en `Village.heard`, junto con las charlas y
las historias.

`_converse` reparte los turnos: las páginas de la persona en su globo y las de
`Yo` en `_says`, el globo de tu personaje, un turno tras otro. Se corta si te
alejas o si pulsas Esc. Para enterarse del Esc, `Speech` gana una señal,
`hushed`. Y mientras dura la conversación, la tecla de acción solo sirve para
leer: `_talk` no empieza otra.

<!-- código: scripts/speech.gd -->
**`scripts/speech.gd`** (cambios)

```gdscript
signal finished
## Put away with Esc (`hush`), before its time: a conversation ends there.
signal hushed


## Stops what is being said and fades it out now, as if it had run its
## course: Esc on a line already read.
func hush() -> void:
	if _signs.is_empty():
		return
	_run += 1
	_stop_typing()
	var run := _run
	await _fade_to(0.0).finished
	if run == _run:
		_signs = []
		queue_redraw()
		hushed.emit()
		finished.emit()
```
<!-- /código -->

<!-- código: scripts/main.gd _told_on _conversing _talk _chat_with _converse -->
**`scripts/main.gd`** (cambios)

```gdscript
@onready var _dialogue: Dialogue = $Dialogue
## Folk number -> the day they last told you a chapter of their story
## (`_chat_with`): one a day. Saved; which chapters is `Village.heard`.
var _told_on := {}
## Whoever he is in a conversation with (`_converse`), for as long as it lasts.
var _conversing: Villager = null


## The action key on a person: they turn to you, wave, and say their piece, in
## pictures. A teacher says theirs: what they want, the first time; after that,
## either what you are still short of or - with it in your bag - nothing, because
## you hand it over and they get on with it. At home, at their bench, they make
## what they teach.
func _talk(person: Villager) -> void:
	# Mid-conversation, the key is for reading on, not for starting another.
	if is_instance_valid(_conversing):
		return
	_player.face(person.position - _player.position)
	person.look_at_cell(_player_cell())
	# Hello first: nobody has words, so a conversation begins with a raised
	# hand, and what they have to say comes after it.
	if person.greet():
		_handing = true
		await get_tree().create_timer(Villager.GREETING).timeout
		_handing = false
		if not is_instance_valid(person):
			return
	var who := person.who
	var row: Dictionary = Folk.KINDS[who]
	var state := _village.state(who)
	var site: House = _sites.get(who)
	# Back from an errand with what they wanted: that first. Then, out of doors,
	# a settled villager with nothing asked of you lately sends you on one.
	if _errands.has(who) and _errand_ready(who):
		_deliver(who, person)
		return
	# Angry, out of doors, nobody has anything for you but the complaint: no
	# errand, no bear, no mammoth, until the village has eaten. Only unhappy,
	# they still ask.
	if _upset == Village.ANGRY and person != _village.host and _village.works(who):
		person.say([["Con hambre no se trabaja. Falta %s en los almacenes." % _lacking_words(),
			&"store", &"tired"]])
		return
	# Dako and his bear: the one in the trap first, then the hunt itself.
	if who == Folk.HUNTER and person != _village.host:
		if _bear.get("stage", -1) == Bear.CAUGHT:
			_bear_home(person)
			return
		if _bear_due() and _ask_bear(person):
			return
	# Tarsa and her mammoth, once she has her stoneyard.
	if who == Folk.MASON and person != _village.host and _statue_due() \
			and _propose_statue(person):
		return
	if _errand_due(who, person):
		_send_on_errand(who, person)
		return
	# Taught you before he had a building to ask for - a game from before Ruma
	# had his workshop: the building now.
	if row.has("teaches") and row.has("builds") and state == Folk.TAUGHT and not site:
		_found_site(who)
		_refresh_craft()
		await _show_site(_sites[who])
		if is_instance_valid(person):
			_ask_for_a_house(who, person)
		return
	if state == Folk.BUILDING and site and not site.finished():
		# Their house, over there: what it wants, it asks for itself.
		person.say([["Mi %s aún está a medias. Acércate al sitio: el cartel de la obra te dice lo que le falta." % site.row()["name"],
			&"house", &"arrow", &"plot"]])
		return
	# Taught you already: they make it for you - at their bench, if they have a
	# workshop, or wherever you find them if they do not.
	if (row.has("teaches") or row.has("cooks")) and state >= Folk.TAUGHT \
			and (person == _village.host or not row.has("builds")):
		_open_bench(who)
		return
	# Somebody who comes to you for a building and has nothing to teach first:
	# who they are, and straight on to the building.
	if not row.has("teaches") and row.has("builds") and state < Folk.BUILDING:
		_commission(who, person)
		return
	if not row.has("teaches") or state >= Folk.TAUGHT:
		_chat_with(person)
		return
	var kind: int = row["teaches"]
	var costs: Dictionary = Toolkit.KINDS[kind]["costs"]
	if state == Folk.COMING:
		_village.lessons[who] = Folk.ASKING
		person.go(Grid.world_to_cell(person.position), 1)
		var meets := await _words(who, &"meets")
		if is_instance_valid(person):
			person.say(Folk.asking(who, meets))
		return
	if not _bag.can_pay(costs):
		var missing := _bag.shortfall(costs)
		_hud.deny_materials(missing)
		person.say([[Bag.lacking(missing) + "."] + Speech.signs(missing)])
		return
	_learn(who, person, kind, costs)


func _words(who: int, moment: StringName, signs: Array = []) -> Array:
	...


## Talking for the sake of it, to somebody settled with nothing to ask of you:
## the next chapter of their story, if you have not had one from them today -
## so a friendship grows a day at a time - else a line for the moment: hunger,
## rain, the fire at dusk, their trade's advice now and then, or just a word.
func _chat_with(person: Villager) -> void:
	var who := person.who
	person.met = true
	var today: int = _clock.moment()[0]
	var told := 1
	while _village.heard.has(Dialogue.chapter(who, told)):
		told += 1
	var next := Dialogue.chapter(who, told)
	if _told_on.get(who, 0) != today and _dialogue.has(next):
		_told_on[who] = today
		_village.heard[next] = true
		_converse(person, await _dialogue.turns(next))
		return
	var moment := &"chats"
	if _upset == Village.UNHAPPY:
		moment = &"hungry"
	elif _weather.kind == Weather.RAIN and randi() % 2 == 0:
		moment = &"rain"
	elif person.round_the_fire():
		moment = &"fireside"
	elif randi() % 4 == 0:
		moment = &"tells"
	var line := _dialogue.pick(Dialogue.node_of(who, moment))
	if line.is_empty():
		_speak(person, &"tells")
		return
	person.say([line])


## A conversation: their lines over their head and his own (`Dialogue.ME`)
## over his, a turn at a time, for as long as he stays to hear it. Esc on
## either balloon ends it.
func _converse(person: Villager, lines: Array) -> void:
	_conversing = person
	var over := [false]
	var stop := func() -> void: over[0] = true
	for turn: Array in Dialogue.by_turns(lines):
		if not is_instance_valid(person) \
				or person.position.distance_to(_player.position) > Village.FORGET:
			break
		var voice: Speech = _says if turn[0] == Dialogue.ME else person.voice()
		if voice == _says:
			_says.say(turn[1])
		else:
			person.say(turn[1])
		voice.hushed.connect(stop)
		while not over[0] and is_instance_valid(voice) and voice.busy():
			await get_tree().process_frame
		if is_instance_valid(voice):
			voice.hushed.disconnect(stop)
		if over[0]:
			break
	_conversing = null
```
<!-- /código -->

Se guardan los capítulos oídos y el día del último, y el `Village` recibe el
`Dialogue` y una forma de saber si llueve:

<!-- código: scripts/main.gd -->
**`scripts/main.gd`** (cambios)

```gdscript
func _ready() -> void:
	# A faint light of his own, for the night: see `NightLight`.
	_player.add_child(NightLight.aura())
	# The corner map asks for what it shows as it draws, like the villagers'
	# `can_stand`: where he is, the buildings, and the mission being followed.
	_hud.watch_map(func() -> Vector2: return _player.position, _snapshots,
		func() -> Array: return _fires.keys(),
		func() -> Dictionary: return _tracked_mission(_missions()))
	_hud.watch_people(_village.about_now, _beckoning)
	_player.position = Grid.cell_to_world(World.START)
	_player.gather_requested.connect(_on_gather_requested)
	# He knows when a foot lands; this knows what it lands on.
	_player.stepped.connect(_on_stepped)
	_hud.use_sound(_sound)
	_thought.use_sound(_sound)
	_limit_camera()
	# Footprints go on the ground, over the grass and under whatever stands on it.
	_tracks = Tracks.new()
	_ground.add_child(_tracks)
	_says = Speech.new()
	_says.hushed_by_escape = false
	_player.add_child(_says)
	# What he says out loud the first time, and the key it is about lit up.
	_thought.use_voice(_says, func(key: StringName, word: String) -> void:
		_hud.spotlight(key, word, _says), _hud.unspot)
	# The flowers stand among everything else, sorted by their base; the ground
	# decides which there are, and puts them here.
	var flowers := Node2D.new()
	flowers.name = "Flowers"
	flowers.y_sort_enabled = true
	_entities.add_child(flowers)
	_ground.flowers = flowers
	_stand_in_front()
	# The hearth is there before anything else, saved game or not: it is part of
	# the place, not something you made. So is the plot the house goes on, staked
	# out and waiting: a house with nothing built is that.
	_place_fire(World.HEARTH)
	_found_house(World.PLOT)
	# Told what it may not work out for itself, and kept as a child so it goes
	# with the scene.
	_village.entities = _entities
	_village.player = _player
	_village.clock = _clock
	_village.tracks = _tracks
	_village.room_for = _room_for_folk
	_village.open = func(cell: Vector2i) -> bool: return _walkable(cell) and not _blocked(cell)
	_village.footprint = _footprint
	_village.kind_at = _prop_kind
	_village.door = Grid.world_to_cell(_house.position + House.OUTSIDE)
	_village.dialogue = _dialogue
	_village.raining = func() -> bool: return _weather.kind == Weather.RAIN
	add_child(_village)
	_player.get_node("Camera2D").add_child(_weather)
	_streamer.entities = _entities
	_streamer.player = _player
	_streamer.clock = _clock
	_streamer.walls = _walls
	_streamer.shoals = _shoals
	_streamer.kind_at = _prop_kind
	_streamer.taken = func(cell: Vector2i) -> bool:
		return _crops.has(cell) or _fires.has(cell) or _placed.has(cell) or _covered(cell)
	_streamer.untouched = func(cell: Vector2i) -> bool:
		return not (_worked.has(cell) or _tilled.has(cell) or _crops.has(cell)
			or _fires.has(cell) or _placed.has(cell) or _covered(cell))
	_streamer.decked = func(cell: Vector2i) -> bool: return _decks.has(cell)
	_streamer.fires = func() -> Array: return _fires.values()
	_streamer.moved = func() -> Dictionary: return _fished
	_streamer.wire = _wire_prop
	_streamer.oaks = func() -> bool:
		return _village.state(Folk.ELDER) >= Folk.HOUSED
	add_child(_streamer)
	# Under the entities, so he is drawn over the floor.
	_rooms = Interior.build_all()
	for kind: int in _rooms:
		add_child(_rooms[kind])
		move_child(_rooms[kind], _entities.get_index())
	# The cook keeps his fire in: it is what he cooks on.
	_rooms[House.CANTINA].lit = true
	_clock.phase_changed.connect(_hud.show_phase)
	# Every two minutes, and at dawn after a night slept through, which is often
	# enough for something that takes a day.
	_clock.phase_changed.connect(func(_phase: int) -> void: _regrow())
	_clock.phase_changed.connect(func(_phase: int) -> void: _spring_trap())
	# Deferred, so that at dawn the day turns over first (`_on_day_changed`:
	# the village eaten, nothing brought home yet) and they set off knowing it.
	_clock.phase_changed.connect(_village.send, CONNECT_DEFERRED)
	_village.brought.connect(_on_brought)
	_clock.phase_changed.connect(_warn_short)
	# Bees are out in the day only. Theirs is a flag rather than a question,
	# because there are as many of them as there are flowers with bees in view.
	_clock.phase_changed.connect(func(phase: int) -> void:
		Bees.out = not Clock.PHASES[phase]["night"])
	# The fire in a villager's room burns while they are in for the night.
	_clock.phase_changed.connect(func(phase: int) -> void:
		for room: Interior in _rooms.values():
			if room.burns_at_night():
				room.lit = Clock.PHASES[phase]["night"])
	_clock.day_changed.connect(_on_day_changed)
	_clock.announce()
	_hud.tool_picked.connect(_hold)
	_hud.item_picked.connect(func() -> void: _hold(_bag.item))
	_craft.tool_picked.connect(_hold)
	_bench.craft_requested.connect(_on_craft_requested)
	_craft.seed_picked.connect(_sow_with)
	_craft.dish_picked.connect(_take_dish)
	_craft.work_picked.connect(_take_up)
	_craft.store_all.connect(_store_all)
	_craft.mission_tracked.connect(func(id: int) -> void:
		_tracking = id
		_refresh_craft())
	_show_tools()
	_show_seeds()
	_refresh_craft()
	_quit.save_requested.connect(func() -> void: _slots.open_to_save(_title, _slot))
	_quit.help_requested.connect(_help.open)
	_slots.chosen.connect(_save)
	_slots.retitled.connect(func(slot: int, title: String) -> void:
		if slot == _slot:
			_title = title)
	for resource in _bag.carried:
		_show_stock(resource)
	if SaveGame.resume != SaveGame.NEW:
		_slot = SaveGame.resume
		SaveGame.resume = SaveGame.NEW
		_load(SaveGame.read(_slot))
	else:
		_wake()


## Writes the game into the slot picked, under the name given, and says
## whether it took.
##
## Everything here is something this script already owns, which is the whole
## reason saving is short: what you carry and have made, what you did to the map
## (`_worked`, the furrows, what is growing back), what you built, where you are,
## and what time it is. What is *not* here is everything the world can answer
## again - the trees nobody felled, the river, the villagers at home - because
## asking again gives the same answer.
func _save(slot: int, title: String) -> void:
	var crops := {}
	for cell: Vector2i in _crops:
		var crop: Crop = _crops[cell]
		crops[cell] = [crop.kind] + crop.growth()
	var fires := {}
	for cell: Vector2i in _fires:
		fires[cell] = _fires[cell].nights()
	var bridges := []
	for bridge in _bridges:
		bridges.append([bridge.cells, bridge.step])
	var data := _bag.save()
	data.merge({
		# Indoors is not a place in the world, so a game saved there is saved at
		# the door.
		"at": _inside_of.position + House.OUTSIDE if _indoors else _player.position,
		"heading": _player.heading(),
		"energy": _energy,
		"worked": _worked, "regrows": _regrows, "tilled": _tilled.keys(),
		"crops": crops, "fires": fires, "bridges": bridges,
		"house": _saved_building(_house),
		"sites": _saved_sites(),
		"clock": _clock.moment(), "said": _thought.said(),
		"lessons": _village.lessons, "seen_map": _seen_map,
		"hearth": _rooms[House.HOME].lit,
		"errands": _errands, "errand_done": _errand_done,
		"bear": _bear,
		"statue": _statue,
		"fed_day": _fed_day, "upset": _upset, "short_of": _short_of,
		"gathered": _village.gathered,
		"heard": _village.heard, "told_on": _told_on,
		"weather": _weather.kind,
		"placed": _placed.keys().reduce(func(out: Dictionary, cell: Vector2i) -> Dictionary:
			out[cell] = [_placed[cell].kind, _placed[cell].across, _placed[cell].flip]
			return out, {}),
	})
	if not SaveGame.write(slot, data, title):
		_quit.say("No se ha podido guardar.")
		return
	_slot = slot
	_title = title
	_quit.say("Guardada en el hueco %d." % (slot + 1))


## Puts a saved game back. Called from `_ready`, before the first frame, so the
## first stream already builds the world you left rather than a fresh one that
## then has to be corrected.
func _load(data: Dictionary) -> void:
	if data.is_empty():
		return
	_title = data["title"]
	_player.position = data["at"]
	_player.face(Vector2.from_angle(data["heading"] * TAU / Player.HEADINGS))
	_energy = data["energy"]
	# Before the clock, which announces the day: a game saved before the
	# upkeep has paid every dawn so far.
	_fed_day = data.get("fed_day", data["clock"][0])
	_upset = int(data.get("upset", Village.CONTENT))
	_short_of = data.get("short_of", {})
	_village.upset = _upset
	_village.gathered = data.get("gathered", {})
	_village.heard = data.get("heard", {})
	_told_on = data.get("told_on", {})
	_weather.restore(data.get("weather", Weather.CLEAR))
	_worked = data["worked"]
	_regrows = data["regrows"]
	# The clock before the crops, because a crop's age is the clock's time since
	# it was sown.
	var moment: Array = data["clock"]
	_clock.resume(moment[0], moment[1], moment[2])
	for cell: Vector2i in data["tilled"]:
		_tilled[cell] = true
		_ground.till(cell)
	for cell: Vector2i in data["crops"]:
		var saved: Array = data["crops"][cell]
		_place_crop(cell, saved[0], saved[1])
	for cell: Vector2i in data["fires"]:
		var fire: Campfire = _fires[cell] if _fires.has(cell) else _place_fire(cell)
		fire.resume(data["fires"][cell])
	for laid: Array in data["bridges"]:
		_place_bridge(laid[0], laid[1])
	# Games saved before Ruma's workshop have nothing of his set down.
	var placed: Dictionary = data.get("placed", {})
	# A work is `[kind, across, flip]`; games saved before fences were turned by
	# hand kept only the kind, and before they had four sides, not the flip.
	for cell: Vector2i in placed:
		var work: Variant = placed[cell]
		if work is Array:
			_place_work(work[0], cell, work[1], work.size() > 2 and work[2])
		else:
			_place_work(work, cell)
	# Games saved before Dako's bear have never heard of it.
	_bear = data.get("bear", {})
	_show_bear()
	_statue = data.get("statue", {})
	_show_statue()
	_restore_building(_house, data["house"])
	_thought.remember(data["said"])
	_village.lessons = data["lessons"]
	# A game saved with the house up from before the old man came for the house
	# rather than the first night in it.
	if _house.finished():
		_send_for_neighbours()
	var sites: Dictionary = data["sites"]
	for who: int in sites:
		_sites[who] = _found(Folk.KINDS[who]["builds"], sites[who][0])
		_restore_building(_sites[who], sites[who].slice(1))
	_seen_map = data["seen_map"]
	_hud.map_seen(_seen_map)
	_rooms[House.HOME].lit = data["hearth"]
	_bag.restore(data)
	# Games saved before the errands have none.
	_errands = data.get("errands", {})
	_errand_done = data.get("errand_done", {})
	for who: int in _errands:
		if not _errands[who]["found"] and not _errands[who].has("wants"):
			_place_find(who)

	for resource in _bag.carried:
		_show_stock(resource)
	_hud.show_energy(_energy, MAX_ENERGY)
	_player.tired = _tired()
	_stand_in_front()
	_show_tools()
	_show_seeds()
	_refresh_craft()
```
<!-- /código -->

## Los vecinos entre ellos

En `Village`, `_pastime` ya juntaba a dos para charlar. Ahora `_exchange` les da
un guion: la primera charla de esa pareja que no hayas oído, o si no, una
cualquiera de las suyas o de las que valen para todos. Con hambre no hay guion,
solo las quejas de siempre. Una charla solo cuenta como oída si estabas cerca
(`OVERHEARS`), y así la siguiente vez que pases a su lado sigue siendo nueva.

`tend` se llama en cada fotograma mientras estás fuera, y ahora hace dos cosas
más:

- `_hail`: si pasas cerca de alguien (`HAIL`), te dice una frase de su `Saludo`
  (o de su `Lluvia`, si llueve), una vez por momento del día (`_hailed`). Cuenta
  como saludo, así que si luego le hablas no vuelve a levantar la mano.
- `_tell_tale`: al atardecer, si estás a menos de `TALE_NEAR` casillas de la
  hoguera y hay al menos dos sentados en el corro, elige una historia cuyos
  narradores estén todos allí, la primera que no hayas oído, y la cuenta línea a
  línea, cada una en boca de quien la dice. Si alguno se levanta, la historia
  se acaba.

<!-- código: scripts/village.gd -->
**`scripts/village.gd`** (cambios)

```gdscript
const GRUMBLES := [
	...

## How near him somebody about says hello of their own accord, in pixels, and
## how near two chatting have to be for him to count as having heard them.
const HAIL := 80.0
const OVERHEARS := 480.0
## How near the hearth he has to be at dusk for whoever sits round it to tell a
## tale, in cells.
const TALE_NEAR := 9.0
## How long between one line of a tale and the next, in seconds.
const TALE_PAUSE := 1.2


var _away := {}
## The written chats and tales he has heard (node -> true), so the next one is
## new; saved. `main.gd` keeps the chapters of people's stories here too.
var heard := {}
## Folk number -> the day and phase they last said hello in passing, so it is
## once a phase however often he walks by.
var _hailed := {}
## The tale being told round the fire, `[who, page]` a line still to say, the
## day it was told on, and how long until the next line.
var _tale: Array = []
var _tale_day := 0
var _tale_wait := 0.0


var door := Vector2i.ZERO
## The words: the pools of lines said in passing and the written chats and
## tales (`Dialogue.kept`).
var dialogue: Dialogue
## Whether it is raining, for what people say in passing.
var raining: Callable


## What somebody does with the rest of their working day: a chat with someone
## else who is free, a while by the pond, or a round of the village - its fire
## and a couple of doorsteps.
func _pastime(who: int) -> Dictionary:
	var person: Villager = folk.get(who)
	if person and randi() % 2 == 0:
		var other := _company(who)
		if other:
			var here := Grid.world_to_cell(person.position)
			var there := Grid.world_to_cell(other.position)
			var mid := _free_near((here + there) / 2)
			var beside := _free_near(mid + Vector2i(CHAT_APART, 0))
			if beside == mid:
				beside = _free_near(mid - Vector2i(CHAT_APART, 0))
			var says := _exchange(who, other.who)
			other.follow({"at": beside, "reach": 0, "does": "charla", "stops": [beside],
				"with": person, "says": says}, true)
			return {"at": mid, "reach": 0, "does": "charla", "stops": [mid], "with": other,
				"says": says}
	if randi() % 2 == 0:
		var shore: Vector2i = Routine.named(POND)
		return Routine.plan(_free_near(shore + Vector2i(randi_range(-2, 2), randi_range(0, 2))), 2)
	var doors: Array = World.VILLAGE.values()
	doors.shuffle()
	var stops: Array[Vector2i] = [_free_near(Routine.named(&"hoguera"))]
	for plot: Vector2i in doors.slice(0, 2):
		stops.append(_free_near(plot + Folk.DOORSTEP))
	return {"at": stops[0], "reach": 0, "does": "ronda", "stops": stops}


func _company(who: int) -> Villager:
	...


## What two say to each other, `[who, page]` a line: a chat written for the
## two of them that he has not heard yet, in order, else any of theirs or of the
## ones written for anybody. Empty - odd things said, `chatter` - when hungry,
## or when there is nothing written.
func _exchange(who: int, other: int) -> Array:
	if upset != CONTENT or not dialogue:
		return []
	var theirs := dialogue.series(func(n: int) -> String: return Dialogue.pair_chat(who, other, n))
	var node := ""
	for written in theirs:
		if not heard.has(written):
			node = written
			break
	if node == "":
		var any := theirs + dialogue.series(Dialogue.any_chat)
		if any.is_empty():
			return []
		node = any.pick_random()
	var speakers := {Folk.KINDS[who]["name"]: who, Folk.KINDS[other]["name"]: other,
		Dialogue.FIRST: who, Dialogue.SECOND: other}
	var says := []
	for line: Array in dialogue.kept(node):
		if speakers.has(line[0]):
			says.append([speakers[line[0]], line[1]])
	# Heard if he is about to hear it: one chatted out of his earshot is still new.
	if not says.is_empty() and folk[who].position.distance_to(player.position) <= OVERHEARS:
		heard[node] = true
	return says


## Every frame you are outdoors. Somebody you said hello to forgets it once you
## have walked off. A teacher sent for turns up once their time is due - never
## while you are busy building, and only near your door, because that is where
## they come to: they walk in and wait beside it for you to speak to them. They
## used to follow you about until you did, which was a person with nothing
## better to do than tread on your heels.
func tend(busy: bool) -> void:
	for person: Villager in folk.values():
		if person.met and person.position.distance_to(player.position) > FORGET:
			person.met = false
	_hail()
	_tell_tale(get_process_delta_time())
	var here := Grid.world_to_cell(player.position)
	if busy or Vector2(here - door).length() > FETCH_NEAR:
		return
	for who: int in lessons:
		if lessons[who] == Folk.COMING and not folk.has(who) \
				and Time.get_ticks_msec() >= due.get(who, 0):
			_fetch(who)


func send_for(who: int, after := 0) -> void:
	...


## Somebody settled he walks past says hello of their own accord, once a phase:
## a line of their `Saludo` - or of their `Lluvia`, in the rain - said in
## passing, which he need not stop for. After it they have met, so talking to
## them does not wave again.
func _hail() -> void:
	if upset == ANGRY or not dialogue:
		return
	var now: Array = clock.moment().slice(0, 2)
	for who: int in folk:
		var person: Villager = folk[who]
		if person.met or not works(who) or person.asleep() or person.chatting() \
				or person.voice().busy() or _hailed.get(who) == now \
				or person.position.distance_to(player.position) > HAIL:
			continue
		var line := dialogue.pick(Dialogue.node_of(who, &"hails"))
		if raining.is_valid() and raining.call() and randi() % 2 == 0:
			var wet := dialogue.pick(Dialogue.node_of(who, &"rain"))
			line = wet if not wet.is_empty() else line
		if line.is_empty():
			continue
		_hailed[who] = now
		person.met = true
		person.remark(line)
		return


## Round the fire at dusk, with him near enough to listen, those sitting there
## tell a tale, once a day: the first he has not heard whose tellers are all
## there, else any of those. A line at a time, each by its teller, and over if
## one of them gets up.
func _tell_tale(delta: float) -> void:
	var day: int = clock.moment()[0]
	if _tale.is_empty():
		if _tale_day == day or not dialogue or upset == ANGRY \
				or Vector2(Grid.world_to_cell(player.position) - World.HEARTH).length() > TALE_NEAR:
			return
		var sitting := {}
		for who: int in folk:
			if folk[who].round_the_fire():
				sitting[Folk.KINDS[who]["name"]] = who
		if sitting.size() < 2:
			return
		var can := dialogue.series(Dialogue.tale).filter(func(node: String) -> bool:
			return not dialogue.kept(node).is_empty() and dialogue.kept(node).all(
				func(line: Array) -> bool: return sitting.has(line[0])))
		if can.is_empty():
			return
		var fresh := can.filter(func(node: String) -> bool: return not heard.has(node))
		var node: String = fresh[0] if not fresh.is_empty() else can.pick_random()
		heard[node] = true
		_tale_day = day
		_tale = dialogue.kept(node).map(func(line: Array) -> Array:
			return [sitting[line[0]], line[1]])
		_tale_wait = 0.0
		return
	_tale_wait -= delta
	var teller: Villager = folk.get(_tale[0][0])
	if not teller or not teller.round_the_fire():
		_tale = []
		return
	for person: Villager in folk.values():
		if person.voice().busy() and person.voice().aside:
			_tale_wait = TALE_PAUSE
	if _tale_wait > 0.0:
		return
	teller.remark(_tale.pop_front()[1])
	_tale_wait = TALE_PAUSE
```
<!-- /código -->

En `Villager`, el guion de una charla (`_script`) es un solo `Array` que
comparten los dos, así que cada uno dice su línea cuando le toca y los dos ven
cuándo se acaba. `remark` dice una línea de lado (`Speech.aside`), sin pararte,
y `round_the_fire` dice si alguien está sentado en el corro:

<!-- código: scripts/villager.gd -->
**`scripts/villager.gd`** (cambios)

```gdscript
const CHAT_LINES := 3
## A chat written for the two of them (`Village._exchange`), `[who, page]` a
## line still to say: one Array the two share, so each says their own lines in
## turn and either can see it run out. Empty for a chat of odd things said.
var _script: Array = []
var _scripted := false
## How much longer a written chat may take, a line.
const CHAT_LINE_FOR := 8.0


## Takes up a part of the day's plan (`Routine.at`): where to be and what to do
## there. `working` is whether they have a trade to ply yet - until then a trip
## to work is a walk there and back, a round of two.
func follow(plan: Dictionary, working: bool) -> void:
	_spare = INF
	# The day's work done - less of it while the village is hungry: the working
	# part of the day is their own.
	if plan["does"] == "trabajar" and working and not trade.is_empty() and _done():
		plan = pastime.call()
		_spare = randf_range(SPARE.x, SPARE.y)
	_partner = plan.get("with")
	_chat_left = CHAT_LINES
	_script = plan.get("says", [])
	_scripted = not _script.is_empty()
	if _partner:
		chatted = _partner
		_spare = CHAT_FOR + _script.size() * CHAT_LINE_FOR
	_carry(false)
	_show_tool(false)
	_job = IDLE
	_paused = false
	_indoors(false)
	_does = plan["does"]
	_tries = 0
	_looks_at = plan.get("face", _cell)
	_stops.assign(plan["stops"])
	_stop = 0
	if _does == "trabajar" and not (working and not trade.is_empty()):
		_does = "ronda"
		_stops.assign([home, plan["at"]])
	match _does:
		"ronda":
			_head_to(_stops[0])
		"trabajar":
			_to_work()
		_:
			go(plan["at"], plan["reach"])
			_does = plan["does"]


## A chat: once the two of them are both standing where they meant to meet,
## turns at saying something, never both at once, and then each their own way.
func _chat() -> void:
	_rest = 0.5
	if not is_instance_valid(_partner) or _partner._partner != self or _spare <= 0.0:
		_partner = null
		_take_pastime()
		return
	if not (settled() and _partner.settled()):
		return
	_face(Player.heading_of(_partner.position - position))
	if _speech.busy() or _partner.voice().busy():
		return
	if _chat_left <= 0 or _scripted and _script.is_empty():
		# Said their piece: off, and the other one finds the chat over.
		_partner = null
		_take_pastime()
		return
	if _scripted:
		# A written chat: their own line when it is their turn, over when the
		# lines are.
		if _script[0][0] == who:
			remark(_script.pop_front()[1])
			_rest = randf_range(CHAT_PAUSE.x, CHAT_PAUSE.y)
		return
	_chat_left -= 1
	remark(Village.chatter(who, slow > 1.0))
	_rest = randf_range(CHAT_PAUSE.x, CHAT_PAUSE.y)


func say(lines: Array) -> void:
	...


## Says one line to whoever is beside them, not to him: no key is its, and he
## does not stop to hear it (`Speech.aside`).
func remark(line: Array) -> void:
	_speech.aside = true
	_speech.say([line])


func working() -> bool:
	...


## Whether they are sitting in the ring round the fire at dusk (`corro`).
func round_the_fire() -> bool:
	return _does == "corro" and settled()
```
<!-- /código -->

## Las preguntas

Una pregunta nueva explica todo esto:

<!-- código: scripts/instructions.gd -->
**`scripts/instructions.gd`** (cambios)

```gdscript
## What the game does not say on its own, or says once and you missed: a
## question and its answer, a row each, under the second tab. It is the one
## place that explains how a thing works rather than which key does it, so it
## is written for somebody stuck, in the order they are likely to get stuck.
const FAQ := [
	["¿Cómo giro una valla?",
		"Coge la valla del inventario (I) para llevarla en las manos. Con la R o la rueda del ratón da la vuelta a los cuatro lados de la casilla; la sombra verde dice dónde irá, y la pones con la E o con el clic derecho. Con el hacha la vuelves a recoger."],
	["¿Cómo llegan los demás personajes?",
		"Urko llega cuando terminas tu casa. Cada vez que alguien te enseña su herramienta, al rato viene el siguiente: Tarsa, Ameka, Bruk, Ruma y Dako. Brak, el cocinero, llega después de tu primera cosecha. Siempre vienen a tu puerta: si no aparecen, vuelve a casa."],
	["¿Qué quiere decir la admiración sobre alguien?",
		"Que tiene algo para ti: un oficio que enseñarte, un encargo o una tarea. La admiración también sale en el mapa y en el minimapa."],
	["¿Para qué hablo con los vecinos?",
		"Para conocerlos. Cada día que hablas con alguien que ya vive en el pueblo te cuenta un poco más de su historia, y tú le contestas; cuando no le queda nada que contar, te dice lo que le pasa por la cabeza, según el tiempo o la hora. Al pasar a su lado te saludan, cuando acaban su trabajo charlan entre ellos, y al atardecer, junto a la hoguera, cuentan historias si te sientas cerca."],
	["¿Cómo aprendo a hacer herramientas?",
		"Habla con quien la enseña: te dice qué materiales necesita. Vuelve con ellos y dáselos con la E. Después te pedirá ayuda con su casa, y en su banco te hará las herramientas que sabe."],
	["¿Cómo levanto un edificio?",
		"Acércate a su solar: el tablón dice lo que falta. Con la E le das lo que lleves (también lo que tengas en los almacenes) y, cuando no falte nada, otra E lo levanta."],
	["¿Cómo come el pueblo?",
		"Cada vecino con casa gasta algo de los almacenes, nunca de tu mochila: madera y piedra por cada casa en pie; pescado, carne y algo del campo por cada vecino. Se cobra al amanecer. El marcador junto al reloj dice lo que se come al día y, entre paréntesis, lo que hay guardado; haz clic en él para ver todos los almacenes. Si mañana va a faltar algo, el marcador lo pone en rojo con un aviso, y al atardecer te lo digo."],
	["¿Qué traen los vecinos al pueblo?",
		"Cada uno trae cinco cargas al día de lo suyo (menos, y más despacio, si el pueblo pasa hambre): Urko y Ruma madera, Tarsa piedra, Ameka pescado, Bruk hierba y Dako carne. Cada carga sale en el marcador del pueblo con un +1. Después pasean, van al estanque o charlan."],
	["¿Por qué hay una nube sobre los vecinos?",
		"El pueblo está enfadado: dos amaneceres seguidos faltó algo en los almacenes. El primero sólo se queda descontento y trabaja más despacio; enfadado trabaja aún menos, no da encargos ni te ayuda a construir. Llena lo que falta: el primer amanecer en que coman todo, se les pasa."],
	["¿Cómo guardo cosas en un almacén?",
		"Entra en el edificio terminado y pulsa la E junto al montón cuando se ilumine. Lo guardado se gasta igual que lo de la mochila, en cualquier sitio."],
	["¿Por qué no me cabe más en la mochila?",
		"La mochila tiene 8 huecos, y en cada uno cabe una pila de hasta 20 de una sola cosa: material, semilla, cosecha, plato, obra o hallazgo. En el pueblo, el botón Guardar todo del inventario lleva cada cosa a su almacén; lo guardado se gasta igual que lo de la mochila. Bruk te cose sacos con más: 16 y luego 24."],
	["Me he quedado sin fuerzas.",
		"Duerme con la E junto a una hoguera encendida (la del pueblo nunca se apaga) o en tu casa con el hogar encendido. Comer un plato de Brak o sentarte en un banco también te devuelve fuerzas."],
	["¿Cómo siembro?",
		"Con la azada ara una casilla de la llanura o de la marisma. Coge el grano (el 7, o desde el inventario) y pulsa la E sobre el surco. Los cultivos crecen con los días, también mientras duermes."],
	["¿Cómo cruzo el río?",
		"Por los vados, donde el agua cubre poco, o tendiendo un puente con la E desde la orilla: cada casilla cuesta madera."],
	["¿Dónde está cada vecino?",
		"En el minimapa son puntos ocres, y en el mapa (M) se ven enteros. De noche duermen en casa."],
	["¿Llueve?",
		"Cada día hay una posibilidad entre diez de que llueva, hasta el amanecer siguiente. El reloj lo dice. Por ahora la lluvia no cambia nada más."],
]
```
<!-- /código -->

## Pruébalo

Con Urko instalado en su carpintería, háblale fuera: te cuenta lo que más le
costaba de cuidar el fuego solo, y tu personaje le contesta. Vuelve a hablarle
el mismo día y te dirá otra cosa. Al día siguiente te cuenta el segundo
capítulo.

Pasa por delante de él sin pararte y te saludará. Cuando Urko y Tarsa hayan
acabado su trabajo del día, acércate a la plaza: igual los ves charlar. Y al
atardecer quédate junto a la hoguera: Urko cuenta de dónde salió el fuego del
clan, y Tarsa le corrige.
