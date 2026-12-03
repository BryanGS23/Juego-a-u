extends Control

@onready var continuar: Button = $Encuadre/Contenido/Continuar
@onready var nueva: Button = $Encuadre/Contenido/Nueva
@onready var estado: Label = $Estado
@onready var confirmar: ConfirmationDialog = $Confirmar

func _ready() -> void:
	continuar.pressed.connect(_continuar)
	nueva.pressed.connect(_nueva)
	$Encuadre/Contenido/Salir.pressed.connect(func() -> void: get_tree().quit())
	confirmar.confirmed.connect(_empezar)
	Partida.error_guardado.connect(_mostrar_error)
	continuar.disabled = not Partida.hay_partida()
	if continuar.disabled:
		estado.text = "Empieza una nueva aventura. Tu progreso se guardará automáticamente."
		nueva.grab_focus()
	else:
		var datos := Partida.datos_guardados()
		estado.text = "Partida guardada · %d / 4 niveles · %d palabras aprendidas" % [datos.niveles.size(), datos.palabras.size()]
		continuar.grab_focus()

func _continuar() -> void:
	if Partida.continuar_partida():
		_abrir_menu_pueblo()
	else:
		continuar.disabled = true
		estado.text = "No se pudo leer el guardado. Puedes empezar una partida nueva."

func _nueva() -> void:
	if Partida.hay_partida():
		confirmar.popup_centered(Vector2i(470, 180))
		confirmar.get_cancel_button().grab_focus()
	else:
		_empezar()

func _empezar() -> void:
	if Partida.nueva_partida():
		_abrir_menu_pueblo()

func _abrir_menu_pueblo() -> void:
	var resultado := get_tree().change_scene_to_file("res://escenas/menu_principal.tscn")
	if resultado != OK:
		estado.text = "No se pudo abrir el menú del pueblo."

func _mostrar_error(mensaje: String) -> void:
	estado.text = mensaje
