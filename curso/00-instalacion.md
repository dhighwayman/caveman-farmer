# 0. Instalar Godot y crear el proyecto

Al terminar tendrás Godot instalado, un proyecto vacío y todo el arte del juego
dentro, listo para usar desde la primera línea de código.

## Instalar Godot

Godot es un único ejecutable, sin instalador ni dependencias. En macOS:

```
brew install --cask godot
```

O descárgalo de [godotengine.org](https://godotengine.org/download). Necesitas
**Godot 4** (este curso está hecho con 4.8). Coge la versión normal, no la
`.NET`: esa es para programar en C#, y aquí usaremos GDScript.

## Crear el proyecto

Al abrir Godot verás el gestor de proyectos.

1. **Crear** → nombre `Caveman Farmer`.
2. Elige una carpeta vacía.
3. Renderizador: **Forward+** (el que viene por defecto).
4. **Crear y editar**.

Se abre el editor con una escena vacía. No la guardes todavía: la escena
principal la creamos en la lección 2, cuando tenga algo que enseñar.

## Copiar el arte

El curso escribe todo el código, pero no dibuja: el arte ya está hecho. Copia la
carpeta **`assets/` entera** del juego terminado dentro de tu proyecto, con todo
lo que tiene dentro:

```
assets/            los dibujos del mundo: suelos, árboles, casas, el cavernícola,
                   los aldeanos, los animales, los cultivos...
assets/ui/         la fuente de píxeles, el tema, los iconos, los pictogramas
                   y el mapa
assets/interior/   las habitaciones por dentro
assets/intro/      los dos cuadros de la cinemática
assets/audio/      la música y los efectos
```

Cópiala desde fuera de Godot, con el Finder o la terminal. Al volver al editor,
la detecta e importa sola; tarda unos segundos la primera vez. Si algo no aparece
en el panel *FileSystem*, haz clic derecho sobre él y elige **Reimportar**.

Cada lección dirá qué dibujo usa cuando lo use por primera vez. De dónde sale
cada uno (casi todos de PixelLab, un generador de pixel art) lo cuenta el
apéndice.

## Compruébalo

En el panel *FileSystem* tienes que ver `assets/` con sus cuatro subcarpetas y
los PNG con su miniatura. Si ves los PNG con un icono genérico en vez de la
imagen, Godot aún no los ha importado: espera o reimporta.

Todavía no hay nada que ejecutar. Eso llega en la lección 2.
