extends Node

signal progreso_actualizado(oscuridad_anterior: float, oscuridad_actual: float, luz_recuperada: float)
signal cuaderno_actualizado

var palabras_aprendidas: Dictionary = {}


func registrar_palabra(palabra: String, significado: String) -> void:
	if palabras_aprendidas.has(palabra):
		return
	palabras_aprendidas[palabra] = significado
	cuaderno_actualizado.emit()

const OSCURIDAD_INICIAL: float = 100.0

## Cantidad de niveles que cuentan para reducir la oscuridad del mundo.
@export_range(1, 100, 1, "or_greater") var cantidad_niveles: int = 4
## Cero reparte la reducción de forma uniforme entre los niveles configurados.
@export_range(0.0, 100.0, 0.01) var reduccion_por_nivel: float = 0.0

var _niveles_completados: Dictionary[StringName, bool] = {}
var _oscuridad_actual: float = OSCURIDAD_INICIAL


func obtener_oscuridad() -> float:
	return _oscuridad_actual


func obtener_luz_recuperada() -> float:
	return OSCURIDAD_INICIAL - _oscuridad_actual


func obtener_niveles_completados() -> Array[StringName]:
	return _niveles_completados.keys()


func nivel_completado(id_nivel: StringName) -> bool:
	return _niveles_completados.has(id_nivel)


## Devuelve true únicamente cuando se registra una primera victoria.
func registrar_nivel_completado(id_nivel: StringName) -> bool:
	if String(id_nivel).strip_edges().is_empty() or nivel_completado(id_nivel):
		return false

	var anterior := _oscuridad_actual
	_niveles_completados[id_nivel] = true
	var total := maxi(cantidad_niveles, 1)
	var reduccion := clampf(reduccion_por_nivel, 0.0, OSCURIDAD_INICIAL)
	if reduccion == 0.0:
		reduccion = OSCURIDAD_INICIAL / total
	var niveles_con_reduccion := mini(_niveles_completados.size(), total)
	_oscuridad_actual = clampf(OSCURIDAD_INICIAL - niveles_con_reduccion * reduccion, 0.0, OSCURIDAD_INICIAL)
	progreso_actualizado.emit(anterior, _oscuridad_actual, obtener_luz_recuperada())
	return true


func reiniciar_progreso() -> void:
	palabras_aprendidas.clear()
	cuaderno_actualizado.emit()
	var anterior := _oscuridad_actual
	_niveles_completados.clear()
	_oscuridad_actual = OSCURIDAD_INICIAL
	progreso_actualizado.emit(anterior, _oscuridad_actual, obtener_luz_recuperada())
