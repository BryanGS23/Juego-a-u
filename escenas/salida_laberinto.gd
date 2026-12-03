extends Area2D

signal utilizada

var jugador: CharacterBody2D
var abierta := false
var permite_entrada := false
var cerca := false
var viajando := false
var apertura := 0.0:
	set(valor):
		apertura = valor
		queue_redraw()

@onready var luz: PointLight2D = $Luz
@onready var aviso: Label = $Aviso

func _ready() -> void:
	body_entered.connect(func(cuerpo: Node2D) -> void:
		if cuerpo == jugador:
			cerca = true
	)
	body_exited.connect(func(cuerpo: Node2D) -> void:
		if cuerpo == jugador:
			cerca = false
	)

func _process(_delta: float) -> void:
	if abierta:
		aviso.text = "E · Volver al pueblo" if cerca and permite_entrada else "SALIDA AL PUEBLO"
		aviso.modulate = Color("a8edcf")
	else:
		aviso.text = "Completa las tres palabras" if cerca else "SALIDA · CERRADA"

func abrir_instantaneamente() -> void:
	apertura = 1.0
	abierta = true
	permite_entrada = true
	luz.energy = 0.7

func abrir_animada() -> void:
	var movimiento := create_tween().set_parallel(true)
	movimiento.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	movimiento.tween_property(self, "apertura", 1.0, 0.9)
	movimiento.tween_property(luz, "energy", 0.7, 0.9)
	await movimiento.finished
	abierta = true

func _unhandled_input(evento: InputEvent) -> void:
	if not abierta or not permite_entrada or not cerca or viajando:
		return
	if evento.is_action_pressed("interactuar") and not evento.is_echo():
		get_viewport().set_input_as_handled()
		viajando = true
		get_parent().guardar_progreso()
		var resultado := get_tree().change_scene_to_file("res://escenas/pueblo_nivel_1.tscn")
		if resultado != OK:
			viajando = false
			push_error("No se pudo volver al pueblo: " + error_string(resultado))
		else:
			utilizada.emit()

func _draw() -> void:
	# Marco de piedra escalonado y hojas que giran hacia las bisagras.
	draw_rect(Rect2(-67, -91, 134, 140), Color("201f32"))
	draw_rect(Rect2(-44, -77, 88, 118), Color("112d38"))
	var ancho := 42.0 * (1.0 - apertura)
	for lado in [-1, 1]:
		var x := -42.0 if lado == -1 else 42.0 - ancho
		if ancho > 0.1:
			draw_rect(Rect2(x, -72, ancho, 111), Color("573d43"))
			draw_rect(Rect2(x + 2, -69, maxf(0, ancho - 4), 105), Color("876047"))
			for numero in range(1, 4):
				var tabla := x + ancho * numero / 4.0
				draw_line(Vector2(tabla, -68), Vector2(tabla, 35), Color("49323b"), 2)
			if ancho > 10:
				draw_rect(Rect2(x + ancho * 0.5 - 3, -11, 6, 9), Color("e9be70"))
	for lado in [-1, 1]:
		var x := -64.0 if lado == -1 else 43.0
		for fila in range(5):
			var color := Color("666b7c") if fila % 2 == 0 else Color("52566b")
			draw_rect(Rect2(x, -77 + fila * 24, 21, 22), color)
			draw_rect(Rect2(x + 2, -75 + fila * 24, 17, 3), Color("9494a0"))
	draw_rect(Rect2(-48, -94, 96, 19), Color("747789"))
	draw_rect(Rect2(-32, -105, 64, 13), Color("666b7c"))
	draw_rect(Rect2(-27, -103, 54, 3), Color("aaa3a4"))
	draw_rect(Rect2(-70, 39, 140, 11), Color("606276"))
	draw_rect(Rect2(-65, 40, 130, 3), Color("a49b91"))
	var runa := Color("edc078") if abierta or apertura > 0.0 else Color("795a50")
	for x in [-23, 0, 23]:
		draw_rect(Rect2(x - 3, -88, 6, 8), runa)
	if apertura > 0.0:
		var resplandor := Color(0.36, 0.84, 0.76, apertura * 0.55)
		draw_colored_polygon(PackedVector2Array([Vector2(0, -50), Vector2(19, -27), Vector2(0, -4), Vector2(-19, -27)]), resplandor)
		draw_rect(Rect2(-3, -32, 6, 10), Color(0.9, 0.85, 0.48, apertura))
