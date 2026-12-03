extends SceneTree
## Dos ejecuciones independientes comprueban el guardado real en disco.
const RUTA_PRUEBA := "user://prueba_guardado_automatizada.cfg"
var fallos := 0

func _initialize() -> void:
	call_deferred("validar")

func comprobar(condicion: bool, mensaje: String) -> void:
	if not condicion:
		fallos += 1
		push_error(mensaje)

func pasos(cantidad: int = 6) -> void:
	for paso in range(cantidad):
		await physics_frame
		await process_frame

func cargar(ruta: String) -> Node:
	paused = false
	change_scene_to_file(ruta)
	await pasos()
	return current_scene

func limpiar_prueba() -> void:
	for sufijo in ["", ".bak", ".tmp"]:
		var archivo := ProjectSettings.globalize_path(RUTA_PRUEBA + sufijo)
		if FileAccess.file_exists(archivo):
			DirAccess.remove_absolute(archivo)

func validar() -> void:
	var partida = root.get_node("Partida")
	partida.ruta_guardado = RUTA_PRUEBA
	if "--leer" in OS.get_cmdline_user_args():
		await leer(partida)
	else:
		await escribir(partida)
	print("RESULTADO GUARDADO ", "LECTURA" if "--leer" in OS.get_cmdline_user_args() else "ESCRITURA", ": ", fallos, " fallos")
	quit(0 if fallos == 0 else 1)

func escribir(partida: Node) -> void:
	limpiar_prueba()
	var inicio = await cargar("res://escenas/menu_inicio.tscn")
	comprobar(inicio.continuar.disabled, "Continuar debe estar desactivado sin una partida.")
	inicio.nueva.pressed.emit()
	await pasos()
	comprobar(current_scene.scene_file_path == "res://escenas/menu_principal.tscn", "Nueva partida debe abrir el menu del pueblo.")
	comprobar(partida.activa and partida.hay_partida(), "La partida nueva debe guardarse en disco.")
	var nivel = await cargar("res://escenas/pueblo.tscn")
	var practica = nivel.aprendizaje
	for nodo in get_nodes_in_group("letras_pueblo"):
		if nivel.is_ancestor_of(nodo) and nodo.palabra_id == "ugi":
			practica._al_recoger(nodo, nivel.jugador)
	await pasos()
	practica.entrada.text = "ugi"
	practica._comprobar()
	nivel.punto_reaparicion = Vector2(-1730, 156)
	practica.guardar_progreso()
	partida.aprender("e̱nxe̱", "ángel")
	comprobar(partida.palabras.has("ugi"), "La palabra resuelta debe quedar aprendida.")
	nivel = await cargar("res://escenas/laberinto.tscn")
	nivel.recoger_letra(nivel.inicio_palabra(2) + 2)
	for indice in range(4):
		nivel.recoger_letra(indice)
	for indice in [1, 0, 3, 2]:
		nivel.elegir_letra(indice)
	nivel.comprobar_palabra()
	nivel.comprobar_palabra()
	nivel.recoger_letra(nivel.inicio_palabra(1) + 1)
	comprobar(partida.estado_nivel("laberinto").ronda == 1, "Debe guardar la segunda palabra del laberinto.")
	nivel = await cargar("res://escenas/memorama/memorama.tscn")
	var tablillas: Array[Node] = nivel.get_node("%Tablero").get_children()
	var primera = tablillas[0]
	var pareja: Node
	for tablilla in tablillas:
		if tablilla.entrada.identificador == primera.entrada.identificador and tablilla.cara != primera.cara:
			pareja = tablilla
	await nivel._al_seleccionar(primera)
	await nivel._al_seleccionar(pareja)
	comprobar(partida.estado_nivel("memorama").parejas.size() == 1, "Debe guardar la pareja del memorama.")
	partida.guardar_nivel("pueblo_central", {"posicion": Vector2(-1710, 144)})
	root.get_node("ProgresoOscuridad").registrar_nivel_completado(&"cascadas")
	comprobar(partida.datos_guardados().niveles == [&"cascadas"], "Debe guardar niveles completados.")
	comprobar(FileAccess.file_exists(RUTA_PRUEBA + ".bak"), "Debe conservar una copia de respaldo.")

