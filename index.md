---
title: Caveman Farmer
---

# Caveman Farmer

Un juego 2D de granja y supervivencia en **Godot 4**, y un curso que lo construye
desde cero: desde instalar el editor hasta un campo salvaje que hay que despejar,
con herramientas que se gastan, una casa que se levanta por fases y peces en el
río.

No hace falta saber Godot ni GDScript. El arte ya está hecho.

<p style="text-align:center">
  <img src="assets/ui/emblem.png" alt="Caveman Farmer" width="128">
</p>

## El curso

**[Empezar por la lección 0 →](curso/README.md)**

| # | Lección | Al terminar tienes |
| --- | --- | --- |
| [0](curso/00-instalacion.md) | Instalar Godot y crear el proyecto | Una ventana que abre |
| [1](curso/01-ajustes.md) | Ajustes del proyecto y controles | La base para que el pixel art se vea nítido |
| [2](curso/02-rejilla-y-suelo.md) | La rejilla y el suelo | Un campo de hierba |
| [3](curso/03-jugador-y-andar.md) | El jugador, la cámara y el ciclo de andar | Un cavernícola que camina en tres direcciones |
| [4](curso/04-casilla-y-plantar.md) | La casilla activa y plantar en ella | Un recuadro bajo tus pies y cultivos que crecen |
| [5](curso/05-el-borde.md) | Río, bosque y colisiones | El juego jugable |
| [6](curso/06-salir-del-juego.md) | `Esc` y el diálogo de salir | Pausa y confirmación |
| [7](curso/07-menu-y-fuente.md) | Menú, créditos y la interfaz de píxeles | El juego terminado, con su fuente y su portada |
| [8](curso/08-recursos.md) | Talar, romper y recoger | Recursos y contadores |
| [9](curso/09-energia-y-tiempo.md) | Energía y el paso del tiempo | Barra de energía y ciclo día/noche |
| [10](curso/10-animaciones.md) | Las animaciones del cavernícola | Golpear, coger y sembrar |
| [11](curso/11-orilla-y-linde.md) | La orilla y la linde del bosque | Un borde que no miente |
| [12](curso/12-herramientas-y-taller.md) | Herramientas, barra rápida y taller | Crafteo, durabilidad y un gesto por herramienta |
| [13](curso/13-cansancio-y-casa.md) | Cansarse, dormir y construir una casa | Un día que acaba y una choza de pie |
| [14](curso/14-pesca-y-orilla.md) | Peces en el río y bajar a la orilla | Se pesca con los pies en la arena, y solo donde burbujea |
| [A](curso/apendice-arte.md) | Apéndice: de dónde sale el arte | Cómo generar tus propios sprites |

## Cómo está escrito

Cada lección dice qué hacer **en el editor de Godot**, porque es así como se
aprende la herramienta, y acaba con algo que puedes **ejecutar y ver**. Si al
pulsar F5 no ves lo que dice el apartado «Compruébalo», no sigas a la siguiente.

Los bloques de fichero de cada lección no son una copia a mano del código: son la
fuente de la verdad. `curso/verificar.py` los extrae, construye el proyecto
lección a lección en un directorio temporal y ejecuta Godot en cada punto de
control, así que si una lección se rompe, salta.

## Las teclas

| Tecla | Acción |
| --- | --- |
| `WASD` / flechas | Andar por el campo |
| `Espacio` / `Intro` | Plantar en la casilla que pisas |
| `E` / `F` | Talar, romper o recoger — y pescar desde la orilla |
| `1` - `4` | Coger o dejar una herramienta de la barra |
| `B` | Construir el refugio, una fase cada vez |
| `R` | Dormir hasta el amanecer |
| `I` / `C` | Abrir el taller: personaje, mochila y crafteo |
| `Esc` | Volver al menú, o cerrar lo que esté abierto |

## Jugarlo

1. Instala Godot 4 (`brew install --cask godot`, o desde
   [godotengine.org](https://godotengine.org)).
2. Clona el repositorio y abre `project.godot` desde el gestor de proyectos.
3. Pulsa **F5**.

## Y por dentro

El [README](https://github.com/dhighwayman/caveman-farmer/blob/main/README.md)
cuenta las decisiones de diseño del juego terminado: por
qué los recursos, los momentos del día, las herramientas y las fases de la casa
son todos **tablas** en vez de comportamientos, por qué la interfaz pequeña se
dibuja en `_draw` en vez de importarse, y cómo el importador de arte convierte
imágenes generadas con IA en pixel art que encaja en la rejilla.
