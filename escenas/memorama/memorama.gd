extends Control

const CatalogoMemorama = preload("res://escenas/memorama/datos/catalogo_memorama.gd")
const TablillaMemorama = preload("res://escenas/memorama/tablilla_memorama.gd")
const ESCENA_TABLILLA = preload("res://escenas/memorama/tablilla_memorama.tscn")
const PUEBLO_CENTRAL = "res://escenas/pueblo_nivel_1.tscn"
const CONTENIDO_VICTORIA = "Pantalla/Centro/Panel/Margen/Contenido/"
const PAUSA_VICTORIA: float = 0.9

@export var catalogo: CatalogoMemorama
@export_range(0.1, 5.0, 0.05, "suffix:s") var espera_error: float = 1.0
@export_range(0.5, 5.0, 0.1, "suffix:s") var duracion_mensaje: float = 2.3

var parejas_encontradas: int = 0
var intentos: int = 0
var _primera: TablillaMemorama
var _procesando_seleccion: bool = false
var _cambiando_escena: bool = false
var _victoria: bool = false

@onready var _tablero: GridContainer = %Tablero
@onready var _parejas: Label = %Parejas
@onready var _intentos: Label = %Intentos
@onready var _mensaje: Label = %Mensaje
@onready var _espera: Timer = $EsperaError
@onready var _espera_mensaje: Timer = $EsperaMensaje
@onready var _panel_victoria: CanvasLayer = $VictoriaMemorama
@onready var _continuar: Button = _panel_victoria.get_node(CONTENIDO_VICTORIA + "Botones/Continuar")
@onready var _volver_a_jugar: Button = _panel_victoria.get_node(CONTENIDO_VICTORIA + "Botones/Reintentar")


func _ready() -> void:
	%Reiniciar.pressed.connect(_cambiar_escena.bind(scene_file_path))
	%Volver.pressed.connect(_cambiar_escena.bind(PUEBLO_CENTRAL))
	_continuar.pressed.connect(_cambiar_escena.bind(PUEBLO_CENTRAL))
	_volver_a_jugar.pressed.connect(_cambiar_escena.bind(scene_file_path))
	_espera_mensaje.timeout.connect(_mensaje.set_text.bind(""))
	_crear_tablillas()
	_restaurar_partida()
	_actualizar_contadores()
	if parejas_encontradas == catalogo.entradas.size():
		_completar_memorama()

func _restaurar_partida() -> void:
	var datos := Partida.estado_nivel("memorama")
	var parejas: Variant = datos.get("parejas", [])
	if not parejas is Array:
		return
	var ids: Array[StringName] = []
	for entrada in catalogo.entradas:
		if str(entrada.identificador) in parejas:
			ids.append(entrada.identificador)
	for tablilla in _tablero.get_children():
		if tablilla.entrada.identificador in ids:
			tablilla.restaurar_emparejada()
	parejas_encontradas = ids.size()
	intentos = maxi(parejas_encontradas, int(datos.get("intentos", 0)))

func _guardar_partida() -> void:
	var parejas: Array[String] = []
	for tablilla in _tablero.get_children():
		var id := str(tablilla.entrada.identificador)
		if tablilla.estado == TablillaMemorama.Estado.EMPAREJADA and not id in parejas:
			parejas.append(id)
	Partida.guardar_nivel("memorama", {"parejas": parejas, "intentos": intentos})


func _crear_tablillas() -> void:
	var tablillas: Array[TablillaMemorama] = []
	for entrada in catalogo.entradas:
		for cara in [TablillaMemorama.Cara.IMAGEN, TablillaMemorama.Cara.PALABRA]:
			var tablilla := ESCENA_TABLILLA.instantiate() as TablillaMemorama
			tablilla.configurar(entrada, cara, catalogo.tablilla_vacia)
			tablilla.custom_minimum_size = Vector2(104, 104)
			tablilla.seleccionada.connect(_al_seleccionar)
			tablillas.append(tablilla)

	tablillas.shuffle()
	for tablilla in tablillas:
		_tablero.add_child(tablilla)


func _al_seleccionar(tablilla: TablillaMemorama) -> void:
	if _procesando_seleccion or _cambiando_escena or _victoria or tablilla.estado != TablillaMemorama.Estado.OCULTA:
		return

	_procesando_seleccion = true
	if _primera == null:
		_primera = tablilla
		await tablilla.revelar()
	else:
		intentos += 1
		_actualizar_contadores()
		await tablilla.revelar()
		await _comparar(_primera, tablilla)
		_primera = null
	_procesando_seleccion = false


func _comparar(primera: TablillaMemorama, segunda: TablillaMemorama) -> void:
	if primera.entrada.identificador == segunda.entrada.identificador and primera.cara != segunda.cara:
		primera.marcar_emparejada()
		segunda.marcar_emparejada()
		parejas_encontradas += 1
		_actualizar_contadores()
		_mostrar_mensaje("¡Correcto! %s — %s" % [primera.entrada.nombre_espanol, primera.entrada.palabra_hnahnu])
		RespuestaJuego.acierto(_mensaje)
		Partida.aprender(primera.entrada.palabra_hnahnu, primera.entrada.nombre_espanol)
		_guardar_partida()
		if parejas_encontradas == catalogo.entradas.size():
			_completar_memorama()
		return

	_mostrar_mensaje("Inténtalo nuevamente")
	RespuestaJuego.error(_mensaje)
	_guardar_partida()
	_espera.start(espera_error)
	await _espera.timeout
	# Ambas cartas usan la misma duración y empiezan el giro en el mismo fotograma.
	primera.ocultar()
	await segunda.ocultar()


func _actualizar_contadores() -> void:
	_parejas.text = "Parejas encontradas: %d/%d" % [parejas_encontradas, catalogo.entradas.size()]
	_intentos.text = "Intentos: %d" % intentos


func _mostrar_mensaje(texto: String) -> void:
	_mensaje.text = texto
	_espera_mensaje.start(duracion_mensaje)


func _completar_memorama() -> void:
	if _victoria:
		return
	_victoria = true
	%Reiniciar.disabled = true
	%Volver.disabled = true
	ProgresoOscuridad.registrar_nivel_completado(&"memorama")
	# Dejar visible la última pareja antes de abrir el panel.
	var entrada := create_tween()
	entrada.tween_interval(PAUSA_VICTORIA)
	entrada.tween_callback(_mostrar_victoria)


func _mostrar_victoria() -> void:
	var mensaje: Label = _panel_victoria.get_node(CONTENIDO_VICTORIA + "Mensaje")
	mensaje.text = "Encontraste todas las parejas.\nIntentos: %d" % intentos
	_panel_victoria.mostrar()
	_continuar.grab_focus()


func _cambiar_escena(ruta: String) -> void:
	if _cambiando_escena:
		return
	_cambiando_escena = true
	if ruta == scene_file_path:
		Partida.reiniciar_nivel("memorama")
	var resultado := get_tree().change_scene_to_file(ruta)
	if resultado != OK:
		_cambiando_escena = false
		push_error("No se pudo abrir %s: %s" % [ruta, error_string(resultado)])
