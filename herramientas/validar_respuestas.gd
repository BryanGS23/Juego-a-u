extends SceneTree

var fallos := 0
var eventos: Array[StringName] = []

func _initialize() -> void:
	call_deferred("validar")

func comprobar(condicion: bool, mensaje: String) -> void:
	if not condicion:
		fallos += 1
		push_error(mensaje)

func pasos(cantidad: int) -> void:
	for paso in range(cantidad):
		await physics_frame
		await process_frame

func esperar_audio() -> void:
	# El limite de repeticiones usa reloj real, no tiempo simulado del juego.
	var limite := Time.get_ticks_msec() + 85
	while Time.get_ticks_msec() < limite:
		await process_frame

func cargar(ruta: String) -> Node:
	paused = false
	change_scene_to_file(ruta)
	await pasos(6)
	eventos.clear()
	return current_scene

func practicar(ruta: String, id: String) -> void:
	var nivel = await cargar(ruta)
	var practica = nivel.get_node("AprendizajePueblo")
	var datos: Dictionary = practica.vocabulario.buscar(id)
	var letras: Array[Node] = []
	for nodo in get_nodes_in_group("letras_pueblo"):
		if nivel.is_ancestor_of(nodo) and nodo.palabra_id == id:
			letras.append(nodo)
	comprobar(letras.size() == datos.letras.size(), "Debe existir el grupo de letras del reto.")
	for letra in letras:
		practica._al_recoger(letra, nivel.get_node("Player"))
		await esperar_audio()
	comprobar(eventos.count(&"recoger") == letras.size(), "Cada letra debe tener una respuesta de recoleccion.")
	var total := eventos.size()
	practica._al_recoger(letras[0], nivel.get_node("Player"))
	comprobar(eventos.size() == total, "Una letra recogida no debe sonar otra vez.")
	comprobar(paused and practica.minijuego_abierto, "El reto debe abrir con el mapa pausado.")
	practica.entrada.text = "ZZZZ"
	practica._comprobar()
	comprobar(eventos.count(&"error") == 1 and not practica.todas_completadas(), "El intento incorrecto debe sonar sin resolver el reto.")
	practica.entrada.text = datos.respuesta
	practica._comprobar()
	comprobar(eventos.count(&"acierto") == 1 and id in practica.resueltas, "La respuesta correcta debe sonar durante la pausa.")
	total = eventos.size()
	practica._comprobar()
	comprobar(eventos.size() == total, "Una palabra resuelta no debe repetir el sonido.")
	await create_timer(0.55).timeout
	comprobar(root.get_node("RespuestaJuego").capa.get_child_count() == 0, "Los efectos de letras deben desaparecer aun en pausa.")
	practica.cerrar()

func validar() -> void:
	var respuesta = root.get_node("RespuestaJuego")
	respuesta.respuesta_emitida.connect(func(tipo: StringName) -> void: eventos.append(tipo))
	comprobar(respuesta.process_mode == Node.PROCESS_MODE_ALWAYS, "Los sonidos deben seguir activos con el mapa pausado.")
	comprobar(AudioServer.get_bus_index("Efectos") >= 0, "Debe existir un canal independiente para los efectos.")
	for tipo in [&"recoger", &"error", &"acierto"]:
		var sonido: AudioStreamWAV = respuesta.sonidos[tipo]
		var pico := 0
		for indice in range(0, sonido.data.size(), 2):
			pico = maxi(pico, absi(sonido.data.decode_s16(indice)))
		comprobar(sonido.get_length() > 0.1 and pico > 0 and pico < 32767, "El sonido debe tener duracion y muestras sin saturacion.")
	await practicar("res://escenas/pueblo.tscn", "ugi")
	await practicar("res://escenas/cascadas.tscn", "za")
	var nivel = await cargar("res://escenas/laberinto.tscn")
	for indice in range(4):
		nivel.recoger_letra(indice)
		await esperar_audio()
	comprobar(eventos.count(&"recoger") == 4, "El laberinto debe responder a sus cuatro letras.")
	for indice in [0, 1, 2, 3]:
		nivel.elegir_letra(indice)
	nivel.comprobar_palabra()
	comprobar(eventos.count(&"error") == 1 and not nivel.completado, "El error del laberinto debe tener sonido.")
	for indice in [1, 0, 3, 2]:
		nivel.elegir_letra(indice)
	nivel.comprobar_palabra()
	comprobar(eventos.count(&"acierto") == 1 and nivel.completado, "DEHE debe responder al acierto.")
	nivel = await cargar("res://escenas/memorama/memorama.tscn")
	nivel.espera_error = 0.05
	var tablillas: Array[Node] = nivel.get_node("%Tablero").get_children()
	var primera = tablillas[0]
	var distinta: Node
	var pareja: Node
	for tablilla in tablillas:
		if tablilla.entrada.identificador != primera.entrada.identificador:
			distinta = tablilla
		elif tablilla.cara != primera.cara:
			pareja = tablilla
	await nivel._al_seleccionar(primera)
	await nivel._al_seleccionar(distinta)
	comprobar(eventos.count(&"error") == 1 and nivel.parejas_encontradas == 0, "El memorama debe señalar una pareja incorrecta.")
	await nivel._al_seleccionar(primera)
	await nivel._al_seleccionar(pareja)
	comprobar(eventos.count(&"acierto") == 1 and nivel.parejas_encontradas == 1, "El memorama debe señalar la pareja correcta.")
	respuesta.reproducir(&"recoger")
	var total := eventos.size()
	respuesta.reproducir(&"recoger")
	comprobar(eventos.size() == total, "Las repeticiones inmediatas no deben saturar el audio.")
	print("RESULTADO RESPUESTAS: ", fallos, " fallos; sonidos, pausa, letras, errores y aciertos en cuatro minijuegos comprobados.")
	quit(0 if fallos == 0 else 1)
