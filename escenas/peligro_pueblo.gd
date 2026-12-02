extends Area2D
## Todos los peligros notifican al nivel; no cambian escenas por su cuenta.

signal contacto(cuerpo: Node2D)

@export var descripcion: String = "Pinchos"
@export var desplazamiento: Vector2 = Vector2.ZERO
@export var periodo: float = 3.8
@export var intermitente: bool = false
@export var duracion_activa: float = 1.9

var activo: bool = true
var _origen: Vector2
var _tiempo: float = 0.0


func _ready() -> void:
	_origen = position
	body_entered.connect(_al_entrar)


func _physics_process(delta: float) -> void:
	_tiempo += delta
	if desplazamiento != Vector2.ZERO:
		position = _origen + desplazamiento * sin(_tiempo * TAU / periodo)
	if intermitente:
		var fase := fmod(_tiempo, periodo)
		var nuevo_activo := fase < duracion_activa
		var aviso := fase > periodo - 0.5
		if has_node("Visual"):
			$Visual.modulate = Color.WHITE if nuevo_activo else Color(0.45, 0.55, 0.65, 0.35 if not aviso else 0.7)
		if nuevo_activo and not activo:
			for cuerpo in get_overlapping_bodies():
				contacto.emit(cuerpo)
		activo = nuevo_activo
		if has_node("Luz"):
			$Luz.energy = 0.35 if activo else (0.15 if aviso else 0.03)
		# Una llama viva respira sin desplazar su zona de contacto.
		if has_node("Visual"):
			$Visual.scale.y = 1.0 + sin(_tiempo * 13.0) * 0.035


func _al_entrar(cuerpo: Node2D) -> void:
	if activo:
		contacto.emit(cuerpo)
