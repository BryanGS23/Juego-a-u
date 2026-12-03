extends SceneTree

const RUTA_PRUEBA := "user://prueba_salida_laberinto.cfg"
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

func pulsar_e() -> void:
	var evento := InputEventKey.new()
	evento.keycode = KEY_E
	evento.physical_keycode = KEY_E
	evento.pressed = true
	Input.parse_input_event(evento)
	await pasos(2)
	evento = evento.duplicate()
	evento.pressed = false
	Input.parse_input_event(evento)
	await pasos(2)

func validar() -> void:
	var partida = root.get_node("Partida")
	partida.ruta_guardado = RUTA_PRUEBA
	partida.nueva_partida()
	change_scene_to_file("res://escenas/laberinto.tscn")
	await pasos()
	var nivel = current_scene
	var puerta = nivel.puerta_regreso
	comprobar(not puerta.abierta and not puerta.permite_entrada, "La salida debe comenzar cerrada.")
	nivel.jugador.position = puerta.position
	await pasos()
	await pulsar_e()
	comprobar(current_scene == nivel, "La puerta cerrada no debe permitir salir.")
	# Comprobar un camino real entre la entrada y el centro usando el cuerpo del jugador.
	var cola: Array[Vector2i] = [Vector2i.ZERO]
	var vistas := {Vector2i.ZERO: true}
	var inicio := Vector2(4541, 628)
	var cursor := 0
	var alcanzable := false
	while cursor < cola.size() and cola.size() < 18000:
		var celda := cola[cursor]
		cursor += 1
		var punto := inicio + Vector2(celda) * 32.0
		if punto.distance_to(puerta.position) < 1.0:
			alcanzable = true
			break
		for direccion in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var siguiente: Vector2i = celda + direccion
			if vistas.has(siguiente):
				continue
			var origen: Transform2D = nivel.jugador.global_transform
			origen.origin = punto
			if not nivel.jugador.test_move(origen, Vector2(direccion) * 32.0):
				vistas[siguiente] = true
				cola.append(siguiente)
	comprobar(alcanzable, "La puerta del centro debe ser accesible desde el inicio.")
	nivel.jugador.position = inicio
	for indice in range(15):
		nivel.recoger_letra(indice)
	for ronda in range(3):
		var usados: Array[int] = []
		for letra in nivel.PALABRAS[ronda].palabra:
			for indice in range(nivel.letras.size()):
				if nivel.letras[indice] == letra and not indice in usados:
					usados.append(indice)
					nivel.elegir_letra(indice)
					break
		nivel.comprobar_palabra()
		if ronda < 2:
			comprobar(not puerta.abierta, "Una palabra no debe abrir la puerta antes de tiempo.")
			nivel.comprobar_palabra()
	await nivel.salida_enfocada
	comprobar(nivel.cinematica_activa and not nivel.jugador.is_physics_processing(), "La secuencia debe detener al personaje.")
	comprobar(root.get_camera_2d() != nivel.jugador.get_node("Camera2D"), "La camara debe cambiar durante la revelacion.")
	comprobar(root.get_camera_2d().global_position.distance_to(puerta.global_position + Vector2(0, -25)) < 1.0, "La camara debe enfocar la puerta del centro.")
	comprobar(not puerta.permite_entrada, "No debe poder salir durante la animacion.")
	await nivel.salida_mostrada
	comprobar(puerta.abierta and puerta.apertura == 1.0 and puerta.permite_entrada, "La puerta debe terminar completamente abierta.")
	comprobar(nivel.jugador.is_physics_processing() and root.get_camera_2d() == nivel.jugador.get_node("Camera2D"), "Debe restaurar el control y la camara.")
	comprobar(partida.estado_nivel("laberinto").salida_abierta, "El desbloqueo debe quedar guardado.")
	# Volver a cargar una partida terminada no repite la secuencia.
	change_scene_to_file("res://escenas/laberinto.tscn")
	await pasos()
	nivel = current_scene
	puerta = nivel.puerta_regreso
	comprobar(puerta.abierta and puerta.permite_entrada and not nivel.cinematica_activa, "La salida debe seguir abierta al volver a cargar.")
	comprobar(not nivel.panel_palabra.visible, "No debe repetir el reto ni la revelacion al continuar.")
	await pulsar_e()
	comprobar(current_scene == nivel, "E lejos de la salida no debe cambiar de escena.")
	nivel.jugador.position = puerta.position
	await pasos()
	await pulsar_e()
	comprobar(current_scene.scene_file_path == "res://escenas/pueblo_nivel_1.tscn", "E cerca de la puerta debe devolver al pueblo.")
	partida.activa = false
	for sufijo in ["", ".bak", ".tmp"]:
		var ruta := ProjectSettings.globalize_path(RUTA_PRUEBA + sufijo)
		if FileAccess.file_exists(ruta):
			DirAccess.remove_absolute(ruta)
	print("RESULTADO SALIDA LABERINTO: ", fallos, " fallos; acceso, cierre, enfoque, apertura, guardado y regreso al pueblo comprobados.")
	quit(0 if fallos == 0 else 1)
