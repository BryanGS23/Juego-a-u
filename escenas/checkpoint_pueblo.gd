extends Area2D

signal alcanzado(punto: Area2D, cuerpo: Node2D)

@export var reaparicion: Vector2 = Vector2.ZERO
var activado: bool = false


func _ready() -> void:
	body_entered.connect(_al_entrar)


func _al_entrar(cuerpo: Node2D) -> void:
	if not activado and cuerpo is CharacterBody2D and cuerpo.name == "Player":
		alcanzado.emit(self, cuerpo)


func marcar_activado() -> void:
	activado = true
	$Luz.color = Color(0.35, 1.0, 0.77)
	$Luz.energy = 0.32
	$Nombre.text = "PUNTO SEGURO ACTIVO"
	$Nombre.modulate = Color(0.6, 1.0, 0.8)
