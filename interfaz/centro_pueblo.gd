extends CanvasLayer
## Herramientas del pueblo central; no agrega un menú de pausa al pueblo.

@export var solo_ajustes := false
var base: Control
var preferencias: Node
var objetivo: Label
var pantalla: Control
var panel: PanelContainer
var contenido: VBoxContainer
var titulo: Label
var cerrar_boton: Button
var omitir_boton: Button
var abierta := false
var _introduccion := false
var _pausa_previa := false
var _foco_previo: Control
var _acciones: HBoxContainer
var _boton_ajustes: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 110 if solo_ajustes else 45
	preferencias = ProgresoOscuridad.get_node("Preferencias")
	base = Control.new()
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base.theme = preload("res://escenas/tema_pueblo.tres")
	add_child(base)
	objetivo = Label.new()
	objetivo.position = Vector2(16, 78)
	objetivo.add_theme_font_size_override("font_size", 14)
	objetivo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objetivo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base.add_child(objetivo)
	objetivo.visible = not solo_ajustes
	_acciones = HBoxContainer.new()
	base.add_child(_acciones)
	_acciones.add_theme_constant_override("separation", 8)
	for nombre in (["Ajustes"] if solo_ajustes else ["Cuaderno", "Ayuda", "Ajustes"]):
		var boton := Button.new()
		boton.text = nombre
		boton.custom_minimum_size.y = 44
		boton.add_theme_font_size_override("font_size", 14)
		if nombre == "Ajustes" and not solo_ajustes:
			_boton_ajustes = boton
			base.add_child(boton)
		else:
			_acciones.add_child(boton)
		boton.pressed.connect(abrir.bind(nombre))
	pantalla = Control.new()
	pantalla.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.add_child(pantalla)
	var fondo := ColorRect.new()
	fondo.color = Color(0.01, 0.02, 0.03, 0.85)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pantalla.add_child(fondo)
	panel = PanelContainer.new()
	pantalla.add_child(panel)
	var margen := MarginContainer.new()
	for lado in ["left", "right", "top", "bottom"]:
		margen.add_theme_constant_override("margin_" + lado, 16)
	panel.add_child(margen)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 12)
	margen.add_child(columna)
	titulo = Label.new()
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 24)
	columna.add_child(titulo)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	columna.add_child(scroll)
	contenido = VBoxContainer.new()
	contenido.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	contenido.add_theme_constant_override("separation", 14)
	scroll.add_child(contenido)
	omitir_boton = Button.new()
	omitir_boton.text = "Omitir introducción"
	omitir_boton.custom_minimum_size.y = 44
	columna.add_child(omitir_boton)
	omitir_boton.pressed.connect(cerrar)
	cerrar_boton = Button.new()
	cerrar_boton.text = "Cerrar"
	cerrar_boton.custom_minimum_size.y = 44
	columna.add_child(cerrar_boton)
	cerrar_boton.pressed.connect(cerrar)
	pantalla.hide()
	ProgresoOscuridad.progreso_actualizado.connect(_actualizar_objetivo)
	get_viewport().size_changed.connect(_ajustar)
	_actualizar_objetivo()
	_ajustar.call_deferred()
	if solo_ajustes:
		get_tree().scene_changed.connect(_al_cambiar_escena)
		base.hide()
	elif not preferencias.introduccion_vista:
		abrir.call_deferred("Bienvenido")


func _process(_delta: float) -> void:
	if solo_ajustes:
		base.visible = abierta
		_acciones.hide()


func _al_cambiar_escena() -> void:
	if abierta:
		preferencias.guardar()
		abierta = false
		get_tree().paused = false
	pantalla.hide()
	_foco_previo = null
	base.hide()


func _actualizar_objetivo(_anterior := 0.0, _actual := 0.0, _luz := 0.0) -> void:
	var cantidad: int = ProgresoOscuridad.obtener_niveles_completados().size()
	objetivo.text = "Devuelve la luz al pueblo\nDesafíos completados: %d/4" % cantidad
	if cantidad >= 4:
		objetivo.text = "¡Devolviste la luz al pueblo!\nPuedes repetir los desafíos."


func _ajustar() -> void:
	var medida := get_viewport().get_visible_rect().size
	objetivo.size.x = minf(340.0, medida.x - 32.0)
	_acciones.position = Vector2(154 if solo_ajustes else 16, medida.y - 60)
	if _boton_ajustes != null:
		_boton_ajustes.size = Vector2(110, 44)
		_boton_ajustes.position = Vector2(medida.x - _boton_ajustes.size.x - 16, 16)
	panel.size = Vector2(minf(580, medida.x - 24), minf(470, medida.y - 32))
	panel.position = (medida - panel.size) / 2.0


func _texto(texto: String) -> void:
	var etiqueta := Label.new()
	etiqueta.text = texto
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	etiqueta.add_theme_font_size_override("font_size", 17)
	contenido.add_child(etiqueta)


