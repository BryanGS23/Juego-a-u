extends SceneTree

const RUTA_PRUEBA := "user://prueba_letras_laberinto.cfg"
var fallos := 0

func _initialize() -> void:
	call_deferred("validar")

func comprobar(condicion: bool, mensaje: String) -> void:
	if not condicion:
		fallos += 1
		push_error(mensaje)

func pasos(cantidad: int = 5) -> void:
	for paso in range(cantidad):
		await physics_frame
		await process_frame

func fichas(nivel: Node) -> Array[Node]:
	var resultado: Array[Node] = []
	for nodo in nivel.get_children():
		if nodo.get_script() == load("res://escenas/letra_coleccionable.gd") and not nodo.is_queued_for_deletion():
			resultado.append(nodo)
	return resultado

func resolver(nivel: Node) -> void:
	var usados: Array[int] = []
	for letra in nivel.PALABRAS[nivel.ronda].palabra:
		for indice in range(nivel.letras.size()):
			if nivel.letras[indice] == letra and not indice in usados:
				usados.append(indice)
				nivel.elegir_letra(indice)
				break
	nivel.comprobar_palabra()

func validar() -> void:
	change_scene_to_file("res://escenas/laberinto.tscn")
	await pasos()
	var nivel = current_scene
	var iniciales := fichas(nivel)
	comprobar(iniciales.size() == 15, "Las quince letras deben aparecer desde el comienzo.")
	var posiciones: Array[Vector2] = nivel._posiciones.duplicate()
	for a in range(posiciones.size()):
		for b in range(a):
			comprobar(posiciones[a].distance_to(posiciones[b]) >= 320.0, "Las letras deben mantenerse separadas.")
	nivel.jugador.set_physics_process(false)
	# Recoger primero cafe y aguila, usando las colisiones reales.
	for id in [14, 9, 13, 10, 12, 11, 8, 4, 7, 5, 6, 3, 0, 2, 1]:
		for ficha in fichas(nivel):
			if ficha.indice == id:
				comprobar(not ficha.significado.is_empty(), "Cada letra debe identificar su palabra.")
				nivel.jugador.position = ficha.position
				break
		await pasos(4)
		comprobar(id in nivel.inventario_global, "Debe recoger una letra aunque sea de otra palabra.")
	comprobar(nivel.inventario_global.size() == 15 and fichas(nivel).is_empty(), "Todas las letras deben quedar guardadas tras una sola busqueda.")
	for ronda in range(3):
		comprobar(nivel.panel_palabra.visible and not nivel.jugador.is_physics_processing(), "Las palabras ya reunidas deben poder formarse directamente.")
		comprobar(nivel.recogidas.size() == nivel.letras.size(), "No debe pedir buscar otra vez las letras recogidas.")
		resolver(nivel)
		comprobar(nivel.completado, "Cada palabra debe seguir siendo resoluble.")
		nivel.comprobar_palabra()
		comprobar(nivel._posiciones == posiciones and fichas(nivel).is_empty(), "Cambiar de palabra no debe generar o mover letras.")
	if nivel.cinematica_activa or nivel._revelacion_programada:
		await nivel.salida_mostrada
	comprobar(nivel.jugador.is_physics_processing(), "Al terminar debe poder seguir explorando.")
	# Migrar un guardado anterior con DEHE resuelta y una letra de NXUNI.
	var partida = root.get_node("Partida")
	partida.ruta_guardado = RUTA_PRUEBA
	partida.nueva_partida()
	var antiguas: Array[Vector2] = []
	for indice in range(4, 9):
		antiguas.append(posiciones[indice])
	partida.guardar_nivel("laberinto", {
		"ronda": 1, "recogidas": [1], "orden": [], "completado": false,
		"posiciones": antiguas, "ubicacion": Vector2(4541, 628),
	})
	change_scene_to_file("res://escenas/laberinto.tscn")
	await pasos()
	nivel = current_scene
	comprobar(nivel.ronda == 1 and nivel.recogidas == [1], "La migracion debe conservar la ronda y las letras.")
	comprobar(nivel.inventario_global.size() == 5 and fichas(nivel).size() == 10, "El guardado anterior debe incluir las letras futuras sin perder las recogidas.")
	comprobar(nivel._posiciones[4] == antiguas[0], "La migracion debe conservar las posiciones de las letras anteriores.")
	comprobar(partida.estado_nivel("laberinto").has("inventario_global"), "La migracion debe guardarse en el formato nuevo.")
	partida.activa = false
	for sufijo in ["", ".bak", ".tmp"]:
		var ruta := ProjectSettings.globalize_path(RUTA_PRUEBA + sufijo)
		if FileAccess.file_exists(ruta):
			DirAccess.remove_absolute(ruta)
	print("RESULTADO LETRAS LABERINTO: ", fallos, " fallos; quince letras iniciales, cualquier orden, sin regeneracion y guardados anteriores comprobados.")
	quit(0 if fallos == 0 else 1)
