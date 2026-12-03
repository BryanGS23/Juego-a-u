# HñaHñu

Prototipo de un juego didáctico en Godot ambientado en el Valle del Mezquital, orientado al aprendizaje de palabras en hñähñu.

## Abrir el proyecto

1. Instalar Godot 4.7 o una versión compatible con el proyecto.
2. Importar el archivo `project.godot` en Godot.
3. Ejecutar con F5. Elegir **Continuar** o **Nueva partida**; después aparece el menú para ir al pueblo o salir. Desde las puertas del pueblo se accede a los minijuegos.

## Controles

- Pueblo: flechas o WASD para explorar; Espacio para un salto corto.
- Puertas del pueblo central: E o Enter para elegir un destino y confirmar el viaje.
- Rosa, la vecina junto al árbol a la derecha del inicio: E para conversar y aprender vocabulario; Esc para despedirte. Puedes elegir un grupo y avanzar a tu ritmo. Explica los significados con oraciones cotidianas en español, junto a la palabra correspondiente en hñähñu.
- Cascadas: flechas izquierda/derecha y Espacio para saltar.
- Esc en el pueblo central: volver al menú del pueblo. Esc en ese menú: regresar a la selección de partida.

## Guardado

Una partida iniciada desde el menú se guarda automáticamente al recoger letras, aprender palabras, alcanzar puntos seguros y encontrar parejas. Continúa los retos de Roca del Alba y Cascadas desde su punto seguro, conserva el avance y las letras del Laberinto, las parejas del Memorama, los niveles completados y la oscuridad recuperada. El archivo se guarda en `user://partida.cfg`, con copia de respaldo `.bak`, fuera del proyecto. **Continuar** permanece desactivado si no hay un guardado válido; **Nueva partida** pide confirmación antes de reemplazarlo. Ejecutar una escena con F6 no crea ni reemplaza una partida por sí solo.

## Estado actual

- Pueblo con movimiento libre y límites verticales.
- Pueblo central actualizado con accesos a Roca del Alba, Cascadas, Laberinto y Memorama; música ambiental y progreso global de oscuridad.
- Vecina con paseos cortos y conversaciones que consultan el vocabulario real de los cuatro minijuegos.
- Rosa usa una hoja de cuatro poses con fondo transparente en `assets/personajes/rosa_caminata.png`; mantiene su paseo lento y descansa durante las conversaciones.
- Respuesta sonora y visual: campanita y destello al recoger letras, melodía breve al acertar y dos notas suaves al equivocarse. Se aplica a Roca del Alba, Cascadas, Laberinto y Memorama; permanece activa mientras los retos pausan el mapa. Los efectos usan el canal de audio `Efectos`, separado de la música ambiental.
- Cascadas con movimiento de plataformas y derrota al caer al agua.
- Selector de niveles y puertas de cambio de escena.
- Laberinto con tres palabras: DEHE (agua), NXUNI (águila) y BODEHE (café). Las 15 letras aparecen desde el inicio, separadas por al menos 320 píxeles y con su palabra identificada. Se pueden recoger en cualquier orden; el inventario conserva también las letras de palabras futuras y no se generan letras nuevas al resolver cada reto. Los guardados anteriores se adaptan conservando el avance. Abrir `escenas/laberinto.tscn` y usar F6 para probarlo.
- Al resolver las tres palabras del laberinto, la cámara enfoca una puerta de piedra en el centro y muestra su apertura. Después devuelve el control al personaje; una flecha orienta hacia la salida. Acercarse y pulsar E permite regresar al pueblo. El desbloqueo queda guardado y la secuencia no se repite al continuar una partida terminada.
- Indicaciones del laberinto en un panel compacto y semitransparente de dos líneas en la esquina superior, con los contadores de Agua, Águila y Café; evita cruzarse con la barra de oscuridad.
- Más juegos y palabras pendientes de implementar.

La versión anterior de exploración del pueblo se conserva en `escenas/pueblo_exploracion.tscn`.

La carpeta `.godot/` se genera localmente al importar el proyecto y no se incluye en el repositorio.
