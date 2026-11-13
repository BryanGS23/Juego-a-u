extends PointLight2D
## Parpadeo compartido para la antorcha y la fogata fija.

@export var sprite_seguido: NodePath = NodePath("../Sprite2D")
@export_range(0.0, 0.15, 0.005) var variacion: float = 0.035
@export var fase: float = 0.0

var _tiempo: float = 0.0
var _energia_base: float
var _sprite: Node2D


func _ready() -> void:
	_energia_base = energy
	_tiempo = fase
	if not sprite_seguido.is_empty():
		_sprite = get_node_or_null(sprite_seguido) as Node2D
	_actualizar_posicion()


func _process(delta: float) -> void:
	_tiempo = fmod(_tiempo + delta, TAU * 100.0)
	# Ondas continuas: sin valores aleatorios por fotograma ni destellos.
	var oscilacion := (
		sin(_tiempo * 2.3) * 0.55
		+ sin(_tiempo * 4.7 + 1.2) * 0.30
		+ sin(_tiempo * 7.1 + 2.4) * 0.15
	)
	energy = _energia_base * (1.0 + oscilacion * variacion)
	_actualizar_posicion()


func _actualizar_posicion() -> void:
	if is_instance_valid(_sprite):
		global_position = _sprite.global_position + Vector2(0.0, -16.0)
