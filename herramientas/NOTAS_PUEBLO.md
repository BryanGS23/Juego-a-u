# Pueblo: recorrido de la gema del alba

Proyecto original, rama Develop. No se necesita ejecutar un generador para jugar:
`escenas/pueblo.tscn` ya instancia `escenas/recorrido_pueblo.tscn`, una escena
normal y editable desde Godot.

## Diseno y controles

Nueve zonas entre x=-2280 y x=11120, una longitud de 13400 unidades. La ruta pasa
por la entrada, calles, tejados, sector peligroso, plaza, mercado elevado,
puentes del bosque, patio de hornos y santuario de la gema en (10980, 140).
Hay 45 plataformas, una carreta con superficie de apoyo y cajas/barriles/cercas/
troncos con colision. Diez huecos, seis grupos de pinchos, tres braseros periodicos,
tres troncos moviles y la deteccion inferior suman 23 Areas de peligro.
Faroles, balizas, braseros y puntos seguros suman 50 luces locales en el grupo
del recorrido, ademas de la antorcha, fogata original y luz de la gema.

Tres puestos seguros, en x=2250, 5700 y 8300, permiten reintentar desde el ultimo
alcanzado despues de morir. El estado de reaparicion se consume al recargar
Pueblo. Volver a jugar tras la victoria empieza desde el inicio. Seleccionar el
nivel de nuevo tambien empieza desde el inicio. El Nivel 1 permanece independiente.

En el Nivel 2 el salto mueve el cuerpo fisico. Su escena configura velocidad 500,
impulso -800 y gravedad 980. Altura teorica 326.5 unidades y alcance teorico
de unas 816 a igual altura. Las separaciones principales de suelo son 240,
260 y 320 unidades en el tramo original. En la ampliacion los huecos miden entre
280 y 340 unidades. Las plataformas y los apoyos de la ruta se validan con las
fisicas actuales mediante el verificador.
El jugador puede soltar izquierda/derecha en el aire para ajustar el aterrizaje.
Flechas o A/D para moverse; Espacio, W o arriba para saltar.

El Nivel 1 configura por separado velocidad de exploracion 250 e impulso visual
230. Estos valores se guardan en pueblo_nivel_1.tscn. Los del Nivel 2 se guardan
en pueblo.tscn. Ambos se pueden editar desde el inspector del nodo Player.

La colision del zorro solo en Pueblo mide 58x88, con el borde inferior 50 unidades
bajo su origen, alineado con sus sprites. El inicio es (-2102, 156), sobre el suelo
y=206. Las antiguas colisiones de exploracion del TileMap permanecen guardadas,
pero con capas desactivadas para evitar apoyos invisibles.

La muerte esta centralizada en `victoria_pueblo.gd`. Los peligros solo emiten
contacto. Los estados muerto/victoria se excluyen mutuamente. Reintentar recarga
Pueblo y restaura trampas, luces, gema y personaje en el ultimo punto seguro, o
en el inicio si no se alcanzo ninguno. No hay persistencia entre partidas nuevas.
Continuar abre Cascadas; menu abre niveles.tscn.

## Pruebas reproducibles

### Letras y palabras

Diez tarjetas repartidas en cajas, tejados y pasarelas forman tres retos. Al reunir
todas las letras de un reto, el mundo se pausa y aparece el panel morado para
escribir o pulsar letras. Deshacer corrige la entrada y Comprobar ofrece una pista
si hace falta. El acierto explica el significado antes de volver a explorar.
La gema comprueba que los tres retos esten resueltos. Al llegar antes, conserva
la gema y muestra las palabras pendientes y la zona de una letra que falta.

