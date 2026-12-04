extends SceneTree

var fallos: int = 0
const VOCABULARIO = preload("res://escenas/vocabulario_pueblo.gd")

func _initialize() -> void:
	call_deferred("validar")

func comprobar(condicion: bool, mensaje: String) -> void:
	if not condicion:
		fallos += 1
		push_error(mensaje)

func pasos(cantidad: int) -> void:
	for i in cantidad:
		await physics_frame
		await process_frame

func cargar() -> Node2D:
	paused = false
	change_scene_to_file("res://escenas/pueblo.tscn")
	await pasos(8)
	return current_scene

func token(id: String, indice: int) -> Area2D:
	for letra in get_nodes_in_group("letras_pueblo"):
		if letra.palabra_id == id and letra.indice == indice:
			return letra
	return null

func recoger(pueblo: Node2D, id: String, indice: int) -> void:
	var letra := token(id, indice)
	pueblo.aprendizaje._al_recoger(letra, pueblo.jugador)
	await pasos(2)

func tecla(codigo: int, caracter: int = 0) -> void:
	var evento := InputEventKey.new()
	evento.keycode = codigo
	evento.physical_keycode = codigo
	evento.unicode = caracter
	evento.pressed = true
	root.push_input(evento, true)
	evento = InputEventKey.new()
	evento.keycode = codigo
	evento.physical_keycode = codigo
	evento.pressed = false
	root.push_input(evento, true)
	await pasos(1)

