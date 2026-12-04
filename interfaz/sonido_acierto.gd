extends AudioStreamPlayer
## Aciertos compartidos por las palabras y el memorama.


func _init() -> void:
	name = "SonidoAcierto"
	stream = preload("res://assets/audio/efecto_completar_palabra.wav")
	volume_db = -6.0
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	bus = &"Efectos" if AudioServer.get_bus_index("Efectos") >= 0 else &"Master"
