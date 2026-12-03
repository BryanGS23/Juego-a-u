extends SceneTree

var fallos := 0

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

func tecla(codigo: Key) -> void:
	var evento := InputEventKey.new()
	evento.physical_keycode = codigo
	evento.keycode = codigo
	evento.pressed = true
	Input.parse_input_event(evento)
	await pasos(2)
	evento = evento.duplicate()
	evento.pressed = false
	Input.parse_input_event(evento)
	await pasos(2)

func validar() -> void:
	change_scene_to_file("res://escenas/pueblo_nivel_1.tscn")
	await pasos(6)
	var pueblo = current_scene
	var rosa = pueblo.get_node("Vecina")
	var jugador = pueblo.get_node("Player")
	var inicio: Vector2 = rosa.position
	await pasos(12)
	comprobar(rosa.position.distance_to(inicio) > 0.1, "Rosa debe pasear cuando esta sola.")
	comprobar(absf(rosa.position.x - rosa.origen.x) <= 42.1, "Rosa no debe salir de su paseo.")
	var fotogramas: Dictionary = {}
	for paso in range(65):
		await pasos(1)
		fotogramas[rosa.sprite.frame] = true
	comprobar(rosa.sprite.hframes == 4 and fotogramas.size() > 1, "La caminata debe usar las nuevas poses.")
	await tecla(KEY_E)
	comprobar(not rosa.hablando, "E lejos de Rosa no abre la charla.")
	jugador.position = rosa.position + Vector2(-65, -20)
	await pasos(4)
	comprobar(rosa.disponible() and rosa.saludo.visible, "El aviso aparece cerca de Rosa.")
	var quieta: Vector2 = rosa.position
	await pasos(4)
	comprobar(rosa.position.is_equal_approx(quieta), "Rosa se detiene al acercarse el jugador.")
	comprobar(rosa.sprite.frame == 0, "Rosa usa la pose de reposo al conversar.")
	await tecla(KEY_E)
	comprobar(rosa.hablando and rosa.interfaz.visible, "E inicia una conversacion.")
	comprobar(not jugador.is_physics_processing() and not pueblo._dialogo.visible, "Hablar detiene al jugador sin abrir una puerta.")
	for tema in range(4):
		rosa.elegir_tema(tema)
		var cantidad: int = rosa.leccion.size()
		comprobar(cantidad == [3, 3, 3, 6][tema], "Vocabulario incompleto en el tema %d" % tema)
		for pagina in range(cantidad):
			comprobar(rosa.palabra.text == rosa.leccion[pagina].palabra, "La palabra debe coincidir con el minijuego.")
			comprobar(rosa.texto.text.contains(rosa.palabra.text), "El ejemplo debe explicar la palabra mostrada.")
			comprobar(rosa.texto.text.contains("«") and rosa.texto.text.contains("»"), "Cada palabra necesita una oracion de ejemplo.")
			for referencia in ["en el juego", "las tablillas", "Roca del Alba", "el laberinto", "el reto"]:
				comprobar(not rosa.texto.text.contains(referencia), "La charla debe enseñar, sin describir los retos.")
			comprobar(rosa.opciones.get_child_count() == 2, "La opcion de releer ya no debe aparecer.")
			rosa.escritura = float(rosa.texto.text.length())
			rosa.texto.visible_characters = rosa.texto.text.length()
			rosa.avanzar()
		comprobar(rosa.tema == -1 and rosa.temas.visible, "La charla vuelve a los temas despues de cada grupo.")
	rosa.elegir_tema(1)
	await tecla(KEY_ESCAPE)
	comprobar(not rosa.hablando and jugador.is_physics_processing(), "Esc cierra y devuelve el movimiento.")
	jugador.position = Vector2(-1950, 144)
	await pasos(5)
	await tecla(KEY_E)
	comprobar(pueblo._dialogo.visible and not rosa.hablando, "Las puertas siguen funcionando independientemente de Rosa.")
	await tecla(KEY_ESCAPE)
	comprobar(jugador.is_physics_processing(), "Cancelar un viaje mantiene el movimiento.")
	print("RESULTADO VECINA: ", fallos, " fallos; paseo, proximidad, E, 15 lecciones, cierre y puertas comprobados.")
	quit(0 if fallos == 0 else 1)
