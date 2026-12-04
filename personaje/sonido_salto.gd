extends AudioStreamPlayer
## Un reproductor por personaje, sin bucle y sujeto al volumen de efectos.


func _init() -> void:
	name = "SonidoSalto"
	stream = preload("res://assets/audio/efecto_salto_discreto.wav")
	volume_db = -6.0


func _ready() -> void:
	bus = &"Efectos" if AudioServer.get_bus_index("Efectos") >= 0 else &"Master"
