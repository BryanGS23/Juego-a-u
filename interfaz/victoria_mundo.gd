extends CanvasLayer
## Celebra la recuperación total de la luz al regresar al pueblo central.

const PUEBLO_CENTRAL := "res://escenas/pueblo_nivel_1.tscn"

var _pendiente := false
var _presentada := false
var _animando := false
var _nivel: Node
var _jugador: CharacterBody2D
var _entrada_previa := false
var _fisica_previa := false
var _secuencia: Tween

@onready var _progreso: Node = get_parent()
@onready var _pantalla: Control = $Pantalla
@onready var _panel: PanelContainer = $Pantalla/Centro/Panel
@onready var _particulas: CPUParticles2D = $Pantalla/Particulas


func _ready() -> void:
	_progreso.progreso_actualizado.connect(_al_actualizar_progreso)
	get_tree().scene_changed.connect(_al_cambiar_escena)
	get_viewport().size_changed.connect(_ajustar_tamano)
	_ajustar_tamano()
	hide()


func _al_actualizar_progreso(anterior: float, actual: float, _luz: float) -> void:
	if actual > 0.0:
		_cancelar()
		_pendiente = false
		_presentada = false
	elif anterior > 0.0 and not _presentada:
		_pendiente = true
		_intentar_presentar.call_deferred()


func _al_cambiar_escena() -> void:
	_cancelar()
	_intentar_presentar.call_deferred()


func _intentar_presentar() -> void:
	if not _pendiente or _presentada or _animando or get_tree().paused:
		return
	var nivel := get_tree().current_scene
	if nivel == null or nivel.scene_file_path != PUEBLO_CENTRAL:
		return
	if _progreso.obtener_oscuridad() > 0.0:
		return
	_nivel = nivel
	_jugador = nivel.get_node("Player") as CharacterBody2D
	_entrada_previa = _nivel.is_processing_input()
	_fisica_previa = _jugador.is_physics_processing()
	_nivel.set_process_input(false)
	_jugador.velocity = Vector2.ZERO
	_jugador.set_physics_process(false)
	_jugador.reproducir_animacion("idle")
	_animando = true
	_pantalla.modulate.a = 0.0
	show()
	_secuencia = create_tween()
	# La iluminación del pueblo conserva su transición de dos segundos.
	_secuencia.tween_interval(2.1)
	_secuencia.tween_callback(_iniciar_brillo)
	_secuencia.tween_property(_pantalla, "modulate:a", 1.0, 0.65).set_trans(Tween.TRANS_SINE)
	_secuencia.tween_interval(2.6)
	_secuencia.tween_property(_pantalla, "modulate:a", 0.0, 0.65).set_trans(Tween.TRANS_SINE)
	_secuencia.tween_callback(_terminar)


func _iniciar_brillo() -> void:
	_ajustar_tamano()
	_particulas.restart()
	_particulas.emitting = true


func _ajustar_tamano() -> void:
	var medida := get_viewport().get_visible_rect().size
	_panel.custom_minimum_size.x = minf(620.0, maxf(200.0, medida.x - 40.0))
	_particulas.position = medida / 2.0
	_particulas.emission_rect_extents = Vector2(minf(310.0, medida.x * 0.4), 170.0)


func _terminar() -> void:
	_presentada = true
	_pendiente = false
	_cancelar()


func _cancelar() -> void:
	if _secuencia != null:
		_secuencia.kill()
	_particulas.emitting = false
	hide()
	if _animando:
		if is_instance_valid(_nivel):
			_nivel.set_process_input(_entrada_previa)
		if is_instance_valid(_jugador):
			_jugador.set_physics_process(_fisica_previa)
	_animando = false
	_nivel = null
	_jugador = null
