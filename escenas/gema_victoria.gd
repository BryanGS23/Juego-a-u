extends Area2D

signal recogida(jugador: CharacterBody2D)

var recolectada: bool = false
var _tiempo: float = 0.0

@onready var visual: Node2D = $Visual
@onready var luz: PointLight2D = $Visual/LuzGema


func _ready() -> void:
	body_entered.connect(_al_entrar)


func _process(delta: float) -> void:
	_tiempo += delta
	visual.position.y = -28.0 + sin(_tiempo * 2.4) * 7.0
	visual.rotation = sin(_tiempo * 1.5) * 0.06
	visual.scale = Vector2.ONE * (1.0 + sin(_tiempo * 3.0) * 0.035)
	luz.energy = 0.65 + sin(_tiempo * 2.4) * 0.06


func _al_entrar(cuerpo: Node2D) -> void:
	if recolectada or cuerpo != get_parent().get_node_or_null("Player"):
		return
	if not cuerpo is CharacterBody2D:
		return
	if get_parent().has_method("puede_recoger_gema") and not get_parent().puede_recoger_gema():
		return
	recolectada = true
	set_deferred("monitoring", false)
	set_process(false)
	recogida.emit(cuerpo)
	var efecto := create_tween().set_parallel(true)
	efecto.tween_property(visual, "scale", Vector2.ONE * 1.55, 0.55).set_trans(Tween.TRANS_SINE)
	efecto.tween_property(visual, "position:y", visual.position.y - 45.0, 0.55)
	efecto.tween_property(visual, "modulate:a", 0.0, 0.45).set_delay(0.1)
	efecto.tween_property(luz, "energy", 1.05, 0.12)
	efecto.tween_property(luz, "energy", 0.0, 0.43).set_delay(0.12)
	efecto.chain().tween_callback(visual.hide)
