extends Node2D

const VOCABULARIO = preload("res://escenas/vocabulario_vecina.gd")
const RADIO_CHARLA := 125.0

@onready var jugador: CharacterBody2D = get_parent().get_node("Player")
@onready var sprite: Sprite2D = $Sprite2D
@onready var saludo: Label = $Saludo

var hablando := false
var origen: Vector2
var tiempo := 0.0
var tiempo_pasos := 0.0
var escritura := 0.0
var tema := -1
var pagina := 0
var leccion: Array[Dictionary] = []
var interfaz: Control
var titulo: Label
var texto: Label
var palabra: Label
var significado: Label
var progreso: Label
var imagen: TextureRect
var temas: GridContainer
var opciones: HBoxContainer
var anterior: Button
var siguiente: Button
var tarjeta: HBoxContainer
var otro_lugar: Button

func _ready() -> void:
	origen = position
	crear_interfaz()

func disponible() -> bool:
	return not hablando and jugador.is_physics_processing() and global_position.distance_to(jugador.global_position) <= RADIO_CHARLA

func _process(delta: float) -> void:
	if hablando:
		sprite.frame = 0
		escritura += delta * 42.0
		texto.visible_characters = int(escritura)
		saludo.hide()
		return
	var cerca := global_position.distance_to(jugador.global_position) < 150.0
	if cerca:
		sprite.frame = 0
		tiempo_pasos = 0.0
		sprite.flip_h = jugador.global_position.x < global_position.x
		sprite.position.y = -57.0
	else:
		var previo := position.x
		tiempo += delta
		position.x = origen.x + sin(tiempo * 0.3) * 20.0
		sprite.flip_h = position.x < previo
		sprite.position.y = -57.0
		if absf(position.x - previo) > delta * 0.6:
			tiempo_pasos += delta * 2.5
			sprite.frame = int(tiempo_pasos) % 4
		else:
			tiempo_pasos = 0.0
			sprite.frame = 0
	saludo.visible = disponible() and not get_parent().get_node("DialogoViaje/Confirmacion").visible

func abrir_conversacion() -> void:
	if not disponible():
		return
	hablando = true
	jugador.velocity = Vector2.ZERO
	jugador.set_physics_process(false)
	jugador.reproducir_animacion("idle")
	sprite.flip_h = jugador.global_position.x < global_position.x
	interfaz.show()
	mostrar_temas()

func cerrar_conversacion() -> void:
	if not hablando:
		return
	hablando = false
	interfaz.hide()
	jugador.set_physics_process(true)

func atender_entrada(evento: InputEvent) -> void:
	if evento.is_action_pressed("ui_cancel"):
		cerrar_conversacion()
		get_viewport().set_input_as_handled()
	elif evento.is_action_pressed("interactuar") and not evento.is_echo():
		# En los temas, Enter conserva la navegación normal de los botones.
		if tema >= 0:
			avanzar()
			get_viewport().set_input_as_handled()

func decir(frase: String) -> void:
	texto.text = frase
	escritura = 0.0
	texto.visible_characters = 0

func mostrar_temas() -> void:
	tema = -1
	leccion.clear()
	titulo.text = "ROSA · Vecina del pueblo"
	decir("¡Hola, qué gusto verte! Siéntate un momento conmigo. Podemos aprender unas palabras y pensar cómo las usamos al hablar de nuestra vida diaria. ¿Con qué grupo te gustaría empezar?")
	palabra.text = ""
	significado.text = ""
	imagen.hide()
	tarjeta.hide()
	otro_lugar.hide()
	progreso.text = "Elige un grupo de palabras. Aprendemos sin prisa."
	temas.show()
	opciones.hide()
	temas.get_child(0).grab_focus()

func elegir_tema(indice: int) -> void:
	tema = indice
	pagina = 0
	leccion = VOCABULARIO.palabras(indice)
	temas.hide()
	opciones.show()
	tarjeta.show()
	otro_lugar.show()
	mostrar_palabra()

func mostrar_palabra() -> void:
	var dato: Dictionary = leccion[pagina]
	titulo.text = "ROSA · Palabras para conversar"
	decir(VOCABULARIO.conversacion(dato))
	palabra.text = dato.palabra
	significado.text = dato.significado
	progreso.text = "Palabra %d de %d · E: continuar · Esc: despedirte" % [pagina + 1, leccion.size()]
	imagen.texture = dato.get("imagen", null)
	imagen.visible = imagen.texture != null
	anterior.disabled = pagina == 0
	siguiente.text = "Otra palabra" if pagina + 1 < leccion.size() else "¿Qué más podemos recordar?"
	siguiente.grab_focus()

