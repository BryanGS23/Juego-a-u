extends Control

@onready var pueblo: Button = $Encuadre/Contenido/Pueblo
@onready var salir: Button = $Encuadre/Contenido/Salir

func _ready() -> void:
	pueblo.pressed.connect(abrir_nivel.bind("res://escenas/pueblo_nivel_1.tscn"))
	salir.pressed.connect(func() -> void: get_tree().quit())
	pueblo.grab_focus()

func abrir_nivel(ruta: String) -> void:
	var resultado := get_tree().change_scene_to_file(ruta)
	if resultado != OK:
		push_error("No se pudo abrir: " + ruta)

func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		get_tree().change_scene_to_file("res://escenas/menu_inicio.tscn")
