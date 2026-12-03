extends Area2D
## Área configurable para iniciar un viaje desde el pueblo central.

@export var identificador: StringName
@export var nombre_destino: String
@export var escena_destino: PackedScene
@export var mensaje_interaccion: String = "Presiona E o ENTER para entrar"
@export_multiline var mensaje_confirmacion: String
@export var habilitada: bool = true


func disponible_para(jugador: CharacterBody2D) -> bool:
	return habilitada and escena_destino != null and overlaps_body(jugador)


func texto_confirmacion() -> String:
	if not mensaje_confirmacion.is_empty():
		return mensaje_confirmacion
	return "¿Quieres viajar a %s?" % nombre_destino
