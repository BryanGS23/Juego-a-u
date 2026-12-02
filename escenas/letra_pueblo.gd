extends Area2D

signal recogida(letra: Area2D, cuerpo: Node2D)

@export var palabra_id: String = "ugi"
@export var indice: int = 0
var recolectada: bool = false
var _tiempo: float = 0.0

@export var vocabulario: Script = preload("res://escenas/vocabulario_pueblo.gd")


func _ready() -> void:
	var datos: Dictionary = vocabulario.buscar(palabra_id)
	$Visual/Tarjeta/Letra.text = str(datos.letras[indice]).to_upper()
	$Visual/Significado.text = str(datos.significado).to_upper()
	body_entered.connect(_al_entrar)


func _process(delta: float) -> void:
	_tiempo += delta
	$Visual.position.y = sin(_tiempo * 2.5 + indice) * 5.0


func clave() -> String:
	return palabra_id + "_" + str(indice)


func _al_entrar(cuerpo: Node2D) -> void:
	if not recolectada and cuerpo is CharacterBody2D and cuerpo.name == "Player":
		recogida.emit(self, cuerpo)


func marcar_recogida() -> void:
	aplicar_recogida(true)


func aplicar_recogida(valor: bool) -> void:
	recolectada = valor
	set_deferred("monitoring", not valor)
	set_process(not valor)
	$Visual.visible = not valor
	$Luz.enabled = not valor
