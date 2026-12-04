extends AudioStreamPlayer

const MUSICA_PUEBLO = preload("res://assets/musica/pueblito_melancolico.mp3")
const MUSICA_ATARDECER = preload("res://assets/musica/musica_pueblo_atardecer_loop.wav")
const SONIDO_RIO = preload("res://assets/musica/musica_bosque_cascada_natural_loop.wav")
const MUSICA_RUINAS = preload("res://assets/musica/musica_nivel_oscuridad_ruinas_loop.wav")
const MUSICA_MEMORIAS = preload("res://assets/musica/musica_fondo_memorias_natural_v2.wav")

@export_range(-60.0, 0.0, 0.5, "suffix:dB") var volumen_pueblo_db: float = -20.0
@export_range(-60.0, 0.0, 0.5, "suffix:dB") var volumen_cascadas_db: float = -24.0
@export_range(-60.0, 0.0, 0.5, "suffix:dB") var volumen_ruinas_db: float = -10.0
@export_range(-60.0, 0.0, 0.5, "suffix:dB") var volumen_memorias_db: float = -10.0


func _ready() -> void:
	get_tree().scene_changed.connect(_actualizar_audio)
	_actualizar_audio.call_deferred()


func _actualizar_audio() -> void:
	var escena := get_tree().current_scene
	if escena == null:
		return

	match escena.scene_file_path:
		"res://escenas/pueblo_nivel_1.tscn":
			_reproducir_pista(MUSICA_PUEBLO, volumen_pueblo_db)
		"res://escenas/pueblo.tscn":
			_reproducir_pista(MUSICA_ATARDECER, volumen_pueblo_db)
		"res://escenas/cascadas.tscn":
			_reproducir_pista(SONIDO_RIO, volumen_cascadas_db)
		"res://escenas/laberinto.tscn":
			_reproducir_pista(MUSICA_RUINAS, volumen_ruinas_db)
		"res://escenas/memorama/memorama.tscn":
			_reproducir_pista(MUSICA_MEMORIAS, volumen_memorias_db)
		_:
			stop()
			stream = null


func _reproducir_pista(pista: AudioStream, nivel_db: float) -> void:
	volume_db = nivel_db
	# Las recargas conservan la posición de la pista del escenario.
	if stream == pista and playing:
		return
	stop()
	stream = pista
	play()
