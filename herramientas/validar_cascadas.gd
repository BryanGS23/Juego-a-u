extends SceneTree
var nivel: Node2D
var jugador: CharacterBody2D
var fallos := 0
func _initialize() -> void:
	call_deferred("probar")
func verificar(ok: bool, texto: String) -> void:
	print("OK " if ok else "FALLO ",texto)
	if not ok:
		fallos += 1
func paso() -> void:
	await physics_frame
	if nivel.aprendizaje.minijuego_abierto:
		var a = nivel.aprendizaje
		var orden := ""
		for boton in a.banco.get_children():
			orden += boton.text.to_lower()
		verificar(orden != str(a._actual.respuesta), "Banco de letras siempre desordenado")
		verificar(not a.get_node(a.CONTENIDO + "Menu").visible, "Reto sin boton de menu")
		verificar(a._actual.id in ["za", "hai", "dehe"], "Vocabulario nuevo de naturaleza")
		a.entrada.text = "xxx"
		a._comprobar()
		var primera_pista: String = a.mensaje.text
		a._comprobar()
		verificar(a.mensaje.text != primera_pista and not a._actual.id in a.resueltas, "Pistas progresivas sin resolver el reto")
		a._comprobar()
		verificar(a.mensaje.text.contains(str(a._actual.pista)), "Ayuda completa tras varios intentos")
		a.entrada.text = a._actual.respuesta
		a._comprobar()
		verificar(a.mensaje.text.contains(str(a._actual.significado)), "Respuesta correcta explica su significado")
		a._seguir()
func saltar(destino: Vector2) -> bool:
	for i in range(180):
		if jugador.is_on_floor():
			break
		await paso()
	Input.action_press("ui_accept")
	await paso()
	await paso()
	Input.action_release("ui_accept")
	for i in range(350):
		var dx := destino.x-jugador.position.x
		Input.action_release("ui_left")
		Input.action_release("ui_right")
		if absf(dx)>7:
			Input.action_press("ui_left" if dx<0 else "ui_right")
		await paso()
		if nivel.muerto:
			print("MUERTE EN ",jugador.position," destino ",destino)
			return false
		if jugador.is_on_floor() and i>10:
			if absf(jugador.position.x-destino.x)<65:
				Input.action_release("ui_left")
				Input.action_release("ui_right")
				print("LLEGADA ",jugador.position)
				return true
	print("SIN LLEGAR ",jugador.position," destino ",destino)
	return false
