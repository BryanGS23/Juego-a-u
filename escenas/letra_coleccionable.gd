extends Area2D

signal recogida(indice: int)

var indice: int
var letra: String
var significado: String = ""
var color := Color("efba65")
var recogida_ya := false

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	z_index = 5
	var forma := CollisionShape2D.new()
	var circulo := CircleShape2D.new()
	circulo.radius = 26.0
	forma.shape = circulo
	add_child(forma)
	var etiqueta := Label.new()
	etiqueta.text = letra
	etiqueta.position = Vector2(-22, -27)
	etiqueta.size = Vector2(44, 54)
	etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta.add_theme_font_size_override("font_size", 36)
	etiqueta.add_theme_color_override("font_color", Color("fff0b5"))
	add_child(etiqueta)
	var destino := Label.new()
	destino.text = significado
	destino.position = Vector2(-60, 30)
	destino.size.x = 120
	destino.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	destino.add_theme_font_size_override("font_size", 14)
	destino.add_theme_color_override("font_color", color)
	destino.add_theme_color_override("font_outline_color", Color("342037"))
	destino.add_theme_constant_override("outline_size", 4)
	add_child(destino)
	var gradiente := Gradient.new()
	gradiente.set_color(0, Color.WHITE)
	gradiente.set_color(1, Color(1, 1, 1, 0))
	var textura := GradientTexture2D.new()
	textura.gradient = gradiente
	textura.width = 128
	textura.height = 128
	textura.fill = GradientTexture2D.FILL_RADIAL
	textura.fill_from = Vector2(0.5, 0.5)
	textura.fill_to = Vector2(0.5, 0)
	var luz := PointLight2D.new()
	luz.texture = textura
	luz.color = Color("ffd88a")
	add_child(luz)
	body_entered.connect(_recoger)

func _draw() -> void:
	draw_circle(Vector2.ZERO, 27, Color("442638"))
	draw_arc(Vector2.ZERO, 27, 0, TAU, 32, color, 3)

func _recoger(cuerpo: Node2D) -> void:
	if recogida_ya or cuerpo != get_parent().get_node("JugadorLaberinto"):
		return
	recogida_ya = true
	recogida.emit(indice)
	queue_free()
