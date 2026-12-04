extends AudioStreamPlayer
## Derrotas y parejas incorrectas, sin bucle ni cambios en las mecánicas.


func _init() -> void:
	name = "SonidoError"
	stream = preload("res://assets/audio/efecto_perder_caer.wav")
	volume_db = -6.0
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	bus = &"Efectos" if AudioServer.get_bus_index("Efectos") >= 0 else &"Master"
