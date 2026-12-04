extends Node

signal exploracion_reanudada
signal menu_solicitado
signal palabra_aprendida(id: String)

@export var vocabulario: Script = preload("res://escenas/vocabulario_pueblo.gd")
const CONTENIDO = "Interfaz/Pantalla/Centro/Panel/Margen/Contenido/"

var recogidas: Dictionary = {}
var resueltas: Array[String] = []
var minijuego_abierto: bool = false
var _pendientes: Array[String] = []
var _actual: Dictionary = {}
var _ultimo_aviso: int = -10000
var _duracion_aviso: float = 0.0
var sonido_letra: AudioStreamPlayer
var sonido_acierto: AudioStreamPlayer

@onready var entrada: LineEdit = get_node(CONTENIDO + "Entrada")
@onready var mensaje: Label = get_node(CONTENIDO + "Mensaje")
@onready var comprobar: Button = get_node(CONTENIDO + "Comprobar")
@onready var deshacer: Button = get_node(CONTENIDO + "Deshacer")
@onready var continuar: Button = get_node(CONTENIDO + "Continuar")
@onready var banco: HBoxContainer = get_node(CONTENIDO + "Banco")


func _ready() -> void:
	sonido_acierto = preload("res://interfaz/sonido_acierto.gd").new()
	add_child(sonido_acierto)
	sonido_letra = AudioStreamPlayer.new()
	sonido_letra.name = "SonidoLetra"
	sonido_letra.stream = preload("res://assets/audio/efecto_recoger_letra.wav")
	sonido_letra.volume_db = -6.0
	sonido_letra.max_polyphony = 4
	# La última letra abre un reto pausado; el efecto debe terminar de sonar.
	sonido_letra.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(sonido_letra)
	sonido_letra.bus = &"Efectos" if AudioServer.get_bus_index("Efectos") >= 0 else &"Master"
	for letra in get_tree().get_nodes_in_group("letras_pueblo"):
		if get_parent().is_ancestor_of(letra):
			letra.recogida.connect(_al_recoger)
	entrada.text_changed.connect(_actualizar_entrada)
	entrada.text_submitted.connect(func(_texto: String): _comprobar())
	comprobar.pressed.connect(_comprobar)
	deshacer.pressed.connect(_deshacer)
	continuar.pressed.connect(_seguir)
	get_node(CONTENIDO + "Menu").pressed.connect(_volver_menu)
	_actualizar_hud()


func _process(delta: float) -> void:
	if _duracion_aviso > 0.0:
		_duracion_aviso -= delta
		if _duracion_aviso <= 0.0:
			$Notificaciones/Aviso.hide()


func _unhandled_input(evento: InputEvent) -> void:
	if minijuego_abierto and evento.is_action_pressed("ui_cancel"):
		mensaje.text = "Completa la palabra para seguir, o vuelve al menú."
		get_viewport().set_input_as_handled()


func _al_recoger(letra: Area2D, cuerpo: Node2D) -> void:
	if cuerpo != get_parent().get_node("Player") or not get_parent().puede_aprender():
		return
	if recogidas.has(letra.clave()):
		return
	recogidas[letra.clave()] = true
	letra.marcar_recogida()
	sonido_letra.play()
	_actualizar_hud()
	if palabra_reunida(letra.palabra_id) and not letra.palabra_id in resueltas:
		if not letra.palabra_id in _pendientes:
			_pendientes.append(letra.palabra_id)
		call_deferred("_abrir_siguiente")


func palabra_reunida(id: String) -> bool:
	var datos: Dictionary = vocabulario.buscar(id)
	if datos.is_empty():
		return false
	for indice in datos.letras.size():
		if not recogidas.has(id + "_" + str(indice)):
			return false
	return true


func todas_completadas() -> bool:
	return resueltas.size() == vocabulario.PALABRAS.size()


func _cantidad_recogida(datos: Dictionary) -> int:
	var cantidad := 0
	for indice in datos.letras.size():
		if recogidas.has(str(datos.id) + "_" + str(indice)):
			cantidad += 1
	return cantidad


func _actualizar_hud() -> void:
	var textos := PackedStringArray()
	for datos: Dictionary in vocabulario.PALABRAS:
		var avance := "lista" if datos.id in resueltas else str(_cantidad_recogida(datos)) + "/" + str(datos.letras.size())
		textos.append(str(datos.significado).capitalize() + " " + avance)
	var hud = get_parent().get_node("HUDPueblo/Marco/Margen/Contenido")
	hud.get_node("Letras").text = "  ·  ".join(textos)
	hud.get_node("Palabras").text = "Palabras aprendidas  " + str(resueltas.size()) + "/" + str(vocabulario.PALABRAS.size())
	if todas_completadas():
		hud.get_node("Objetivo").text = "¡Ya aprendiste las tres! Recupera la gema."


func _abrir_siguiente() -> void:
	if minijuego_abierto or get_tree().paused or not get_parent().puede_aprender():
		return
	while not _pendientes.is_empty():
		var id: String = _pendientes.pop_front()
		if id in resueltas:
			continue
		_actual = vocabulario.buscar(id)
		break
	if _actual.is_empty() or _actual.id in resueltas:
		return
	get_node(CONTENIDO + "Titulo").text = "Forma " + str(_actual.significado).to_upper() + " en hñähñu"
	for boton in banco.get_children():
		banco.remove_child(boton)
		boton.queue_free()
	var letras: Array = _actual.letras.duplicate()
	letras.shuffle()
	for letra in letras:
		var boton := Button.new()
		boton.text = str(letra).to_upper()
		boton.custom_minimum_size = Vector2(58, 54)
		boton.add_theme_font_size_override("font_size", 28)
		boton.pressed.connect(_anadir_letra.bind(str(letra)))
		banco.add_child(boton)
	entrada.text = ""
	entrada.editable = true
	comprobar.show()
	deshacer.show()
	continuar.hide()
	mensaje.modulate = Color.WHITE
	mensaje.text = "Ya reuniste todas las letras. ¡Ahora forma la palabra!"
	_actualizar_entrada()
	minijuego_abierto = true
	$Notificaciones/Aviso.hide()
	$Interfaz.show()
	get_tree().paused = true
	entrada.grab_focus()


