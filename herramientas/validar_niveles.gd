extends SceneTree

var fallos: int = 0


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


func cargar(ruta: String) -> Node:
	var resultado := change_scene_to_file(ruta)
	comprobar(resultado == OK, "No carga " + ruta)
	await pasos(8)
	return current_scene


func comprobar_nivel_1(nivel: Node) -> void:
	comprobar(nivel.scene_file_path == "res://escenas/pueblo_nivel_1.tscn", "Escena incorrecta del Nivel 1")
	var jugador = nivel.get_node("Player")
	comprobar(jugador.scene_file_path == "res://personaje/player_nivel_1.tscn", "Personaje compartido por error")
	comprobar(jugador.get_script().resource_path == "res://personaje/player_nivel_1.gd", "Controlador incorrecto del Nivel 1")
	comprobar(jugador.exploracion_libre and jugador.velocidad_exploracion == 250.0 and jugador.impulso_salto_exploracion == 230.0, "Configuracion de exploracion incorrecta")
	var ambiente: CanvasModulate = nivel.get_node("AmbientePuebloCentral")
	var halo: PointLight2D = jugador.get_node("LuzPersonaje")
	var fogata: PointLight2D = nivel.get_node("TileMapLayer/LuzFogata")
	comprobar(ambiente.color.get_luminance() < 0.15, "El pueblo central no comienza oscuro")
	comprobar(halo.enabled and halo.texture is GradientTexture2D, "Falta el halo radial del personaje")
	comprobar(fogata.enabled and fogata.position == Vector2(-8, 136), "Falta la luz fija de la fogata")
	comprobar(not nivel.has_node("GemaVictoria") and not nivel.has_node("RecorridoPueblo"), "Se mezclaron los mapas")
	comprobar(get_nodes_in_group("peligros_pueblo").is_empty(), "Peligros del Nivel 2 siguen activos")
	comprobar(not nivel.has_node("Navegacion"), "La interfaz superpuesta sigue visible")
	var fondo: Sprite2D = nivel.get_node("AtardecerPixeladoSobreMontañasYDesierto")
	var bordes: Rect2 = fondo.global_transform * fondo.get_rect()
	var camara: Camera2D = jugador.get_node("Camera2D")
	camara.force_update_scroll()
	var medida: Vector2 = root.get_visible_rect().size / camara.zoom
	var encuadre := Rect2(camara.get_screen_center_position() - medida / 2.0, medida)
	comprobar(bordes.grow(1.0).encloses(encuadre), "La camara muestra espacio fuera del fondo")


