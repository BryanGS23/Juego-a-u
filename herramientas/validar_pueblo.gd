extends SceneTree

var fallos: int = 0
var muertes: int = 0
var victorias: int = 0
var resolver_palabras: bool = false

func _initialize() -> void:
	call_deferred("validar")

func comprobar(condicion: bool, texto: String) -> void:
	if not condicion:
		fallos += 1
		push_error(texto)

func pasos(cantidad: int) -> void:
	for i in cantidad:
		await physics_frame
		await process_frame
		if resolver_palabras and is_instance_valid(current_scene) and current_scene.has_node("AprendizajePueblo"):
			var practica = current_scene.get_node("AprendizajePueblo")
			if practica.minijuego_abierto:
				practica.entrada.text = str(practica._actual.respuesta)
				practica.comprobar.pressed.emit()
				practica.continuar.pressed.emit()

func soltar() -> void:
	for accion in ["ui_left", "ui_right", "ui_accept", "ui_up"]:
		Input.action_release(accion)

func cargar() -> Node2D:
	soltar()
	if is_instance_valid(current_scene):
		current_scene.queue_free()
		current_scene = null
		await pasos(2)
	var pueblo = load("res://escenas/pueblo.tscn").instantiate()
	root.add_child(pueblo)
	current_scene = pueblo
	muertes = 0
	victorias = 0
	pueblo.muerte_activada.connect(func(): muertes += 1)
	pueblo.victoria_completada.connect(func(): victorias += 1)
	await pasos(8)
	return pueblo

func buscar_peligro(texto: String) -> Area2D:
	for area in get_nodes_in_group("peligros_pueblo"):
		if area.descripcion == texto:
			return area
	return null

