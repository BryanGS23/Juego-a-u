extends Node2D

signal salida_mostrada
signal salida_enfocada

const LETRA = preload("res://escenas/letra_coleccionable.gd")
const PALABRAS := [
	{"palabra": "DEHE", "significado": "AGUA", "letras": ["E", "D", "E", "H"]},
	{"palabra": "NXUNI", "significado": "ÁGUILA", "letras": ["I", "N", "U", "X", "N"]},
	{"palabra": "BODEHE", "significado": "CAFÉ", "letras": ["E", "H", "B", "E", "O", "D"]},
]
const PASO := 32.0
const SEPARACION := 320.0

var ronda := 0
var letras: Array = PALABRAS[0]["letras"]
var inventario_global: Array[int] = []
var fichas_datos: Array[Dictionary] = []
var _posiciones_anteriores: Array[Vector2] = []

@onready var jugador: CharacterBody2D = $JugadorLaberinto
@onready var puerta_regreso = $PuertaRegreso
var cinematica_activa := false
var _revelacion_programada := false
var recogidas: Array[int] = []
var orden: Array[int] = []
var botones: Array[Button] = []
var estado: Label
var casillas: Label
var mensaje: Label
var panel_palabra: Control
var comprobar: Button
var deshacer: Button
var completado := false
var pista: Label
var pregunta: Label
var fila: HBoxContainer
var volver_menu: Button
var hud: PanelContainer
var _posiciones: Array[Vector2] = []
var _restaurando := false

func _ready() -> void:
	puerta_regreso.jugador = jugador
	for numero in range(PALABRAS.size()):
		for caracter in PALABRAS[numero]["letras"]:
			fichas_datos.append({"letra": caracter, "ronda": numero, "significado": PALABRAS[numero]["significado"]})
	crear_interfaz()
	var datos := Partida.estado_nivel("laberinto")
	_restaurando = not datos.is_empty()
	ronda = clampi(int(datos.get("ronda", 0)), 0, PALABRAS.size() - 1)
	actualizar_reto()
	var fondo: Sprite2D = $FondoDeMazmorraRocosaConBrotes
	var limites: Rect2 = fondo.global_transform * fondo.get_rect()
	var ubicacion: Variant = datos.get("ubicacion", jugador.position)
	if ubicacion is Vector2 and ubicacion.is_finite() and limites.has_point(ubicacion):
		jugador.position = ubicacion
	var fichas: Variant = datos.get("posiciones", [])
	if fichas is Array and fichas.size() == fichas_datos.size():
		for posicion in fichas:
			if posicion is Vector2 and posicion.is_finite() and limites.has_point(posicion):
				_posiciones.append(posicion)
		if _posiciones.size() != fichas_datos.size():
			_posiciones.clear()
	elif fichas is Array and fichas.size() == letras.size():
		for posicion in fichas:
			if posicion is Vector2 and posicion.is_finite() and limites.has_point(posicion):
				_posiciones_anteriores.append(posicion)
		if _posiciones_anteriores.size() != letras.size():
			_posiciones_anteriores.clear()
	var formato_nuevo := datos.has("inventario_global")
	var obtenidas: Variant = datos.get("inventario_global", datos.get("recogidas", []))
	# Migrar las partidas anteriores conservando lo recogido y las palabras resueltas.
	if not formato_nuevo:
		for indice in range(inicio_palabra(ronda)):
			inventario_global.append(indice)
	if obtenidas is Array:
		for indice in obtenidas:
			if not indice is int:
				continue
			var global_id: int = indice if formato_nuevo else inicio_palabra(ronda) + indice
			var limite: int = fichas_datos.size() if formato_nuevo else inicio_palabra(ronda) + letras.size()
			if indice >= 0 and global_id < limite and not global_id in inventario_global:
				inventario_global.append(global_id)
	# Esperar a que Godot registre las colisiones del mapa.
	await get_tree().physics_frame
	await get_tree().physics_frame
	colocar_letras()
	_actualizar_recoleccion()
	if recogidas.size() == letras.size():
		var seleccion: Variant = datos.get("orden", [])
		if seleccion is Array:
			for indice in seleccion:
				if indice is int and indice >= 0 and indice < letras.size() and not indice in orden:
					orden.append(indice)
		actualizar_palabra()
		if datos.get("completado", false) and orden.size() == letras.size():
			comprobar_palabra()
	var completadas := ronda + (1 if completado else 0)
	var claridad := 0.2325 + 0.025 * completadas
	$CanvasModulate.color = Color(claridad, claridad, claridad)
	jugador.get_node("PointLight2D").texture_scale = 1.0 + 0.04 * completadas
	_restaurando = false
	if ronda == PALABRAS.size() - 1 and completado:
		puerta_regreso.abrir_instantaneamente()
		panel_palabra.hide()
		jugador.set_physics_process(true)
		_indicar_salida()
	if not datos.is_empty() and not formato_nuevo:
		guardar_progreso()

