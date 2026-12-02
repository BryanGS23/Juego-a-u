extends CanvasLayer

@export var es_victoria: bool = true

@onready var _oscuridad_mundo: Label = $Pantalla/Centro/Panel/Margen/Contenido/OscuridadMundo


func _ready() -> void:
	if not es_victoria:
		$Pantalla/Fondo.color = Color(0.02, 0.01, 0.025, 0.7)
		$Pantalla/Centro/Panel/Margen/Contenido/Titulo.add_theme_color_override("font_color", Color("e59186"))
		$Pantalla/Centro/Panel/Margen/Contenido/Emblema.modulate = Color("c4645b")


func mostrar() -> void:
	if es_victoria:
		var oscuridad := ProgresoOscuridad.obtener_oscuridad()
		_oscuridad_mundo.text = "Oscuridad del mundo  %d %%" % roundi(oscuridad)
		_oscuridad_mundo.show()
	show()
	$Pantalla.modulate.a = 0.0
	var entrada := create_tween()
	entrada.tween_property($Pantalla, "modulate:a", 1.0, 0.5).set_trans(Tween.TRANS_SINE)
	if es_victoria:
		$Pantalla/Destellos.position = get_viewport().get_visible_rect().size / 2.0 - Vector2(0, 90)
		$Pantalla/Destellos.emitting = true
