extends CanvasModulate
## Presenta el progreso global mediante la iluminación del pueblo.

const META_OSCURIDAD_PRESENTADA: StringName = &"pueblo_central_oscuridad_presentada"

@export var luz_personaje: PointLight2D
@export var luz_fogata: PointLight2D
@export var ambiente_restaurado: Color = Color.WHITE
@export_range(0.1, 8.0, 0.05) var escala_halo_restaurado: float = 3.0
@export_range(0.0, 2.0, 0.05) var energia_halo_restaurado: float = 0.0
@export_range(0.1, 8.0, 0.05, "suffix:s") var duracion_transicion: float = 2.0

var _ambiente_inicial: Color
var _color_fogata_inicial: Color
var _escala_halo_inicial: float
var _energia_halo_inicial: float
var _oscuridad_visual: float
var _transicion: Tween


func _ready() -> void:
	_ambiente_inicial = color
	_color_fogata_inicial = luz_fogata.color
	_escala_halo_inicial = luz_personaje.texture_scale
	_energia_halo_inicial = luz_personaje.energy

	var oscuridad_presentada: float = get_tree().get_meta(
		META_OSCURIDAD_PRESENTADA, ProgresoOscuridad.OSCURIDAD_INICIAL
	)
	_aplicar_oscuridad(oscuridad_presentada)
	_presentar_oscuridad(ProgresoOscuridad.obtener_oscuridad())
	ProgresoOscuridad.progreso_actualizado.connect(_al_actualizar_progreso)


func _al_actualizar_progreso(_anterior: float, actual: float, _luz: float) -> void:
	_presentar_oscuridad(actual)


func _presentar_oscuridad(actual: float) -> void:
	var arbol := get_tree()
	if is_equal_approx(actual, float(arbol.get_meta(META_OSCURIDAD_PRESENTADA, _oscuridad_visual))):
		return

	# Registrar el destino visual evita repetir la transición al volver a entrar.
	arbol.set_meta(META_OSCURIDAD_PRESENTADA, actual)
	if _transicion != null:
		_transicion.kill()
	_transicion = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_transicion.tween_method(_aplicar_oscuridad, _oscuridad_visual, actual, duracion_transicion)


func _aplicar_oscuridad(oscuridad: float) -> void:
	_oscuridad_visual = oscuridad
	var recuperacion := 1.0 - oscuridad / ProgresoOscuridad.OSCURIDAD_INICIAL

	# El halo crece desde la primera victoria y la luz ambiental gana peso después.
	var claridad_ambiental := smoothstep(0.0, 1.0, recuperacion)
	color = _ambiente_inicial.lerp(ambiente_restaurado, claridad_ambiental)
	luz_personaje.texture_scale = lerpf(_escala_halo_inicial, escala_halo_restaurado, recuperacion)
	luz_personaje.energy = lerpf(_energia_halo_inicial, energia_halo_restaurado, claridad_ambiental)
	luz_fogata.color = _color_fogata_inicial.lerp(Color.BLACK, claridad_ambiental)
