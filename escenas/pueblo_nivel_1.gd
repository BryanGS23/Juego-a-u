extends Node2D
## Escena de exploración del pueblo central.

const PuertaInteractiva = preload("res://escenas/puerta_interactiva.gd")
const CONTENIDO = "DialogoViaje/Confirmacion/Centro/Panel/Margen/Contenido/"
const META_POSICION_REGRESO: StringName = &"pueblo_central_posicion_regreso"

@onready var _jugador: CharacterBody2D = $Player
@onready var _puertas: Node2D = $Puertas
@onready var _indicador: Label = $DialogoViaje/Indicador
@onready var _dialogo: Control = $DialogoViaje/Confirmacion
@onready var _mensaje: Label = get_node(CONTENIDO + "Mensaje")
@onready var _entrar: Button = get_node(CONTENIDO + "Opciones/Entrar")
@onready var _cancelar: Button = get_node(CONTENIDO + "Opciones/Cancelar")

var _puerta_elegida: PuertaInteractiva
var _esperando_soltar_enter: bool = false
var _viajando: bool = false


func _ready() -> void:
	var arbol := get_tree()
	if arbol.has_meta(META_POSICION_REGRESO):
		_jugador.position = arbol.get_meta(META_POSICION_REGRESO)
		arbol.remove_meta(META_POSICION_REGRESO)
	_entrar.pressed.connect(_confirmar_viaje)
	_cancelar.pressed.connect(_cerrar_dialogo)
	_indicador.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	get_viewport().size_changed.connect(_colocar_indicador)
	_colocar_indicador.call_deferred()


func _colocar_indicador() -> void:
	var ancho := minf(640.0, get_viewport().get_visible_rect().size.x - 32.0)
	_indicador.offset_left = -ancho / 2.0
	_indicador.offset_right = ancho / 2.0
	_indicador.offset_top = -166.0
	_indicador.offset_bottom = -66.0


func _physics_process(_delta: float) -> void:
	if not _dialogo.visible and not _viajando:
		_actualizar_indicador()


func _input(evento: InputEvent) -> void:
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

	if not _viajando and evento.is_action_pressed("interactuar"):
		_actualizar_indicador()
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

	_indicador.visible = _puerta_elegida != null
	if _puerta_elegida != null:
		var id := _puerta_elegida.identificador
		if id == &"roca_del_alba":
			id = &"pueblo_nivel_2"
		var estado := "Completado · puedes repetir" if ProgresoOscuridad.nivel_completado(id) else "Pendiente"
		_indicador.text = _puerta_elegida.nombre_destino + " · " + estado + "\n" + _puerta_elegida.mensaje_interaccion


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
	var identificador := _puerta_elegida.identificador
	var arbol := get_tree()
	var posicion_regreso := _jugador.position
	var resultado := get_tree().change_scene_to_packed(_puerta_elegida.escena_destino)
	if resultado == OK:
		arbol.set_meta(META_POSICION_REGRESO, posicion_regreso)
	else:
		_viajando = false
		_cerrar_dialogo()
		push_error("No se pudo viajar desde la puerta %s: %s" % [identificador, error_string(resultado)])