func validar() -> void:
	root.get_node("ProgresoOscuridad/Preferencias").introduccion_vista = true
	var pueblo = await cargar()
	var practica = pueblo.aprendizaje
	comprobar(get_nodes_in_group("letras_pueblo").size() == 10, "No hay diez letras")
	# Contacto real con la meta sin palabras: debe conservarse la gema.
	pueblo.jugador.position = Vector2(10980, 156)
	await pasos(8)
	comprobar(not pueblo.victoria and not pueblo.gema.recolectada, "Gema sin palabras completadas")
	comprobar(practica.get_node("Notificaciones/Aviso").visible, "No avisa de palabras pendientes")
	pueblo.jugador.position = Vector2(-2102, 156)
	await recoger(pueblo, "ugi", 1)
	await recoger(pueblo, "ugi", 2)
	comprobar(not practica.minijuego_abierto, "Abre antes de reunir todas las letras")
	await recoger(pueblo, "ugi", 1)
	comprobar(practica.recogidas.size() == 2, "Letra duplicada")
	# La tercera letra se obtiene mediante superposicion fisica.
	pueblo.jugador.position = Vector2(1780, -70)
	await pasos(8)
	comprobar(practica.minijuego_abierto and paused, "No abre al recoger la ultima letra")
	var posicion: Vector2 = pueblo.jugador.position
	Input.action_press("ui_right")
	await pasos(20)
	Input.action_release("ui_right")
	comprobar(pueblo.jugador.position == posicion, "Se mueve durante el minijuego")
	pueblo.morir(pueblo.jugador)
	comprobar(not pueblo.muerto, "Muere durante la practica pausada")
	practica.entrada.text = "u̱gi"
	practica.comprobar.pressed.emit()
	comprobar(practica.resueltas.is_empty(), "Confunde ugi con u marcado")
	comprobar(practica.mensaje.text.contains("Pista"), "Falta pista al fallar")
	practica._seguir()
	comprobar(paused and practica.minijuego_abierto, "Continua sin resolver")
	practica.entrada.text = "i"
	practica._deshacer()
	comprobar(practica.entrada.text.is_empty(), "No deshace la letra")
	await tecla(KEY_U, 117)
	await tecla(KEY_G, 103)
	await tecla(KEY_I, 105)
	comprobar(practica.entrada.text == "ugi", "El teclado no escribe en el minijuego pausado")
	await tecla(KEY_ENTER, 13)
	practica.comprobar.pressed.emit()
	comprobar(practica.resueltas.size() == 1, "Completado duplicado")
	comprobar(practica.mensaje.text.contains("Perfecto") and practica.mensaje.text.contains("endulzar"), "No ensena significado")
	practica.continuar.pressed.emit()
	comprobar(not paused, "No reanuda el recorrido")
	print("UGI: recogida, pausa, errores, deshacer y significado validados")
	# Reintentar sin puesto seguro conserva tambien el aprendizaje parcial.
	await recoger(pueblo, "enxe", 2)
	pueblo.morir(pueblo.jugador)
	await pasos(65)
	pueblo.derrota.get_node(pueblo.BOTONES + "Reintentar").pressed.emit()
	await pasos(12)
	pueblo = current_scene
	practica = pueblo.aprendizaje
	comprobar("ugi" in practica.resueltas and practica.recogidas.has("enxe_2"), "Pierde progreso al morir")
	comprobar(token("enxe", 2).recolectada and not token("enxe", 2).get_node("Visual").visible, "Reaparece letra recogida")
	for indice in [0, 1, 3]:
		await recoger(pueblo, "enxe", indice)
	comprobar(practica.minijuego_abierto, "ENXE no abre")
	# Los botones ofrecen dos E independientes.
	practica.entrada.text = ""
	practica._actualizar_entrada()
	for caracter in ["E", "N", "X", "E"]:
		var pulsado := false
		for boton in practica.banco.get_children():
			if boton.text == caracter and not boton.disabled:
				boton.pressed.emit()
				pulsado = true
				break
		comprobar(pulsado, "Falta boton repetido " + caracter)
	practica.comprobar.pressed.emit()
	comprobar("enxe" in practica.resueltas and practica.mensaje.text.contains("ángel"), "ENXE incorrecto")
	comprobar(practica.mensaje.text.contains("e̱nxe̱"), "No muestra escritura de referencia")
	practica.continuar.pressed.emit()
	for indice in [1, 2, 0]:
		await recoger(pueblo, "ofo", indice)
	practica.entrada.text = "OOF"
	practica.comprobar.pressed.emit()
	comprobar(not practica.todas_completadas(), "Acepta letras en orden incorrecto")
	practica.entrada.text = "OFO"
	practica.comprobar.pressed.emit()
	comprobar(practica.todas_completadas() and practica.mensaje.text.contains("escribir"), "OFO incorrecto")
	practica.continuar.pressed.emit()
	# El aprendizaje completo tambien debe sobrevivir al reintento en un puesto seguro.
	pueblo.jugador.position = Vector2(8300, 156)
	await pasos(8)
	pueblo.morir(pueblo.jugador)
	await pasos(65)
	pueblo.derrota.get_node(pueblo.BOTONES + "Reintentar").pressed.emit()
	await pasos(12)
	pueblo = current_scene
	practica = pueblo.aprendizaje
	comprobar(practica.todas_completadas() and practica.recogidas.size() == 10, "Pierde palabras en punto seguro")
	comprobar(pueblo.jugador.position.distance_to(Vector2(8300, 156)) < 2, "No restaura el punto seguro con aprendizaje")
	pueblo.jugador.position = Vector2(10980, 156)
	await pasos(8)
	comprobar(pueblo.victoria, "No desbloquea la meta con las tres palabras")
	comprobar(root.get_node("ProgresoOscuridad").palabras_aprendidas.has("ugi") and root.get_node("ProgresoOscuridad").palabras_aprendidas.has("e̱nxe̱") and root.get_node("ProgresoOscuridad").palabras_aprendidas.has("ofo"), "Cuaderno incompleto tras aprender las tres palabras")
	await pasos(220)
	comprobar(pueblo.panel.visible, "No aparece victoria")
	pueblo.reintentar.pressed.emit()
	await pasos(12)
	pueblo = current_scene
	comprobar(pueblo.aprendizaje.resueltas.is_empty() and pueblo.aprendizaje.recogidas.is_empty(), "Partida nueva conserva palabras")
	comprobar(get_nodes_in_group("letras_pueblo").size() == 10, "Letras duplicadas al reiniciar")
	# Salir desde el minijuego debe liberar la pausa del selector.
	for indice in [0, 1, 2]:
		pueblo.aprendizaje._al_recoger(token("ugi", indice), pueblo.jugador)
	pueblo.morir(pueblo.jugador)
	await pasos(65)
	comprobar(pueblo.muerto and not paused, "Abre practica despues de morir")
	pueblo.derrota.get_node(pueblo.BOTONES + "Reintentar").pressed.emit()
	await pasos(12)
	pueblo = current_scene
	comprobar(pueblo.aprendizaje.minijuego_abierto and paused, "No reabre la practica pendiente al reintentar")
	pueblo.aprendizaje.get_node(pueblo.aprendizaje.CONTENIDO + "Menu").pressed.emit()
	await pasos(12)
	comprobar(not paused and current_scene.scene_file_path == "res://escenas/pueblo_nivel_1.tscn", "El regreso al pueblo queda pausado o abre otra escena")
	print("ENXE, OFO, persistencia, meta y salida al menu validados")
	print("RESULTADO PALABRAS: ", fallos, " fallos")
	quit(0 if fallos == 0 else 1)