func validar() -> void:
	var pueblo = await cargar()
	comprobar(pueblo.jugador.is_on_floor(), "Inicio sin suelo")
	comprobar(not pueblo.jugador.exploracion_libre, "No usa plataformas reales")
	comprobar(pueblo.jugador.velocidad == 500 and pueblo.jugador.fuerza_salto == -800 and pueblo.jugador.gravedad == 980, "Fisicas alteradas")
	comprobar(not pueblo.muerto and not pueblo.victoria, "Resultado inicial activado")
	for sprite in pueblo.find_children("*", "Sprite2D", true, false):
		comprobar(sprite.texture != null, "Sprite sin textura " + str(sprite.get_path()))
	for colision in pueblo.find_children("*", "CollisionShape2D", true, false):
		comprobar(colision.shape != null, "Colision sin forma")
	print("RECURSOS: ", get_nodes_in_group("plataformas_pueblo").size(), " plataformas, ", get_nodes_in_group("peligros_pueblo").size(), " peligros, ", get_nodes_in_group("luces_pueblo").size(), " luces")
	# Cada peligro usa contacto real del servidor de fisicas.
	for descripcion in ["Pinchos", "Caida al pozo", "Brasero encendido", "Tronco espinado movil", "Caida fuera del escenario"]:
		pueblo = await cargar()
		var area = buscar_peligro(descripcion)
		comprobar(area != null, "No existe " + descripcion)
		pueblo.jugador.position = area.global_position + (Vector2(0, -30) if descripcion == "Brasero encendido" else Vector2.ZERO)
		await pasos(8)
		comprobar(pueblo.muerto and muertes == 1, "No mata o repite: " + descripcion)
		pueblo.morir(pueblo.jugador)
		pueblo.gema._al_entrar(pueblo.jugador)
		comprobar(muertes == 1 and not pueblo.victoria and not pueblo.gema.recolectada, "Carrera muerte/victoria")
		await pasos(60)
		comprobar(pueblo.derrota.visible, "No muestra Game Over")
		print("PELIGRO VALIDADO: ", descripcion)
	# Un brasero apagado permite pasar; al encenderse comprueba cuerpos presentes.
	pueblo = await cargar()
	var fuego = buscar_peligro("Brasero encendido")
	fuego._tiempo = 2.1
	await pasos(2)
	pueblo.jugador.position = fuego.global_position + Vector2(0, -30)
	await pasos(12)
	comprobar(not pueblo.muerto, "Mata cuando el fuego esta apagado")
	fuego._tiempo = 3.99
	await pasos(4)
	comprobar(pueblo.muerto, "No mata al encenderse con jugador presente")
	await pasos(60)
	# Reintentar mediante entrada de teclado al boton que recibio el foco.
	var accion := InputEventAction.new()
	accion.action = "ui_accept"
	accion.pressed = true
	root.push_input(accion)
	await pasos(1)
	accion = InputEventAction.new()
	accion.action = "ui_accept"
	accion.pressed = false
	root.push_input(accion)
	await pasos(12)
	pueblo = current_scene
	comprobar(not pueblo.muerto and not pueblo.victoria and not pueblo.gema.recolectada, "No reinicia partida")
	comprobar(pueblo.jugador.position.distance_to(Vector2(-2102, 156)) < 2, "Posicion de reinicio incorrecta")
	comprobar(get_nodes_in_group("peligros_pueblo").size() == 23, "Peligros duplicados")
	comprobar(pueblo.jugador.get_node("LuzAntorcha/AmbienteNocturno").color == Color(0.24, 0.29, 0.4, 1), "No restaura noche")
	print("REINICIO POR TECLADO VALIDADO")
	# Cada puesto seguro restaura su posicion y vuelve a crear las trampas.
	for x in [2250, 5700, 8300]:
		pueblo = await cargar()
		pueblo.jugador.position = Vector2(x, 156)
		await pasos(8)
		comprobar(pueblo.punto_reaparicion == Vector2(x, 156), "No activa el punto seguro")
		pueblo.morir(pueblo.jugador)
		await pasos(65)
		pueblo.derrota.get_node(pueblo.BOTONES + "Reintentar").pressed.emit()
		await pasos(12)
		pueblo = current_scene
		comprobar(not pueblo.muerto and not pueblo.victoria, "Estado incorrecto al reaparecer")
		comprobar(pueblo.jugador.position.distance_to(Vector2(x, 156)) < 2, "No reaparece en el punto seguro")
		comprobar(get_nodes_in_group("checkpoints_pueblo").size() == 3, "Puntos seguros duplicados")
		comprobar(get_nodes_in_group("peligros_pueblo").size() == 23, "Trampas duplicadas al reaparecer")
		comprobar(not has_meta(pueblo.REAPARICION_PENDIENTE), "Reaparicion pendiente sin consumir")
		print("PUNTO SEGURO VALIDADO: ", x)
	# Recorrido completo: solo entradas de direccion y salto.
	pueblo = await cargar()
	var comienzo_recorrido: int = Engine.get_physics_frames()
	resolver_palabras = true
	for x in [-1730, -1370, -940, -530, -170, 190, 530, 920, 1270, 1560, 1780, 2250, 2660, 3160, 3540, 3900, 4130, 4530, 4890, 5220, 5600, 5900, 6250, 6465, 6810, 7180, 7440, 7840, 8230, 8590, 8830, 9210, 9560, 9820, 10070, 10420, 10800, 10980]:
		if not await saltar_hasta(pueblo, x):
			comprobar(false, "Ruta no recorrible hacia " + str(x) + " desde " + str(pueblo.jugador.position))
			break
		if pueblo.victoria:
			break
	soltar()
	resolver_palabras = false
	print("TIEMPO SIMULADO DEL RECORRIDO: ", float(Engine.get_physics_frames() - comienzo_recorrido) / Engine.physics_ticks_per_second, " segundos")
	comprobar(pueblo.victoria and not pueblo.muerto, "No consigue gema al final de ruta")
	comprobar(pueblo.aprendizaje.resueltas.size() == 3, "No aprende las tres palabras en la ruta")
	comprobar(pueblo.jugador.position.x > 10880, "Victoria antes del final nuevo")
	pueblo.morir(pueblo.jugador)
	comprobar(not pueblo.muerto, "Game Over durante victoria")
	await pasos(220)
	comprobar(pueblo.panel.visible and victorias == 1, "Victoria no aparece o se duplica")
	comprobar(pueblo.jugador.get_node("LuzAntorcha/AmbienteNocturno").color.is_equal_approx(Color.WHITE), "No restaura el dia")
	for punto in get_nodes_in_group("luces_pueblo"):
		comprobar(is_zero_approx(punto.energy), "Luz sobreexpone el escenario final")
	print("RECORRIDO COMPLETO Y VICTORIA VALIDADOS")
	# Continuar real y ambos botones de menu/reinicio.
	pueblo.continuar.pressed.emit()
	await pasos(12)
	comprobar(current_scene.scene_file_path == "res://escenas/pueblo_nivel_1.tscn", "Continuar no regresa al pueblo")
	pueblo = await cargar()
	pueblo.reintentar.pressed.emit()
	await pasos(12)
	pueblo = current_scene
	comprobar(not pueblo.victoria and not pueblo.muerto, "Volver a jugar no reinicia")
	comprobar(pueblo.jugador.position.distance_to(pueblo.INICIO) < 2, "Volver a jugar no restaura el inicio")
	comprobar(pueblo.punto_reaparicion == pueblo.INICIO, "Volver a jugar conserva un punto seguro antiguo")
	pueblo.morir(pueblo.jugador)
	await pasos(65)
	var boton: Button = pueblo.derrota.get_node(pueblo.BOTONES + "Menu")
	var posicion := boton.get_global_rect().get_center()
	print("RATON: ", posicion, " viewport ", root.get_visible_rect(), " visible ", boton.is_visible_in_tree())
	var movimiento := InputEventMouseMotion.new()
	movimiento.position = posicion
	movimiento.global_position = posicion
	root.push_input(movimiento, true)
	await pasos(1)
	var raton := InputEventMouseButton.new()
	raton.button_index = MOUSE_BUTTON_LEFT
	raton.position = posicion
	raton.global_position = posicion
	raton.button_mask = MOUSE_BUTTON_MASK_LEFT
	raton.pressed = true
	root.push_input(raton, true)
	await pasos(1)
	raton = InputEventMouseButton.new()
	raton.button_index = MOUSE_BUTTON_LEFT
	raton.position = posicion
	raton.global_position = posicion
	raton.pressed = false
	root.push_input(raton, true)
	await pasos(12)
	comprobar(current_scene.scene_file_path == "res://escenas/pueblo_nivel_1.tscn", "Volver al pueblo por ratón no funciona")
	print("BOTONES, TECLADO Y RATON VALIDADOS")
	print("RESULTADO PUEBLO: ", fallos, " fallos")
	quit(0 if fallos == 0 else 1)

func saltar_hasta(pueblo: Node2D, x: float) -> bool:
	if not pueblo.jugador.is_on_floor():
		await pasos(6)
	Input.action_press("ui_accept")
	await pasos(1)
	Input.action_release("ui_accept")
	for i in 260:
		Input.action_release("ui_left")
		Input.action_release("ui_right")
		var diferencia: float = x - pueblo.jugador.position.x
		if absf(diferencia) > 9:
			Input.action_press("ui_right" if diferencia > 0 else "ui_left")
		await pasos(1)
		if pueblo.muerto:
			return false
		if pueblo.victoria:
			return true
		if i > 6 and pueblo.jugador.is_on_floor() and absf(diferencia) < 35:
			soltar()
			print("SALTO ALCANZADO: ", pueblo.jugador.position)
			return true
	return false