func probar() -> void:
	root.get_node("ProgresoOscuridad/Preferencias").introduccion_vista = true
	nivel=load("res://escenas/cascadas.tscn").instantiate()
	root.add_child(nivel)
	current_scene=nivel
	jugador=nivel.jugador
	for i in range(90):
		await paso()
	verificar(jugador.is_on_floor(),"Inicio seguro")
	verificar(get_nodes_in_group("fondos_cascadas").size() == 3, "Tres fondos separados del plano jugable")
	for fondo in get_nodes_in_group("fondos_cascadas"):
		verificar(fondo.light_mask & jugador.get_node("LuzAntorcha").range_item_cull_mask != 0, "Paisaje recibe la luz del personaje")
	for punto in get_nodes_in_group("checkpoints_pueblo"):
		var farol: Sprite2D = punto.get_node("Farol")
		verificar(absf(farol.position.y + farol.texture.get_height() * farol.scale.y / 2) < 1, "Farol apoyado en la plataforma")
	verificar(not nivel.get_node("HUDPueblo").visible, "Panel superior oculto")
	verificar(get_nodes_in_group("letras_pueblo").size() == 9, "Nueve letras nuevas repartidas por el nivel")
	for letra in get_nodes_in_group("letras_pueblo"):
		var datos: Dictionary = letra.vocabulario.buscar(letra.palabra_id)
		verificar(letra.get_node("Visual/Tarjeta/Letra").text == str(datos.letras[letra.indice]).to_upper(), "Tarjeta coincide con la nueva palabra")
	verificar(not nivel.puede_recoger_gema(),"Meta exige tres palabras")
	var ruta := [Vector2(1302,591),Vector2(1213,175),Vector2(645,128),Vector2(127,373),Vector2(-308,388),Vector2(-733,69),Vector2(-1071,531),Vector2(-1404,160),Vector2(-1881,640)]
	var recorrible := true
	for destino in ruta:
		if not await saltar(destino):
			recorrible=false
			break
	verificar(recorrible,"Recorrido original")
	verificar(not nivel.aprendizaje.get_node("Notificaciones/Aviso").visible, "Recoleccion sin alertas")
	if recorrible:
		for i in range(20):
			var alturas := [580,420,520,320]
			if not await saltar(Vector2(-2500-i*400,alturas[i%4])):
				recorrible=false
				break
	verificar(recorrible,"Ampliacion completa")
	if recorrible:
		verificar(nivel.aprendizaje.resueltas == ["za", "hai", "dehe"],"Nueve letras y tres palabras nuevas durante el recorrido")
		verificar(root.get_node("ProgresoOscuridad").palabras_aprendidas.has("za") and root.get_node("ProgresoOscuridad").palabras_aprendidas.has("hai") and root.get_node("ProgresoOscuridad").palabras_aprendidas.has("dehe"), "Cuaderno registra las palabras de naturaleza")
		verificar(await saltar(Vector2(-10600,520)),"Llegada al santuario")
		for i in range(450):
			await paso()
		verificar(nivel.victoria and nivel.panel.visible,"Victoria al terminar")
		verificar(jugador.get_node("LuzAntorcha/AmbienteNocturno").color.is_equal_approx(Color.WHITE),"Oscuridad restaurada a luz")
		for fondo in get_nodes_in_group("fondos_cascadas"):
			verificar(fondo.modulate.is_equal_approx(Color.WHITE), "Victoria devuelve los colores del paisaje")
	# Una victoria reiniciada empieza con el nivel educativo limpio.
	if nivel.victoria:
		nivel._reintentar()
		for i in range(8):
			await physics_frame
		nivel=current_scene
		jugador=nivel.jugador
		verificar(nivel.aprendizaje.recogidas.is_empty(),"Volver a jugar restaura letras")
		verificar(not nivel.victoria and not nivel.muerto,"Volver a jugar restaura estado")
		verificar(jugador.get_node("LuzAntorcha/AmbienteNocturno").color != Color.WHITE,"Reinicio restaura noche")
		var letras := get_nodes_in_group("letras_pueblo")
		nivel.aprendizaje._al_recoger(letras[0],jugador)
		jugador.position=Vector2(-5700,510)
		jugador.velocity=Vector2.ZERO
		for i in range(20):
			await physics_frame
		verificar(nivel.punto_reaparicion.x == -5700,"Punto seguro intermedio")
		jugador.position=Vector2(-3585,280)
		jugador.velocity=Vector2.ZERO
		for i in range(100):
			await physics_frame
		verificar(nivel.muerto and nivel.derrota.visible,"Pinchos activan Game Over")
		nivel._reintentar()
		for i in range(15):
			await physics_frame
		nivel=current_scene
		jugador=nivel.jugador
		verificar(absf(jugador.position.x+5700)<2,"Reintento desde punto seguro")
		verificar(nivel.aprendizaje.recogidas.size()==1,"Aprendizaje se conserva tras morir")
		jugador.position=Vector2(-6500,740)
		jugador.velocity=Vector2(0,250)
		for i in range(100):
			await physics_frame
		verificar(nivel.muerto,"Caida al rio activa muerte")
		nivel._menu()
		for i in range(8):
			await physics_frame
		verificar(current_scene.scene_file_path=="res://escenas/pueblo_nivel_1.tscn" and not paused,"Regreso al pueblo funcional")
	print("RESULTADO CASCADAS ",fallos," fallos")
	quit(fallos)