func avanzar() -> void:
	if texto.visible_characters < texto.text.length():
		escritura = float(texto.text.length())
		texto.visible_characters = texto.text.length()
		return
	if pagina + 1 < leccion.size():
		pagina += 1
		mostrar_palabra()
	else:
		mostrar_temas()

func volver_palabra() -> void:
	if pagina > 0:
		pagina -= 1
		mostrar_palabra()

func estilo(fondo: Color, borde: Color) -> StyleBoxFlat:
	var caja := StyleBoxFlat.new()
	caja.bg_color = fondo
	caja.border_color = borde
	caja.set_border_width_all(3)
	caja.content_margin_left = 18
	caja.content_margin_right = 18
	caja.content_margin_top = 12
	caja.content_margin_bottom = 12
	return caja

func boton(etiqueta: String, accion: Callable) -> Button:
	var nuevo := Button.new()
	nuevo.text = etiqueta
	nuevo.custom_minimum_size.y = 42
	nuevo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nuevo.add_theme_font_size_override("font_size", 17)
	nuevo.add_theme_color_override("font_color", Color("fff0c2"))
	nuevo.add_theme_stylebox_override("normal", estilo(Color("50313d"), Color("ae7a53")))
	nuevo.add_theme_stylebox_override("hover", estilo(Color("765042"), Color("f0c176")))
	nuevo.add_theme_stylebox_override("focus", estilo(Color(0, 0, 0, 0), Color("46b8b2")))
	nuevo.pressed.connect(accion)
	return nuevo

func crear_interfaz() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 20
	add_child(capa)
	interfaz = Control.new()
	capa.add_child(interfaz)
	interfaz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fondo := ColorRect.new()
	interfaz.add_child(fondo)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo.color = Color(0.05, 0.02, 0.07, 0.35)
	var marco := PanelContainer.new()
	interfaz.add_child(marco)
	marco.anchor_left = 0.04
	marco.anchor_right = 0.96
	marco.anchor_top = 1.0
	marco.anchor_bottom = 1.0
	marco.offset_top = -370
	marco.offset_bottom = -16
	marco.grow_vertical = Control.GROW_DIRECTION_BEGIN
	marco.add_theme_stylebox_override("panel", estilo(Color("342037"), Color("e8b66d")))
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 8)
	marco.add_child(columna)
	titulo = Label.new()
	titulo.add_theme_font_size_override("font_size", 22)
	titulo.add_theme_color_override("font_color", Color("edc47e"))
	columna.add_child(titulo)
	texto = Label.new()
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.custom_minimum_size.y = 82
	texto.add_theme_font_size_override("font_size", 20)
	texto.add_theme_color_override("font_color", Color("fff1d1"))
	columna.add_child(texto)
	tarjeta = HBoxContainer.new()
	tarjeta.alignment = BoxContainer.ALIGNMENT_CENTER
	tarjeta.add_theme_constant_override("separation", 20)
	columna.add_child(tarjeta)
	imagen = TextureRect.new()
	imagen.custom_minimum_size = Vector2(64, 64)
	imagen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	imagen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tarjeta.add_child(imagen)
	palabra = Label.new()
	palabra.add_theme_font_size_override("font_size", 38)
	palabra.add_theme_color_override("font_color", Color("74d2c4"))
	tarjeta.add_child(palabra)
	significado = Label.new()
	significado.add_theme_font_size_override("font_size", 24)
	significado.add_theme_color_override("font_color", Color("fff1d1"))
	tarjeta.add_child(significado)
	progreso = Label.new()
	progreso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	progreso.add_theme_font_size_override("font_size", 15)
	columna.add_child(progreso)
	temas = GridContainer.new()
	temas.columns = 2
	temas.add_theme_constant_override("h_separation", 10)
	temas.add_theme_constant_override("v_separation", 8)
	columna.add_child(temas)
	for indice in range(VOCABULARIO.TEMAS.size()):
		temas.add_child(boton(VOCABULARIO.TEMAS[indice], elegir_tema.bind(indice)))
	opciones = HBoxContainer.new()
	opciones.add_theme_constant_override("separation", 8)
	columna.add_child(opciones)
	anterior = boton("Anterior", volver_palabra)
	opciones.add_child(anterior)
	siguiente = boton("Otra palabra", avanzar)
	opciones.add_child(siguiente)
	var pie := HBoxContainer.new()
	pie.add_theme_constant_override("separation", 8)
	columna.add_child(pie)
	otro_lugar = boton("Aprender otro grupo de palabras", mostrar_temas)
	pie.add_child(otro_lugar)
	pie.add_child(boton("Gracias, ¡hasta luego!", cerrar_conversacion))
	interfaz.hide()
