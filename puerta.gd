
extends Area2D

@export_file("*.tscn") var escena_destino: String = "res://escenas/menu_principal.tscn"
@export var requiere_interaccion: bool = false
@export var texto_interaccion: String = "E · Entrar"

var cambiando: bool = false
var jugador_cerca: Node2D
var aviso: PanelContainer

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	if requiere_interaccion:
		crear_aviso()

func crear_aviso() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 10
	add_child(capa)
	var pantalla := Control.new()
	capa.add_child(pantalla)
	pantalla.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pantalla.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aviso = PanelContainer.new()
	pantalla.add_child(aviso)
	aviso.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	aviso.offset_left = -190
	aviso.offset_right = 190
	aviso.offset_top = -86
	aviso.offset_bottom = -32
	aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("342037")
	estilo.border_color = Color("e8b66d")
	estilo.set_border_width_all(2)
	aviso.add_theme_stylebox_override("panel", estilo)
	var etiqueta := Label.new()
	etiqueta.text = texto_interaccion
	etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta.add_theme_font_size_override("font_size", 22)
	etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aviso.add_child(etiqueta)
	aviso.hide()

func _on_body_exited(body: Node2D) -> void:
	if body == jugador_cerca:
		jugador_cerca = null
		if is_instance_valid(aviso):
			aviso.hide()

func _unhandled_key_input(event: InputEvent) -> void:
	if not requiere_interaccion or cambiando or not is_instance_valid(jugador_cerca):
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_E or event.keycode == KEY_E:
			get_viewport().set_input_as_handled()
			cambiando = true
			aviso.hide()
			cambiar_escena.call_deferred()

func _on_body_entered(body: Node2D) -> void:
	if cambiando:
		return

	if body is CharacterBody2D and body.name == "Player":
		if requiere_interaccion:
			jugador_cerca = body
			aviso.show()
			return
		cambiando = true
		print("Jugador detectado")
		cambiar_escena.call_deferred()

func cambiar_escena() -> void:
	print("Escena actual: ", get_tree().current_scene.scene_file_path)
	print("Escena destino: ", escena_destino)

	var resultado = get_tree().change_scene_to_file(escena_destino)

	print("Resultado: ", resultado)
	
	if resultado != OK:
		push_error("No se pudo cargar la escena")
		cambiando = false
		if requiere_interaccion and is_instance_valid(jugador_cerca):
			aviso.show()
	else:
		print("Cambio solicitado correctamente")
