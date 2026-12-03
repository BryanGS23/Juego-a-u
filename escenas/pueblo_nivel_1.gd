extends Node2D
## Escena de exploración del pueblo central.

const PuertaInteractiva = preload("res://escenas/puerta_interactiva.gd")
const CONTENIDO = "DialogoViaje/Confirmacion/Centro/Panel/Margen/Contenido/"

@onready var _jugador: CharacterBody2D = $Player
@onready var _puertas: Node2D = $Puertas
@onready var _indicador: Label = $DialogoViaje/Indicador
@onready var _dialogo: Control = $DialogoViaje/Confirmacion
@onready var _mensaje: Label = get_node(CONTENIDO + "Mensaje")
@onready var _entrar: Button = get_node(CONTENIDO + "Opciones/Entrar")
@onready var _cancelar: Button = get_node(CONTENIDO + "Opciones/Cancelar")
@onready var _vecina = $Vecina

var _puerta_elegida: PuertaInteractiva
var _esperando_soltar_enter: bool = false
var _viajando: bool = false


func _ready() -> void:
	_entrar.pressed.connect(_confirmar_viaje)
	_cancelar.pressed.connect(_cerrar_dialogo)
	var guardado := Partida.estado_nivel("pueblo_central")
	var posicion: Variant = guardado.get("posicion", _jugador.position)
	if posicion is Vector2 and posicion.is_finite():
		_jugador.position = Vector2(
			clampf(posicion.x, _jugador.limites_horizontales.x, _jugador.limites_horizontales.y),
			clampf(posicion.y, _jugador.limites_verticales.x, _jugador.limites_verticales.y)
		)


func _physics_process(_delta: float) -> void:
	if _vecina.hablando:
		_indicador.hide()
		return
	if not _dialogo.visible and not _viajando and not _vecina.hablando:
		_actualizar_indicador()


func _input(evento: InputEvent) -> void:
	if _vecina.hablando:
		_vecina.atender_entrada(evento)
		return
	if _dialogo.visible:
		if _esperando_soltar_enter and evento.is_action_released("interactuar"):
			_esperando_soltar_enter = false
			get_viewport().set_input_as_handled()
		elif evento.is_action("interactuar") and (_esperando_soltar_enter or evento.is_echo()):
			get_viewport().set_input_as_handled()
		elif evento.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			_cerrar_dialogo()
		return

	if not _viajando and evento.is_action_pressed("ui_cancel"):
		Partida.guardar_nivel("pueblo_central", {"posicion": _jugador.position})
		get_viewport().set_input_as_handled()
		get_tree().change_scene_to_file("res://escenas/menu_principal.tscn")
		return
	if not _viajando and evento.is_action_pressed("interactuar"):
		_actualizar_indicador()
		if _vecina.disponible() and _indicador.text == "E · Hablar con Rosa":
			get_viewport().set_input_as_handled()
			_indicador.hide()
			_vecina.abrir_conversacion()
			return
		if _puerta_elegida != null:
			get_viewport().set_input_as_handled()
			_abrir_dialogo()


func _actualizar_indicador() -> void:
	_puerta_elegida = null
	var distancia_minima := INF
	for nodo in _puertas.get_children():
		var puerta := nodo as PuertaInteractiva
		if puerta == null or not puerta.disponible_para(_jugador):
			continue
		var distancia := _jugador.global_position.distance_squared_to(puerta.global_position)
		if distancia < distancia_minima:
			distancia_minima = distancia
			_puerta_elegida = puerta
	if _vecina.disponible() and _jugador.global_position.distance_squared_to(_vecina.global_position) < distancia_minima:
		_puerta_elegida = null
		_indicador.text = "E · Hablar con Rosa"
		_indicador.show()
		return

	_indicador.visible = _puerta_elegida != null
	if _puerta_elegida != null:
		_indicador.text = _puerta_elegida.mensaje_interaccion


func _abrir_dialogo() -> void:
	_esperando_soltar_enter = true
	_jugador.velocity = Vector2.ZERO
	_jugador.set_physics_process(false)
	_jugador.reproducir_animacion("idle")
	_indicador.hide()
	_mensaje.text = _puerta_elegida.texto_confirmacion()
	_dialogo.show()
	_entrar.grab_focus()


func _cerrar_dialogo() -> void:
	_dialogo.hide()
	_esperando_soltar_enter = false
	_jugador.set_physics_process(true)
	_actualizar_indicador()


func _confirmar_viaje() -> void:
	if _viajando or not _dialogo.visible:
		return
	if not is_instance_valid(_puerta_elegida) or not _puerta_elegida.disponible_para(_jugador):
		_cerrar_dialogo()
		return

	_viajando = true
	Partida.guardar_nivel("pueblo_central", {"posicion": _jugador.position})
	var identificador := _puerta_elegida.identificador
	var resultado := get_tree().change_scene_to_packed(_puerta_elegida.escena_destino)
	if resultado != OK:
		_viajando = false
		_cerrar_dialogo()
		push_error("No se pudo viajar desde la puerta %s: %s" % [identificador, error_string(resultado)])
