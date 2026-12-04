extends AudioStreamPlayer
## Se reproduce una vez al cargar un desafío; no se corta al cambiar de escena.


func _ready() -> void:
	stream = preload("res://assets/audio/efecto_entrada_nivel.wav")
	volume_db = -6.0
	bus = &"Efectos" if AudioServer.get_bus_index("Efectos") >= 0 else &"Master"
	get_tree().scene_changed.connect(_al_cambiar_escena)


func _al_cambiar_escena() -> void:
	var nivel := get_tree().current_scene
	if nivel != null and nivel.scene_file_path in get_parent().get_node("Pausa").NIVELES:
		play()
	else:
		stop()