func inicio_palabra(numero: int) -> int:
	var inicio := 0
	for anterior in range(numero):
		inicio += PALABRAS[anterior]["letras"].size()
	return inicio

func _process(_delta: float) -> void:
	if not puerta_regreso.abierta or cinematica_activa or panel_palabra.visible:
		return
	if puerta_regreso.cerca:
		estado.text = "E · Volver al pueblo"
	else:
		var diferencia: Vector2 = puerta_regreso.global_position - jugador.global_position
		var rumbo := "→" if diferencia.x > 0 else "←"
		if absf(diferencia.y) > absf(diferencia.x):
			rumbo = "↓" if diferencia.y > 0 else "↑"
		estado.text = "Salida %s · Palabras 3/3" % rumbo

func guardar_progreso() -> void:
	if _restaurando:
		return
	Partida.guardar_nivel("laberinto", {
		"ronda": ronda, "recogidas": recogidas.duplicate(), "orden": orden.duplicate(),
		"completado": completado, "posiciones": _posiciones.duplicate(), "ubicacion": jugador.position,
		"inventario_global": inventario_global.duplicate(),
		"salida_abierta": puerta_regreso.abierta,
	})

func estilo() -> StyleBoxFlat:
	var caja := StyleBoxFlat.new()
	caja.bg_color = Color("342037")
	caja.border_color = Color("e8b66d")
	caja.set_border_width_all(3)
	caja.content_margin_left = 20
	caja.content_margin_right = 20
	caja.content_margin_top = 14
	caja.content_margin_bottom = 14
	return caja

func crear_interfaz() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 5
	add_child(capa)
	hud = PanelContainer.new()
	hud.position = Vector2(12, 12)
	hud.custom_minimum_size.x = 300
	hud.size.x = 300
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var marco_hud := estilo()
	marco_hud.bg_color = Color(0.2, 0.12, 0.22, 0.8)
	marco_hud.set_border_width_all(1)
	marco_hud.content_margin_left = 10
	marco_hud.content_margin_right = 10
	marco_hud.content_margin_top = 6
	marco_hud.content_margin_bottom = 6
	hud.add_theme_stylebox_override("panel", marco_hud)
	capa.add_child(hud)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 2)
	columna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(columna)
	pista = Label.new()
	pista.add_theme_font_size_override("font_size", 14)
	pista.add_theme_color_override("font_color", Color("ebc98b"))
	pista.clip_text = true
	pista.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	columna.add_child(pista)
	estado = Label.new()
	estado.add_theme_font_size_override("font_size", 15)
	estado.clip_text = true
	estado.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	estado.text = "Agua 0/4 · Águila 0/5 · Café 0/6"
	columna.add_child(estado)
	get_viewport().size_changed.connect(func() -> void: _colocar_hud.call_deferred())
	hud.resized.connect(func() -> void: _colocar_hud.call_deferred())
	_colocar_hud.call_deferred()

	panel_palabra = Control.new()
	capa.add_child(panel_palabra)
	panel_palabra.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sombra := ColorRect.new()
	panel_palabra.add_child(sombra)
	sombra.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sombra.color = Color(0.06, 0.02, 0.09, 0.85)
	var centro := CenterContainer.new()
	panel_palabra.add_child(centro)
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var caja := PanelContainer.new()
	caja.add_theme_stylebox_override("panel", estilo())
	centro.add_child(caja)
	var contenido := VBoxContainer.new()
	contenido.add_theme_constant_override("separation", 16)
	caja.add_child(contenido)
	pregunta = Label.new()
	pregunta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pregunta.add_theme_font_size_override("font_size", 28)
	contenido.add_child(pregunta)
	casillas = Label.new()
	casillas.text = "_   _   _   _"
	casillas.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	casillas.add_theme_font_size_override("font_size", 40)
	contenido.add_child(casillas)
	fila = HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 12)
	contenido.add_child(fila)
	mensaje = Label.new()
	mensaje.text = "Pulsa las letras en el orden correcto."
	mensaje.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	contenido.add_child(mensaje)
	deshacer = Button.new()
	deshacer.text = "Deshacer última letra"
	deshacer.pressed.connect(quitar_letra)
	contenido.add_child(deshacer)
	comprobar = Button.new()
	comprobar.text = "Comprobar palabra"
	comprobar.disabled = true
	comprobar.pressed.connect(comprobar_palabra)
	contenido.add_child(comprobar)
	volver_menu = Button.new()
	volver_menu.text = "Volver al menú"
	volver_menu.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://escenas/menu_principal.tscn"))
	contenido.add_child(volver_menu)
	panel_palabra.hide()

