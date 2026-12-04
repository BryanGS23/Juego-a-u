extends CanvasLayer
## Pausa compartida; conserva la pausa previa de los retos de palabras.

const PUEBLO := "res://escenas/pueblo_nivel_1.tscn"
const SELECTOR := "res://escenas/niveles.tscn"
const NIVELES := ["res://escenas/pueblo.tscn", "res://escenas/cascadas.tscn",
	"res://escenas/laberinto.tscn", "res://escenas/memorama/memorama.tscn"]

var abierta := false
var _pausa_previa := false
var _foco_previo: Control

@onready var boton: Button = $Boton
@onready var pantalla: Control = $Pantalla
@onready var continuar: Button = $Pantalla/Centro/Panel/Margen/Contenido/Continuar
@onready var salir: Button = $Pantalla/Centro/Panel/Margen/Contenido/Salir


func _ready() -> void:
	boton.pressed.connect(abrir)
	continuar.pressed.connect(cerrar)
	$Pantalla/Centro/Panel/Margen/Contenido/Ajustes.pressed.connect(func(): get_parent().get_node("AjustesNiveles").abrir("Ajustes"))
	salir.pressed.connect(_salir)
	get_tree().scene_changed.connect(_al_cambiar_escena)
	_al_cambiar_escena.call_deferred()


func _process(_delta: float) -> void:
	boton.visible = not abierta and _disponible()


func _disponible() -> bool:
	var nivel := get_tree().current_scene
	if nivel == null or not nivel.scene_file_path in NIVELES:
		return false
	var final := get_parent().get_node_or_null("VictoriaMundo")
	if final != null and final.get("_animando") == true:
		return false
	return nivel.get("muerto") != true and nivel.get("victoria") != true and nivel.get("_victoria") != true


func _input(evento: InputEvent) -> void:
	var ajustes := get_parent().get_node_or_null("AjustesNiveles")
	if ajustes != null and ajustes.abierta:
		return
	if evento.is_action_pressed("ui_cancel") and not evento.is_echo():
		if abierta:
			cerrar()
		elif _disponible():
			# Escape conserva la función de cancelar el diálogo de viaje.
			var dialogo := get_tree().current_scene.get_node_or_null("DialogoViaje/Confirmacion")
			if dialogo != null and dialogo.visible:
				return
			abrir()
		else:
			return
		get_viewport().set_input_as_handled()


func abrir() -> void:
	if abierta or not _disponible():
		return
	_foco_previo = get_viewport().gui_get_focus_owner()
	_pausa_previa = get_tree().paused
	abierta = true
	get_tree().paused = true
	boton.hide()
	salir.text = "Seleccionar nivel" if get_tree().current_scene.scene_file_path == PUEBLO else "Volver al pueblo"
	pantalla.show()
	continuar.grab_focus()


func cerrar() -> void:
	if not abierta:
		return
	abierta = false
	pantalla.hide()
	get_tree().paused = _pausa_previa
	if is_instance_valid(_foco_previo) and _foco_previo.is_visible_in_tree():
		_foco_previo.grab_focus()
	else:
		continuar.release_focus()
	_foco_previo = null


func _salir() -> void:
	var destino := SELECTOR if get_tree().current_scene.scene_file_path == PUEBLO else PUEBLO
	var resultado := get_tree().change_scene_to_file(destino)
	if resultado == OK:
		abierta = false
		pantalla.hide()
		_foco_previo = null
		get_tree().paused = false
	else:
		push_error("No se pudo salir del nivel: " + error_string(resultado))


func _al_cambiar_escena() -> void:
	if abierta:
		abierta = false
		get_tree().paused = false
	pantalla.hide()
	_foco_previo = null
	boton.visible = _disponible()
	var nivel := get_tree().current_scene
	if nivel != null and nivel.scene_file_path == "res://escenas/laberinto.tscn":
		# El regreso ya está disponible dentro del menú unificado.
		var regreso := nivel.get_node_or_null("JugadorLaberinto/CanvasLayer/Control/Button")
		if regreso != null:
			regreso.hide()
