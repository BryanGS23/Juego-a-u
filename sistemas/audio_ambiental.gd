extends AudioStreamPlayer

const MUSICA_PUEBLO = preload("res://assets/musica/pueblito_melancolico.mp3")
const SONIDO_RIO = preload("res://assets/musica/sonido_rio.mp3")

@export_range(-60.0, 0.0, 0.5, "suffix:dB") var volumen_pueblo_db: float = -20.0
@export_range(-60.0, 0.0, 0.5, "suffix:dB") var volumen_cascadas_db: float = -24.0


func _ready() -> void:
	get_tree().scene_changed.connect(_actualizar_audio)
	_actualizar_audio.call_deferred()


func _actualizar_audio() -> void:
	var escena := get_tree().current_scene
	if escena == null:
		return

	match escena.scene_file_path:
		"res://escenas/pueblo_nivel_1.tscn", "res://escenas/pueblo.tscn":
			_reproducir_pista(MUSICA_PUEBLO, volumen_pueblo_db)
		"res://escenas/cascadas.tscn":
			_reproducir_pista(SONIDO_RIO, volumen_cascadas_db)
		_:
			stop()
			stream = null


func _reproducir_pista(pista: AudioStreamMP3, nivel_db: float) -> void:
	volume_db = nivel_db
	# Las recargas conservan la posición de la pista del escenario.
	if stream == pista and playing:
		return
	stop()
	stream = pista
	play()