func _colocar_hud() -> void:
	# Mantener la esquina libre de cruces con la barra de oscuridad.
	hud.position = Vector2(12, 12)
	var barra: Control = get_node_or_null("BarraOscuridad/Marco")
	if barra != null and barra.get_global_rect().grow(8).intersects(hud.get_global_rect()):
		hud.position.y = barra.get_global_rect().end.y + 8

func actualizar_reto() -> void:
	letras = PALABRAS[ronda]["letras"]
	recogidas.clear()
	orden.clear()
	completado = false
	pista.text = "Recoge letras en cualquier orden"
	pregunta.text = "Forma %s en hñähñu" % PALABRAS[ronda]["significado"]
	estado.text = "Letras de %s: 0/%d" % [PALABRAS[ronda]["significado"].to_lower(), letras.size()]
	mensaje.text = "Pulsa las letras en el orden correcto."
	for boton in botones:
		fila.remove_child(boton)
		boton.queue_free()
	botones.clear()
	for indice in range(letras.size()):
		var boton := Button.new()
		boton.text = letras[indice]
		boton.custom_minimum_size = Vector2(60, 60)
		boton.add_theme_font_size_override("font_size", 32)
		boton.pressed.connect(elegir_letra.bind(indice))
		fila.add_child(boton)
		botones.append(boton)
	deshacer.disabled = false
	comprobar.text = "Comprobar palabra"
	actualizar_palabra()

