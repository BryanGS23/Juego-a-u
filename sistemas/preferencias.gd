extends Node
## Preferencias locales independientes del progreso de la partida.

const ARCHIVO := "user://preferencias_pueblo.cfg"
var introduccion_vista := false
var musica := 1.0
var efectos := 1.0


func _ready() -> void:
	for nombre in ["Musica", "Efectos"]:
		if AudioServer.get_bus_index(nombre) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, nombre)
	var archivo := ConfigFile.new()
	if archivo.load(ARCHIVO) == OK:
		introduccion_vista = archivo.get_value("ayuda", "vista", false)
		musica = clampf(float(archivo.get_value("audio", "musica", 1.0)), 0.0, 1.0)
		efectos = clampf(float(archivo.get_value("audio", "efectos", 1.0)), 0.0, 1.0)
	aplicar_audio()
	get_tree().node_added.connect(_asignar_bus)
	_recorrer(get_tree().root)


func _recorrer(nodo: Node) -> void:
	_asignar_bus(nodo)
	for hijo in nodo.get_children():
		_recorrer(hijo)


func _asignar_bus(nodo: Node) -> void:
	if nodo is AudioStreamPlayer or nodo is AudioStreamPlayer2D or nodo is AudioStreamPlayer3D:
		if nodo.name == "AudioAmbiental":
			nodo.bus = &"Musica"
		elif nodo.bus == &"Master":
			nodo.bus = &"Efectos"


func aplicar_audio() -> void:
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index("Musica"), musica)
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index("Efectos"), efectos)
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Musica"), is_zero_approx(musica))
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Efectos"), is_zero_approx(efectos))


func guardar() -> void:
	var archivo := ConfigFile.new()
	archivo.set_value("ayuda", "vista", introduccion_vista)
	archivo.set_value("audio", "musica", musica)
	archivo.set_value("audio", "efectos", efectos)
	var resultado := archivo.save(ARCHIVO)
	if resultado != OK:
		push_warning("No se pudieron guardar las preferencias: " + error_string(resultado))