func _anadir_letra(letra: String) -> void:
	entrada.text += letra
	entrada.caret_column = entrada.text.length()
	_actualizar_entrada()
	entrada.grab_focus()


func _actualizar_entrada(_texto: String = "") -> void:
	if _actual.is_empty():
		return
	var texto: String = vocabulario.normalizar(entrada.text)
	var ranuras := PackedStringArray()
	for i in _actual.letras.size():
		ranuras.append(texto.substr(i, 1).to_upper() if i < texto.length() else "_")
	get_node(CONTENIDO + "Ranuras").text = "   ".join(ranuras)
	var usadas: Dictionary = {}
	for boton in banco.get_children():
		var letra: String = boton.text.to_lower()
		var consumidas: int = usadas.get(letra, 0)
		boton.disabled = not entrada.editable or consumidas < texto.count(letra)
		usadas[letra] = consumidas + 1
	deshacer.disabled = entrada.text.is_empty()


func _deshacer() -> void:
	var cantidad := 2 if entrada.text.ends_with("\u0331") else 1
	entrada.text = entrada.text.left(maxi(0, entrada.text.length() - cantidad))
	_actualizar_entrada()
	entrada.grab_focus()


func _comprobar() -> void:
	if not minijuego_abierto or _actual.id in resueltas:
		return
	# Las marcas se respetan al comprobar el significado. ENXE acepta su forma basica.
	var respuesta := entrada.text.strip_edges().to_lower()
	if respuesta != _actual.respuesta and respuesta != _actual.referencia:
		mensaje.modulate = Color(1.0, 0.85, 0.84)
		mensaje.text = "Aún no. Pista: " + str(_actual.pista)
		entrada.grab_focus()
		return
	resueltas.append(str(_actual.id))
	sonido_acierto.play()
	ProgresoOscuridad.registrar_palabra(str(_actual.referencia), str(_actual.significado))
	entrada.editable = false
	_actualizar_entrada()
	comprobar.hide()
	deshacer.hide()
	continuar.show()
	mensaje.modulate = Color(0.83, 1.0, 0.78)
	mensaje.text = "¡Perfecto! " + str(_actual.respuesta).to_upper() + " significa «" + str(_actual.significado) + "».\n" + str(_actual.ejemplo)
	if _actual.referencia != _actual.respuesta:
		mensaje.text += "\nEscritura de referencia: " + str(_actual.referencia)
	_actualizar_hud()
	palabra_aprendida.emit(str(_actual.id))
	continuar.grab_focus()


func _seguir() -> void:
	if not minijuego_abierto or not _actual.id in resueltas:
		return
	cerrar()
	exploracion_reanudada.emit()
	call_deferred("_abrir_siguiente")


func cerrar() -> void:
	minijuego_abierto = false
	$Interfaz.hide()
	$Notificaciones/Aviso.hide()
	get_tree().paused = false
	_actual = {}
	Input.action_release("ui_accept")
	Input.action_release("ui_up")
	get_parent().get_node("Player").velocity.x = 0.0


func _volver_menu() -> void:
	cerrar()
	menu_solicitado.emit()


func avisar_meta() -> void:
	if Time.get_ticks_msec() - _ultimo_aviso < 2500:
		return
	_ultimo_aviso = Time.get_ticks_msec()
	var pista := ""
	for datos: Dictionary in vocabulario.PALABRAS:
		for i in datos.orden.size():
			var indice: int = datos.orden[i]
			if not recogidas.has(str(datos.id) + "_" + str(indice)):
				pista = "Busca una letra de " + str(datos.significado).to_upper() + " en " + str(datos.zonas[i]) + "."
				break
		if not pista.is_empty():
			break
	$Notificaciones/Aviso/Texto.text = "¡Aún falta completar las palabras!\nAprendidas " + str(resueltas.size()) + "/3. Reúne las letras y resuelve sus retos.\n" + pista
	$Notificaciones/Aviso.show()
	_duracion_aviso = 7.0


func guardar_estado() -> Dictionary:
	return {"letras": recogidas.keys(), "resueltas": resueltas.duplicate()}


func cargar_estado(datos: Dictionary) -> void:
	recogidas.clear()
	resueltas.clear()
	_pendientes.clear()
	var claves: Array = datos.get("letras", [])
	for letra in get_tree().get_nodes_in_group("letras_pueblo"):
		if get_parent().is_ancestor_of(letra):
			var obtenida: bool = letra.clave() in claves
			letra.aplicar_recogida(obtenida)
			if obtenida:
				recogidas[letra.clave()] = true
	for palabra: Dictionary in vocabulario.PALABRAS:
		if palabra_reunida(str(palabra.id)):
			if palabra.id in datos.get("resueltas", []):
				resueltas.append(str(palabra.id))
			else:
				_pendientes.append(str(palabra.id))
	_actualizar_hud()
	call_deferred("_abrir_siguiente")