func colocar_letras() -> void:
	if _posiciones.size() == fichas_datos.size():
		_crear_fichas(_posiciones)
		return
	# Buscar posiciones conectadas al inicio usando la forma real del jugador.
	# Asi ninguna letra queda dentro de una pared o en un pasillo inaccesible.
	var inicio := jugador.global_position
	var fondo: Sprite2D = $FondoDeMazmorraRocosaConBrotes
	var limites: Rect2 = fondo.global_transform * fondo.get_rect()
	var cola: Array[Vector2i] = [Vector2i.ZERO]
	var distancias := {Vector2i.ZERO: 0}
	var cursor := 0
	while cursor < cola.size() and cola.size() < 8000:
		var celda := cola[cursor]
		cursor += 1
		for paso in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var destino: Vector2i = celda + paso
			if distancias.has(destino):
				continue
			var posicion := inicio + Vector2(destino) * PASO
			if not limites.has_point(posicion):
				continue
			var origen := jugador.global_transform
			origen.origin = inicio + Vector2(celda) * PASO
			if jugador.test_move(origen, Vector2(paso) * PASO):
				continue
			distancias[destino] = int(distancias[celda]) + 1
			cola.append(destino)
	if cola.size() < fichas_datos.size() + 1:
		estado.text = "No hay espacio para colocar las letras. Revisa el inicio."
		push_error("El inicio del laberinto no tiene suficientes posiciones accesibles.")
		return
	var usadas: Array[Vector2] = [inicio]
	var posiciones: Array[Vector2] = []
	posiciones.resize(fichas_datos.size())
	if not _posiciones_anteriores.is_empty():
		for indice in range(_posiciones_anteriores.size()):
			posiciones[inicio_palabra(ronda) + indice] = _posiciones_anteriores[indice]
			usadas.append(_posiciones_anteriores[indice])
	for indice in range(fichas_datos.size()):
		if not _posiciones_anteriores.is_empty() and indice >= inicio_palabra(ronda) and indice < inicio_palabra(ronda) + letras.size():
			continue
		var mejor := inicio
		var mejor_separacion := -1.0
		for celda in cola:
			var candidato := inicio + Vector2(celda) * PASO
			var separacion := INF
			for usada in usadas:
				separacion = minf(separacion, candidato.distance_to(usada))
			if separacion > mejor_separacion:
				mejor = candidato
				mejor_separacion = separacion
		if mejor_separacion < SEPARACION:
			estado.text = "No hay espacio suficiente para separar las letras."
			push_error("No se pueden separar las letras al menos 320 pixeles.")
			return
		usadas.append(mejor)
		posiciones[indice] = mejor
	_posiciones = posiciones.duplicate()
	_crear_fichas(posiciones)
	print("Laberinto: ", fichas_datos.size(), " letras de las tres palabras colocadas desde el inicio.")

func _crear_fichas(posiciones: Array[Vector2]) -> void:
	for indice in range(fichas_datos.size()):
		if indice in inventario_global:
			continue
		var ficha := Area2D.new()
		ficha.set_script(LETRA)
		ficha.indice = indice
		ficha.letra = fichas_datos[indice].letra
		ficha.significado = fichas_datos[indice].significado
		ficha.color = [Color("7fd6d0"), Color("b9db92"), Color("efba86")][fichas_datos[indice].ronda]
		add_child(ficha)
		ficha.global_position = posiciones[indice]
		ficha.recogida.connect(recoger_letra)

func recoger_letra(indice: int) -> void:
	if indice < 0 or indice >= fichas_datos.size() or inventario_global.has(indice):
		return
	inventario_global.append(indice)
	if not _restaurando:
		RespuestaJuego.recoger(fichas_datos[indice].letra, jugador.global_position + Vector2(0, -45))
	_actualizar_recoleccion()
	guardar_progreso()

func _actualizar_recoleccion() -> void:
	recogidas.clear()
	var resumen := PackedStringArray()
	for numero in range(PALABRAS.size()):
		var cantidad := 0
		for local_id in range(PALABRAS[numero]["letras"].size()):
			if inicio_palabra(numero) + local_id in inventario_global:
				cantidad += 1
				if numero == ronda:
					recogidas.append(local_id)
		resumen.append("%s %d/%d" % [PALABRAS[numero]["significado"].capitalize(), cantidad, PALABRAS[numero]["letras"].size()])
	estado.text = " · ".join(resumen)
	if recogidas.size() == letras.size() and not completado and not panel_palabra.visible:
		jugador.set_physics_process(false)
		panel_palabra.show()
		botones[0].grab_focus()

func elegir_letra(indice: int) -> void:
	if completado or orden.has(indice):
		return
	orden.append(indice)
	actualizar_palabra()
	guardar_progreso()

func quitar_letra() -> void:
	if completado or orden.is_empty():
		return
	orden.pop_back()
	actualizar_palabra()
	guardar_progreso()

func actualizar_palabra() -> void:
	var texto := ""
	for indice in orden:
		texto += letras[indice] + "   "
	for espacio in range(letras.size() - orden.size()):
		texto += "_   "
	casillas.text = texto.strip_edges()
	for indice in range(botones.size()):
		botones[indice].disabled = orden.has(indice)
	comprobar.disabled = orden.size() != letras.size()