func validar() -> void:
	comprobar(ProjectSettings.get_setting("application/run/main_scene") == "res://escenas/menu_inicio.tscn", "F5 no inicia el menu de partidas")
	var menu_inicial = await cargar("res://escenas/menu_principal.tscn")
	menu_inicial.pueblo.pressed.emit()
	await pasos(12)
	comprobar_nivel_1(current_scene)
	var nivel = await cargar("res://escenas/pueblo_nivel_1.tscn")
	comprobar_nivel_1(nivel)
	var jugador = nivel.get_node("Player")
	var inicio: Vector2 = jugador.position
	var halo: PointLight2D = jugador.get_node("LuzPersonaje")
	var fogata: PointLight2D = nivel.get_node("TileMapLayer/LuzFogata")
	var inicio_halo := halo.global_position
	var posicion_fogata := fogata.global_position
	Input.action_press("ui_right")
	await pasos(12)
	Input.action_release("ui_right")
	comprobar(jugador.position.x > inicio.x + 35.0 and is_equal_approx(jugador.velocity.x, 250.0), "Movimiento de exploracion incorrecto")
	comprobar(is_equal_approx(halo.global_position.x - inicio_halo.x, jugador.position.x - inicio.x), "El halo no acompaña al personaje")
	comprobar(fogata.global_position == posicion_fogata, "La luz de la fogata se desplaza con el personaje")
	await pasos(2)
	var suelo: Vector2 = jugador.position
	var sprite_inicial: Vector2 = jugador.sprite.position
	Input.action_press("ui_accept")
	await pasos(1)
	Input.action_release("ui_accept")
	await pasos(7)
	comprobar(jugador.altura_salto > 0.0 and jugador.sprite.position.y < sprite_inicial.y, "Salto visual original incorrecto")
	comprobar(jugador.position == suelo, "El salto original altera el cuerpo fisico")
	print("PUEBLO CENTRAL: iluminación inicial, personaje y controles validados")
	# Escape permite volver al menu sin perder el progreso de la aventura.
	var escape := InputEventAction.new()
	escape.action = "ui_cancel"
	escape.pressed = true
	root.push_input(escape)
	await pasos(12)
	comprobar(current_scene.scene_file_path == "res://escenas/menu_principal.tscn", "Escape no abre el menu del pueblo")
	var selector = await cargar("res://escenas/niveles.tscn")
	selector.nivel2.pressed.emit()
	await pasos(12)
	nivel = current_scene
	comprobar(nivel.scene_file_path == "res://escenas/pueblo.tscn", "Acceso directo al Nivel 2 incorrecto")
	comprobar(nivel.jugador.get_script().resource_path == "res://personaje/player_pueblo.gd", "Controlador incorrecto del Nivel 2")
	comprobar(not nivel.jugador.exploracion_libre and nivel.jugador.velocidad == 500.0 and nivel.jugador.fuerza_salto == -800.0, "Configuracion de plataformas incorrecta")
	comprobar(get_nodes_in_group("peligros_pueblo").size() == 23 and nivel.has_node("GemaVictoria"), "Nivel 2 incompleto")
	nivel.morir(nivel.jugador)
	await pasos(65)
	comprobar(nivel.derrota.visible, "Game Over del Nivel 2 no funciona")
	nivel.derrota.get_node(nivel.BOTONES + "Menu").pressed.emit()
	await pasos(12)
	comprobar(current_scene.scene_file_path == "res://escenas/pueblo_nivel_1.tscn", "No regresa al pueblo central")
	selector = await cargar("res://escenas/niveles.tscn")
	selector.nivel1.pressed.emit()
	await pasos(12)
	comprobar_nivel_1(current_scene)
	print("INDEPENDENCIA: muerte del Nivel 2 no afecta al Nivel 1")
	# El borde derecho mantiene al jugador y a la camara dentro del mapa.
	jugador = current_scene.get_node("Player")
	jugador.position = Vector2(2250, 200)
	Input.action_press("ui_right")
	await pasos(12)
	Input.action_release("ui_right")
	comprobar(jugador.position.x <= 2255.0, "El jugador sale por el borde derecho")
	comprobar_nivel_1(current_scene)
	# La antigua entrada automática ya no saca al jugador del pueblo.
	nivel = current_scene
	current_scene.get_node("Player").position = Vector2(-2300, 144)
	await pasos(12)
	comprobar(current_scene == nivel, "La puerta original saca al jugador del pueblo central")
	selector = await cargar("res://escenas/niveles.tscn")
	selector.nivel2.pressed.emit()
	await pasos(12)
	nivel = current_scene
	comprobar(nivel.scene_file_path == "res://escenas/pueblo.tscn" and not nivel.muerto and not nivel.victoria, "Selector Nivel 2 no reinicia estado")
	selector = await cargar("res://escenas/niveles.tscn")
	selector.volver.pressed.emit()
	await pasos(12)
	comprobar(current_scene.scene_file_path == "res://escenas/cascadas.tscn", "Selector de Cascadas incorrecto")
	print("SELECTOR: Nivel 1, Nivel 2 y Cascadas validados")
	print("RESULTADO NIVELES: ", fallos, " fallos")
	quit(0 if fallos == 0 else 1)
