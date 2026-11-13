extends Node2D

var _cambiando: bool = false


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_abrir_selector()


func _abrir_selector() -> void:
	if _cambiando:
		return
	_cambiando = true
	var resultado := get_tree().change_scene_to_file("res://escenas/niveles.tscn")
	if resultado != OK:
		_cambiando = false
		push_error("No se pudo abrir el selector: " + str(resultado))
