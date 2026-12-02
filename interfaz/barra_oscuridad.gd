extends CanvasLayer

const MARGEN_SUPERIOR: float = 16.0
const SEPARACION_INTERFAZ: float = 10.0
const ANCHO_MAXIMO: float = 280.0

## Control existente que puede ocupar el espacio superior de la pantalla.
@export var control_a_evitar: NodePath

@onready var _marco: PanelContainer = $Marco
@onready var _texto: Label = $Marco/Margen/Contenido/Texto
@onready var _barra: ProgressBar = $Marco/Margen/Contenido/Barra

var _control_existente: Control
var _capa_existente: CanvasLayer
var _transicion: Tween


func _ready() -> void:
	_barra.value_changed.connect(_actualizar_texto)
	_barra.set_value_no_signal(ProgresoOscuridad.obtener_oscuridad())
	_actualizar_texto(_barra.value)
	ProgresoOscuridad.progreso_actualizado.connect(_actualizar_progreso)
	get_viewport().size_changed.connect(_colocar_barra)

	if not control_a_evitar.is_empty():
		_control_existente = get_node(control_a_evitar) as Control
		_control_existente.item_rect_changed.connect(_colocar_barra)
		_control_existente.visibility_changed.connect(_colocar_barra)
		_capa_existente = _control_existente.get_canvas_layer_node()
		if _capa_existente != null:
			_capa_existente.visibility_changed.connect(_colocar_barra)

	_colocar_barra.call_deferred()


func _colocar_barra() -> void:
	if not is_inside_tree():
		return
	var ancho_pantalla := get_viewport().get_visible_rect().size.x
	_marco.size.x = minf(ANCHO_MAXIMO, ancho_pantalla - SEPARACION_INTERFAZ * 2.0)
	_marco.position = Vector2(floorf((ancho_pantalla - _marco.size.x) / 2.0), MARGEN_SUPERIOR)

	if _control_existente == null or not _control_existente.is_visible_in_tree():
		return
	if _capa_existente != null and not _capa_existente.visible:
		return
	var espacio_ocupado := _control_existente.get_global_rect()
	if _marco.get_rect().grow(SEPARACION_INTERFAZ).intersects(espacio_ocupado):
		_marco.position.y = ceilf(espacio_ocupado.end.y + SEPARACION_INTERFAZ)


func _actualizar_progreso(_anterior: float, oscuridad: float, _luz: float) -> void:
	if _transicion != null:
		_transicion.kill()
	if is_equal_approx(_barra.value, oscuridad):
		return
	_transicion = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_transicion.tween_property(_barra, "value", oscuridad, 0.8)


func _actualizar_texto(oscuridad: float) -> void:
	_texto.text = "Oscuridad del mundo  %d %%" % roundi(oscuridad)
