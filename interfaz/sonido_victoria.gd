extends AudioStreamPlayer
## Una celebración por partida; se reinicia al recargar el nivel.

var _reproducido := false


func _init() -> void:
	name = "SonidoVictoria"
	stream = preload("res://assets/audio/efecto_nivel_completado.wav")
	volume_db = -6.0
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	bus = &"Efectos" if AudioServer.get_bus_index("Efectos") >= 0 else &"Master"


func reproducir() -> void:
	if _reproducido:
		return
	_reproducido = true
	play()
