
extends Control

@onready var nivel1: Button = $CenterContainer/VBoxContainer/Button
@onready var nivel2: Button = $CenterContainer/VBoxContainer/ButtonNivel2
@onready var volver: Button = $CenterContainer/VBoxContainer/Button2

func _ready() -> void:
	nivel1.pressed.connect(abrir_nivel1)
	nivel2.pressed.connect(abrir_nivel2)
	volver.pressed.connect(volver_pueblo)
	nivel1.grab_focus()

func abrir_nivel1() -> void:
	cambiar_escena("res://escenas/pueblo_nivel_1.tscn")


func abrir_nivel2() -> void:
	cambiar_escena("res://escenas/pueblo.tscn")

func volver_pueblo() -> void:
	cambiar_escena("res://escenas/cascadas.tscn")

func cambiar_escena(ruta: String) -> void:
	var resultado = get_tree().change_scene_to_file(ruta)

	if resultado != OK:
		push_error("No se pudo abrir: " + ruta)