func abrir(seccion: String) -> void:
	if abierta:
		return
	if solo_ajustes and not ProgresoOscuridad.get_node("Pausa")._disponible():
		return
	var victoria := ProgresoOscuridad.get_node("VictoriaMundo")
	var nivel := get_tree().current_scene if solo_ajustes else get_parent()
	var dialogo := nivel.get_node_or_null("DialogoViaje/Confirmacion")
	if victoria.get("_animando") or (dialogo != null and dialogo.visible):
		return
	abierta = true
	_introduccion = seccion == "Bienvenido"
	omitir_boton.visible = _introduccion
	_pausa_previa = get_tree().paused
	_foco_previo = get_viewport().gui_get_focus_owner()
	get_tree().paused = true
	for hijo in contenido.get_children():
		contenido.remove_child(hijo)
		hijo.queue_free()
	titulo.text = seccion
	cerrar_boton.text = "¡Empezar a explorar!" if _introduccion else "Cerrar"
	match seccion:
		"Bienvenido", "Ayuda":
			_texto("Tu misión es completar los cuatro desafíos y devolver la luz al pueblo. Cada desafío nuevo recupera una parte de la luz.")
			_texto("Muévete con WASD o las flechas. Usa Espacio para saltar por el camino. Acércate a una entrada y pulsa Enter; confirma o cancela el viaje.")
			_texto("Las entradas indican Pendiente o Completado. Puedes repetir los desafíos; al salir regresarás a la entrada que utilizaste.")
			_texto("Completa palabras y parejas para registrarlas en tu Cuaderno. En Ajustes puedes cambiar el sonido y consultar los controles.")
		"Cuaderno":
			if ProgresoOscuridad.palabras_aprendidas.is_empty():
				_texto("Tu cuaderno está listo. Completa una palabra en Pueblo o Cascadas, o encuentra una pareja en Memorias de la tierra, para registrar lo aprendido.")
			else:
				_texto("Palabras aprendidas en esta partida:")
				var palabras: Array = ProgresoOscuridad.palabras_aprendidas.keys()
				palabras.sort()
				for palabra in palabras:
					_texto(str(palabra) + " — " + str(ProgresoOscuridad.palabras_aprendidas[palabra]))
		"Ajustes":
			_volumen("Música y ambiente", "musica")
			_volumen("Efectos de sonido", "efectos")
			var ruta := nivel.scene_file_path
			if ruta.ends_with("memorama.tscn"):
				_texto("Memorama: selecciona las tarjetas con el ratón o usa Tab y Enter.\nEscape: cerrar ajustes / pausa\nTab / flechas: recorrer los controles")
			elif ruta.ends_with("laberinto.tscn"):
				_texto("WASD / flechas: moverse en cuatro direcciones\nEscape: cerrar ajustes / pausa\nTab / flechas: recorrer los controles")
			elif solo_ajustes:
				_texto("A / D o flechas: moverse\nW / flecha arriba / Espacio: saltar\nEscape: cerrar ajustes / pausa\nTab / flechas: recorrer los controles")
			else:
				_texto("Controles del pueblo:\nWASD / flechas: moverse\nEspacio: salto\nEnter: entrar y confirmar\nEscape: cerrar ventanas o cancelar el viaje\nTab / flechas: recorrer botones")
	pantalla.show()
	_ajustar.call_deferred()
	cerrar_boton.grab_focus()


func _volumen(nombre: String, propiedad: String) -> void:
	var etiqueta := Label.new()
	contenido.add_child(etiqueta)
	var deslizador := HSlider.new()
	deslizador.min_value = 0
	deslizador.max_value = 100
	deslizador.step = 1
	deslizador.value = preferencias.get(propiedad) * 100
	deslizador.custom_minimum_size.y = 40
	contenido.add_child(deslizador)
	var actualizar := func(valor: float):
		etiqueta.text = nombre + ": %d %%" % valor
		preferencias.set(propiedad, valor / 100.0)
		preferencias.aplicar_audio()
	deslizador.value_changed.connect(actualizar)
	actualizar.call(deslizador.value)


func cerrar() -> void:
	if not abierta:
		return
	if _introduccion:
		preferencias.introduccion_vista = true
	preferencias.guardar()
	abierta = false
	pantalla.hide()
	get_tree().paused = _pausa_previa
	var foco := get_viewport().gui_get_focus_owner()
	if foco != null:
		foco.release_focus()
	if solo_ajustes and _pausa_previa:
		var pausa := ProgresoOscuridad.get_node("Pausa")
		if pausa.abierta:
			pausa.continuar.grab_focus()
		elif is_instance_valid(_foco_previo) and _foco_previo.is_visible_in_tree() and not _acciones.is_ancestor_of(_foco_previo):
			_foco_previo.grab_focus()
	_foco_previo = null


func _input(evento: InputEvent) -> void:
	if not abierta and evento is InputEventKey and evento.pressed and (evento.physical_keycode == KEY_SPACE or evento.keycode == KEY_SPACE):
		# Durante la exploración Espacio pertenece al salto, incluso tras usar Tab.
		var foco := get_viewport().gui_get_focus_owner()
		if foco != null and (_acciones.is_ancestor_of(foco) or foco == _boton_ajustes):
			foco.release_focus()
	if abierta and evento.is_action_pressed("ui_cancel"):
		cerrar()
		get_viewport().set_input_as_handled()


func _exit_tree() -> void:
	if abierta:
		get_tree().paused = _pausa_previa
