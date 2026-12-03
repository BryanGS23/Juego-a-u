extends Node2D

@export_node_path("Sprite2D") var ruta_fondo: NodePath = ^"AtardecerPixeladoSobreMontañasYDesierto"

@onready var fondo: Sprite2D = get_node(ruta_fondo)
@onready var camara: Camera2D = $Player/Camera2D

var area_visible: Rect2
var zoom_inicial: Vector2

func _ready() -> void:
	# Usar el fondo real permite conservar los limites si cambia su escala.
	area_visible = (fondo.global_transform * fondo.get_rect()).grow(-2.0)
	camara.limit_left = ceili(area_visible.position.x)
	camara.limit_top = ceili(area_visible.position.y)
	camara.limit_right = floori(area_visible.end.x)
	camara.limit_bottom = floori(area_visible.end.y)
	zoom_inicial = camara.zoom
	get_viewport().size_changed.connect(ajustar_encuadre)
	ajustar_encuadre()
	camara.reset_smoothing()

func ajustar_encuadre() -> void:
	# Si la ventana es mayor que el mapa, acercar lo necesario para no ver vacio.
	var pantalla := get_viewport_rect().size
	var ancho := float(camara.limit_right - camara.limit_left)
	var alto := float(camara.limit_bottom - camara.limit_top)
	var factor := maxf(1.0, maxf(
		pantalla.x / (ancho * zoom_inicial.x),
		pantalla.y / (alto * zoom_inicial.y)
	))
	camara.zoom = zoom_inicial * factor