func comprobar_palabra() -> void:
	if cinematica_activa or _revelacion_programada:
		return
	if completado:
		panel_palabra.hide()
		if ronda + 1 < PALABRAS.size():
			ronda += 1
			actualizar_reto()
			_actualizar_recoleccion()
		jugador.set_physics_process(not panel_palabra.visible)
		guardar_progreso()
		return
	var respuesta := ""
	for indice in orden:
		respuesta += letras[indice]
	if respuesta != PALABRAS[ronda]["palabra"]:
		mensaje.text = "Inténtalo de nuevo. Pista: %s" % PALABRAS[ronda]["palabra"]
		if not _restaurando:
			RespuestaJuego.error(mensaje)
		orden.clear()
		actualizar_palabra()
		botones[0].grab_focus()
		guardar_progreso()
		return
	completado = true
	mensaje.text = "¡Muy bien! %s significa %s." % [respuesta, PALABRAS[ronda]["significado"]]
	if not _restaurando:
		RespuestaJuego.acierto(mensaje)
		Partida.aprender(respuesta.to_lower(), PALABRAS[ronda]["significado"])
	estado.text = "Aprendidas %d/3 · %s" % [ronda + 1, respuesta]
	comprobar.disabled = true
	deshacer.disabled = true
	var luz: PointLight2D = jugador.get_node("PointLight2D")
	var ambiente: CanvasModulate = $CanvasModulate
	var transicion := create_tween().set_parallel(true)
	var claridad := 0.2325 + 0.025 * (ronda + 1)
	transicion.tween_property(ambiente, "color", Color(claridad, claridad, claridad), 1.0)
	transicion.tween_property(luz, "texture_scale", 1.0 + 0.04 * (ronda + 1), 1.0)
	comprobar.text = "Siguiente palabra" if ronda + 1 < PALABRAS.size() else "Seguir explorando"
	if ronda + 1 == PALABRAS.size():
		mensaje.text += " ¡La puerta del centro se está desbloqueando!"
		ProgresoOscuridad.registrar_nivel_completado(&"laberinto")
		if not _restaurando:
			_revelacion_programada = true
			volver_menu.disabled = true
			_revelar_salida.call_deferred()
	comprobar.disabled = _revelacion_programada
	comprobar.grab_focus()
	guardar_progreso()

func _indicar_salida() -> void:
	pista.text = "Salida abierta · E para volver"
	estado.text = "Palabras aprendidas: 3/3"

func _revelar_salida() -> void:
	_revelacion_programada = false
	cinematica_activa = true
	jugador.set_physics_process(false)
	jugador.velocity = Vector2.ZERO
	jugador.get_node("AnimationPlayer").play("idle")
	var volver: Button = jugador.get_node("CanvasLayer/Control/Button")
	volver.disabled = true
	await get_tree().create_timer(0.7).timeout
	panel_palabra.hide()
	hud.hide()
	volver.hide()
	estado.text = "Las palabras devolvieron la luz a la puerta del centro…"
	var camara_jugador: Camera2D = jugador.get_node("Camera2D")
	var origen := camara_jugador.get_screen_center_position()
	var zoom_original := camara_jugador.zoom
	var camara := Camera2D.new()
	add_child(camara)
	camara.global_position = origen
	camara.zoom = zoom_original
	camara.make_current()
	var enfoque := create_tween().set_parallel(true)
	enfoque.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	enfoque.tween_property(camara, "global_position", puerta_regreso.global_position + Vector2(0, -25), 1.25)
	enfoque.tween_property(camara, "zoom", zoom_original * 1.65, 1.25)
	await enfoque.finished
	salida_enfocada.emit()
	RespuestaJuego.acierto()
	await puerta_regreso.abrir_animada()
	await get_tree().create_timer(0.8).timeout
	var regreso := create_tween().set_parallel(true)
	regreso.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	regreso.tween_property(camara, "global_position", origen, 1.1)
	regreso.tween_property(camara, "zoom", zoom_original, 1.1)
	await regreso.finished
	camara_jugador.make_current()
	camara.queue_free()
	cinematica_activa = false
	puerta_regreso.permite_entrada = true
	volver.disabled = false
	volver.show()
	hud.show()
	volver_menu.disabled = false
	jugador.set_physics_process(true)
	_indicar_salida()
	guardar_progreso()
	salida_mostrada.emit()
