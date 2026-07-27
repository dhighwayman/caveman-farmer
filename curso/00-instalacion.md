# 0. Instalar Godot y crear el proyecto

## Instalar Godot

Godot es un único ejecutable, sin instalador ni dependencias. En macOS:

```
brew install --cask godot
```

O descárgalo de [godotengine.org](https://godotengine.org/download). Necesitas
**Godot 4** (este curso está hecho con 4.7). Coge la versión normal, no la
`.NET` — esa es para programar en C#, y aquí usaremos GDScript.

## Crear el proyecto

Al abrir Godot verás el gestor de proyectos.

1. **Crear** → nombre `CavemanFarmer`.
2. Elige una carpeta vacía.
3. Renderizador: **Forward+** (el que viene por defecto).
4. **Crear y editar**.

Se abre el editor con una escena vacía.

## Copiar el arte

Crea una carpeta `assets/` dentro del proyecto y copia ahí estos PNG del juego
terminado:

```
tile_grass.png          el césped
tile_grass_flowers.png  césped con flores
tile_tilled.png         tierra arada
tile_water.png          agua
tile_forest.png         copas de árboles
player_walk.png         el cavernícola, 4 fotogramas
crop.png                el cultivo, 3 etapas de crecimiento
```

Y la carpeta `assets/ui/` completa, con la fuente de píxeles, el tema y el arte de
las pantallas de título (lecciones 9 y 10):

```
ui/font.png  ui/font.fnt  ui/theme.tres  ui/menu_bg.png  ui/emblem.png
```

Cópialos desde fuera de Godot, con el Finder o la terminal. Al volver al editor,
los detecta e importa solo. Si no aparecen en el panel *FileSystem*, pulsa en
él y elige **Reimportar**.

> Los cinco tiles restantes del juego terminado (`soil_wet`, `dirt_cracked`,
> `pond`, `rock`, `sand`) no se usan. Cópialos si quieres jugar con ellos luego.

## La escena principal

Godot no tiene un «main» como tal: le dices qué escena arrancar.

1. En el panel *Scene*, **+ Otro nodo** → busca `Node2D` → **Crear**.
2. Doble clic en su nombre en el árbol y renómbralo a **`Main`**.
3. `Cmd+S` para guardar. Crea una carpeta `scenes/` y guárdalo como
   `scenes/main.tscn`.

`Node2D` es el nodo base de todo lo 2D: tiene posición, rotación y escala. `Main`
no dibuja nada por sí mismo, solo sirve de contenedor de todo lo demás.

## Compruébalo

Pulsa **F5**. Godot preguntará qué escena usar como principal: elige
`main.tscn`. Se abre una ventana gris vacía.

Es poco, pero significa que el proyecto arranca. Ciérrala con `Cmd+Q` o el botón
de stop del editor.

## Ficheros al terminar

**`scenes/main.tscn`**

```
[gd_scene format=3]

[node name="Main" type="Node2D"]
```

Un `.tscn` es texto plano: una lista de nodos con sus propiedades. Cuanto más
crezca la escena, más útil será compararlo con el tuyo.