func leer(partida: Node) -> void:
	comprobar(not partida.activa, "El segundo proceso debe comenzar sin cargar la partida automaticamente.")
	var inicio = await cargar("res://escenas/menu_inicio.tscn")
	comprobar(not inicio.continuar.disabled, "Continuar debe reconocer el guardado del proceso anterior.")
	inicio.continuar.pressed.emit()
	await pasos()
	comprobar(current_scene.scene_file_path == "res://escenas/menu_principal.tscn", "Continuar debe abrir el menu del pueblo.")
	comprobar(root.get_node("ProgresoOscuridad").obtener_oscuridad() == 75.0, "Debe restaurar la oscuridad del mundo.")
	comprobar(partida.palabras.has("ugi") and partida.palabras.has("dehe"), "Debe restaurar las palabras aprendidas.")
	comprobar(partida.palabras.get("enxe", {}).get("palabra", "") == "e̱nxe̱", "Debe conservar la escritura y los signos en hñähñu.")
	current_scene.pueblo.pressed.emit()
	await pasos()
	comprobar(current_scene.get_node("Player").position.distance_to(Vector2(-1710, 144)) < 2.0, "Debe restaurar la ubicacion del pueblo.")
	var nivel = await cargar("res://escenas/pueblo.tscn")
	comprobar("ugi" in nivel.aprendizaje.resueltas and nivel.aprendizaje.recogidas.size() == 3, "Debe restaurar letras y palabras del reto.")
	comprobar(nivel.punto_reaparicion == Vector2(-1730, 156), "Debe restaurar el punto seguro.")
	nivel = await cargar("res://escenas/laberinto.tscn")
	comprobar(nivel.ronda == 1 and nivel.recogidas == [1], "Debe restaurar el avance parcial del laberinto.")
	var restantes := 0
	for nodo in nivel.get_children():
		if nodo.get_script() == load("res://escenas/letra_coleccionable.gd"):
			restantes += 1
	comprobar(restantes == 9, "Solo deben reaparecer las nueve letras pendientes de las tres palabras.")
	comprobar(11 in nivel.inventario_global, "Debe conservar una letra recogida por adelantado para cafe.")
	nivel = await cargar("res://escenas/memorama/memorama.tscn")
	comprobar(nivel.parejas_encontradas == 1 and nivel.intentos == 1, "Debe restaurar la pareja y los intentos del memorama.")
	inicio = await cargar("res://escenas/menu_inicio.tscn")
	inicio.nueva.pressed.emit()
	comprobar(inicio.confirmar.visible and partida.palabras.has("ugi"), "Nueva partida debe pedir confirmacion sin borrar aun.")
	inicio.confirmar.hide()
	comprobar(partida.hay_partida(), "Cancelar debe conservar el guardado.")
	inicio.nueva.pressed.emit()
	inicio.confirmar.confirmed.emit()
	await pasos()
	comprobar(partida.estados.is_empty() and partida.palabras.is_empty(), "Confirmar nueva partida debe reiniciar todo el avance.")
	comprobar(root.get_node("ProgresoOscuridad").obtener_oscuridad() == 100.0, "Nueva partida debe restaurar la oscuridad inicial.")
	# Si el archivo principal queda incompleto, recuperar el ultimo respaldo.
	var roto := FileAccess.open(RUTA_PRUEBA, FileAccess.WRITE)
	roto.store_string("[partida]\nversion=1\n")
	roto.close()
	comprobar(partida.hay_partida() and partida.continuar_partida(), "Debe recuperar una copia de respaldo valida.")
	comprobar(partida.palabras.has("ugi"), "El respaldo debe recuperar el avance anterior.")
	# Un archivo incompleto no debe producir una partida ficticia.
	partida.activa = false
	limpiar_prueba()
	var archivo := FileAccess.open(RUTA_PRUEBA, FileAccess.WRITE)
	archivo.store_string("[partida]\nversion=1\n")
	archivo.close()
	comprobar(not partida.hay_partida(), "Un guardado incompleto no debe habilitar Continuar.")
	limpiar_prueba()
