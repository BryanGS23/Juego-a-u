extends Button
## Controla la presentación y la selección de una tablilla.

signal seleccionada(tablilla: Button)

enum Estado { OCULTA, REVELADA, EMPAREJADA, BLOQUEADA }
enum Cara { IMAGEN, PALABRA }

const EntradaMemorama = preload("res://escenas/memorama/datos/entrada_memorama.gd")
const BRILLO_CURSOR := Color(1.12, 1.08, 1.02)

@export_range(0.05, 1.0, 0.01, "suffix:s") var duracion_volteo: float = 0.26

var entrada: EntradaMemorama
var cara: Cara
var estado: Estado = Estado.OCULTA
var _reverso: Texture2D

@onready var _visual: Control = $Visual
@onready var _textura: TextureRect = $Visual/Textura
@onready var _palabra: Label = $Visual/Palabra
@onready var _marco: Panel = $Visual/MarcoPareja


func configurar(datos: EntradaMemorama, tipo_cara: Cara, reverso: Texture2D) -> void:
	entrada = datos
	cara = tipo_cara
	_reverso = reverso
	if is_node_ready():
		_mostrar_cara(estado == Estado.REVELADA or estado == Estado.EMPAREJADA)


func _ready() -> void:
	pressed.connect(_al_pulsar)
	mouse_entered.connect(_actualizar_brillo)
	mouse_exited.connect(_actualizar_brillo)
	_visual.resized.connect(_centrar_pivote)
	_centrar_pivote()
	_mostrar_cara(false)


func revelar() -> void:
	if estado == Estado.OCULTA and entrada != null:
		await _voltear(true)


func ocultar() -> void:
	if estado == Estado.REVELADA:
		await _voltear(false)


func marcar_emparejada() -> void:
	if estado == Estado.REVELADA:
		estado = Estado.EMPAREJADA
		_marco.show()

func restaurar_emparejada() -> void:
	estado = Estado.EMPAREJADA
	disabled = true
	_mostrar_cara(true)
	_marco.show()


func _al_pulsar() -> void:
	if estado == Estado.OCULTA and entrada != null:
		seleccionada.emit(self)


func _voltear(mostrar_frente: bool) -> void:
	estado = Estado.BLOQUEADA
	disabled = true
	_actualizar_brillo()
	var mitad := duracion_volteo * 0.5
	var volteo := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	volteo.tween_property(_visual, "scale:x", 0.0, mitad)
	volteo.tween_callback(_mostrar_cara.bind(mostrar_frente))
	volteo.tween_property(_visual, "scale:x", 1.0, mitad)
	await volteo.finished
	estado = Estado.REVELADA if mostrar_frente else Estado.OCULTA
	disabled = mostrar_frente
	_actualizar_brillo()


func _mostrar_cara(mostrar_frente: bool) -> void:
	_textura.texture = entrada.ilustracion if mostrar_frente and cara == Cara.IMAGEN else _reverso
	_palabra.visible = mostrar_frente and cara == Cara.PALABRA
	if _palabra.visible:
		_palabra.text = entrada.palabra_hnahnu


func _centrar_pivote() -> void:
	_visual.pivot_offset = _visual.size * 0.5


func _actualizar_brillo() -> void:
	_visual.modulate = BRILLO_CURSOR if estado == Estado.OCULTA and is_hovered() else Color.WHITE