El catalogo y las posiciones estan en `escenas/vocabulario_pueblo.gd`.
UGI se usa con el sentido de endulzar, ENXE con el de angel y OFO con el de escribir.
En ENXE se admite la forma inicial sin marcas y se muestra `e̱nxe̱` al acertar.
La comprobacion distingue `ugi` de `u̱gi`, que tiene otro significado.
Fuente del contenido: Diccionario del hñähñu del Valle del Mezquital, ILV, 2010,
paginas impresas 364, 59 y 283. [Diccionario completo](https://www.idiomaotomi.org/sites/www.idiomaotomi.org/files/uploads/DicOtomiMezq_ote.pdf).

Las letras y palabras se conservan al reintentar tras morir, incluso antes del
primer puesto seguro. Volver a jugar despues de ganar y entrar de nuevo desde el
selector empiezan una partida nueva. Salir del minijuego al menu libera la pausa.

`herramientas/validar_palabras.gd` comprueba recogida, pausa, teclado, letras
repetidas, pistas, persistencia y el bloqueo/desbloqueo de la meta.

Godot 4.7.2, desde la raiz del proyecto:

```powershell
& 'C:/Users/brian/Downloads/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe' --headless --fixed-fps 120 --path . --script res://herramientas/validar_pueblo.gd
```

El verificador usa contacto real de fisicas para cada tipo de peligro, comprueba
el brasero apagado/encendido, muerte unica, exclusion con victoria, reinicio por
teclado, menu con eventos de raton y botones de continuar/reinicio. Completa una
ruta desde el inicio hasta la gema mediante entradas de direccion y salto, sin
teletransportar al personaje durante esa ruta. Los teletransportes de las otras
pruebas solo colocan al jugador frente a cada peligro para probarlos por separado.

La revision de sensacion de dificultad por una persona sigue siendo recomendable;
un recorrido automatizado no representa todos los estilos de juego.

## Arte original generado

Modo: herramienta integrada image_gen; no CLI ni API externa configurada.
Archivo original: `assets/images/pueblo_atlas.png`.
16 recortes PNG: `assets/images/pueblo/`.
El atlas queda conservado; los recortes no reemplazan recursos anteriores.
El estilo toma como direccion las referencias del usuario, con paleta de piedra,
madera, ocre y turquesa apropiada al pueblo existente. No copia personajes ajenos.

Prompt final usado:

> Create a production-ready original pixel art game asset atlas PNG with REAL transparent background. 1024x1024 square, exactly 4 columns and 4 rows of equal 256x256 cells, 16 isolated objects, no labels, no borders, no background, no shadows outside object. Side view for a 2D platformer, NOT isometric, no top-down. Handcrafted crisp pixel clusters, dark brown outlines, 16-bit detailed textures, warm ochre adobe and weathered wood, gray stone with moss, turquoise small accents. Consistent scale and coherent desert medieval village aesthetic. All sprites fully contained inside their cell with 16 pixel padding, no overlapping other cells, grounded bottom of each cell at y=240 relative to cell. Row 1 left to right: small wooden house with pitched tiled roof windows chimney, small gray stone/adobe house with green door and pitched roof, abandoned wooden cart with two wheels and flat top suitable for standing, stone well with timber canopy and bucket. Row 2: wooden crate with metal corners, wooden barrel with iron bands, short wooden fence section, horizontal fallen log. Row 3: thick wooden beam platform with flat walkable top and supports, gray cobblestone block platform with flat walkable top and vines, short row of 5 clearly sharp silver spikes with rust red base all same height, tall wooden lantern post with a bright amber lantern. Row 4: leafy low shrub, small twisted desert tree with green foliage, low stone fountain with turquoise water, small orange bonfire on a metal brazier. Each object single clean silhouette, transparent gaps everywhere else. Keep flat tops perfectly horizontal for gameplay. Full houses fill most cell, props fill their cells but retain natural proportions. No lettering or UI. No blur, no smooth vector shapes, no glossy 3D, no character. This is a sprite atlas for Godot with nearest-neighbor texture filtering.

La salida real tiene 1254x1254 y filas de alturas distintas; el preparador usa sus
limites observados. Filtrado por vecino mas cercano, proporcion uniforme en cada
objeto, sin deformacion independiente de ancho/alto.

## Herramientas de mantenimiento

- `preparar_recursos_pueblo.gd`: recorta el atlas a PNG individuales. Solo desarrollo.
- `construir_recorrido_pueblo.gd`: genera la escena editable de plataformas y arte.
  Sobrescribe recorrido_pueblo.tscn; no ejecutarlo si se han hecho ajustes manuales
  en esa escena que se quieran conservar.
- `validar_pueblo.gd`: pruebas de logica, fisica y navegacion.

No se modifican escenas de Cascadas, Laberinto, selector ni Game Over compartido.
