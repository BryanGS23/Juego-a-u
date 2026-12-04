extends SceneTree
## Genera únicamente la ampliación editable de Cascadas.
const VOCABULARIO = preload("res://escenas/vocabulario_cascadas.gd")
var nivel := Node2D.new()
var indice := 0
func _initialize() -> void:
	nivel.name = "AmpliacionCascadas"
	call_deferred("construir")
func agregar(n: Node, padre: Node = nivel) -> void:
	padre.add_child(n)
	n.owner = nivel
func forma(padre: Node, medida: Vector2, posicion: Vector2 = Vector2.ZERO) -> void:
	var c := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = medida
	c.shape = r
	c.position = posicion
	agregar(c, padre)
func arte(pieza: String, posicion: Vector2, ancho: float, padre: Node = nivel) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://assets/images/pueblo/" + pieza + ".png")
	s.scale = Vector2.ONE * ancho / s.texture.get_width()
	s.position = posicion + Vector2(0, s.texture.get_height() * s.scale.y / 2)
	s.z_index = 2
	agregar(s, padre)
	return s
func plataforma(x: float, y: float, ancho: float) -> void:
	var b := StaticBody2D.new()
	b.name = "Isla" + str(indice)
	indice += 1
	b.position = Vector2(x,y)
	b.add_to_group("plataformas_cascadas", true)
	agregar(b)
	forma(b, Vector2(ancho,24),Vector2(0,12))
	if indice % 3 == 1 and indice != 16:
		var farol := arte("farol", Vector2(-ancho / 2 + 30, -82.8), 52.2, b)
		farol.z_index = 1
		var luz := PointLight2D.new()
		luz.name = "LuzPuente"
		luz.position = Vector2(-ancho / 2 + 42, -40)
		luz.texture = preload("res://personaje/degradado_luz.tres")
		luz.texture_scale = 1.5
		luz.energy = 0.45
		luz.color = Color(1, 0.86, 0.64)
		luz.shadow_enabled = false
		luz.add_to_group("luces_pueblo", true)
		agregar(luz, b)
	var de_piedra := indice % 5 == 0
	# Repetir tablas mantiene sus proporciones y una superficie continua.
	var inicio := -ancho/2
	while inicio < ancho/2:
		var medida := minf(150, ancho/2-inicio)
		var tablas := Sprite2D.new()
		tablas.texture = preload("res://escenas/textura_tablas_cascadas.tres")
		if de_piedra:
			tablas.texture = preload("res://escenas/textura_piedra_cascadas.tres")
		tablas.centered = false
		tablas.position = Vector2(inicio, 0)
		tablas.scale = Vector2.ONE * medida / tablas.texture.get_width()
		tablas.z_index = 2
		agregar(tablas, b)
		inicio += medida
	for lado in [-1,1]:
		var altura := 24.0
		while altura < 820 - y:
			var poste := Sprite2D.new()
			poste.texture = preload("res://escenas/textura_poste_cascadas.tres")
			poste.centered = false
			poste.position = Vector2(lado * (ancho / 2 - 24) - 9, altura)
			poste.z_index = -1
			poste.modulate = Color(0.72, 0.78, 0.72)
			agregar(poste, b)
			altura += 64
		var union := Line2D.new()
		union.width = 3
		union.default_color = Color("b69a63")
		var px: float = lado * (ancho / 2 - 24)
		union.points = PackedVector2Array([Vector2(px - 13, 28), Vector2(px + 13, 28), Vector2(px - 13, 35), Vector2(px + 13, 35)])
		union.z_index = 3
		agregar(union, b)
		# Vegetación bajo la superficie transitable, dejando libre el aterrizaje.
		var musgo := arte("arbusto", Vector2(px, 27), 46, b)
		musgo.modulate = Color(0.6, 0.78, 0.63, 0.85)
		musgo.z_index = 1
	var borde := Line2D.new()
	borde.width = 3
	borde.default_color = Color("d0ad68")
	borde.points = PackedVector2Array([Vector2(-ancho / 2 + 4, 2), Vector2(ancho / 2 - 4, 2)])
	borde.z_index = 3
	agregar(borde, b)
	# Cuerda y enredaderas cuelgan bajo el puente, fuera del paso.
	var cuerda := Line2D.new()
	cuerda.width = 2
	cuerda.default_color = Color("8c805b")
	cuerda.points = PackedVector2Array([Vector2(-ancho / 2 + 24, 40), Vector2(0, 70), Vector2(ancho / 2 - 24, 40)])
	cuerda.z_index = -1
	agregar(cuerda, b)
	for lado in [-1, 1]:
		var px: float = lado * (ancho / 2 - 24)
		var enredadera := Line2D.new()
		enredadera.width = 3
		enredadera.default_color = Color("527c4a")
		enredadera.points = PackedVector2Array([Vector2(px, 32), Vector2(px + 6, 62), Vector2(px - 4, 96), Vector2(px + 4, 130)])
		enredadera.z_index = 1
		agregar(enredadera, b)
		for hoja in range(4):
			var follaje := Polygon2D.new()
			follaje.position = Vector2(px, 49 + hoja * 23)
			var sentido := 1 if hoja % 2 == 0 else -1
			follaje.polygon = PackedVector2Array([Vector2.ZERO, Vector2(sentido * 12, -5), Vector2(sentido * 16, 2), Vector2(sentido * 5, 6)])
			follaje.color = Color("74934d")
			follaje.z_index = 1
			agregar(follaje, b)
func peligro(x: float, y: float, movil: bool = false) -> void:
	var a := Area2D.new()
	a.name = "TroncoMovil" if movil else "Pinchos"
	a.set_script(load("res://escenas/peligro_pueblo.gd"))
	a.collision_layer = 0
	a.collision_mask = 1
	a.add_to_group("peligros_pueblo",true)
	a.position = Vector2(x,y)
	a.descripcion = "Tronco con pinchos" if movil else "Pinchos sobre el puente"
	if movil:
		a.desplazamiento = Vector2(30,0)
		a.periodo = 4.0
	agregar(a)
	forma(a,Vector2(70,30),Vector2(0,-15))
	var visual := arte("pinchos",Vector2(0,-42),90,a)
	visual.name = "Visual"
func construir() -> void:
	var original = load("res://escenas/cascadas.tscn").instantiate()
	var fondo: Sprite2D = original.get_child(0)
	for x in [-4400,-8800]:
		var s := Sprite2D.new()
		s.texture = fondo.texture
		s.scale = fondo.scale
		s.position = Vector2(x,11)
		s.z_index = -20
		s.light_mask = 1
		s.modulate = Color(0.66, 0.76, 0.84)
		s.add_to_group("fondos_cascadas", true)
		agregar(s)
	original.free()
	for i in range(20):
		var x := -2500.0-i*400
		var alturas := [580.0,420.0,520.0,320.0]
		var y: float = alturas[i%4]
		plataforma(x,y,320 if i<8 else 280)
		if i in [3,7,11,15]:
			peligro(x+115,y)
		if i == 13:
			peligro(x+115,y-10,true)
	plataforma(-10600,520,650)
	# Agua continua bajo las nuevas islas, con aviso visual del propio río.
	var agua := Area2D.new()
	agua.name = "RioProfundo"
	agua.set_script(load("res://escenas/peligro_pueblo.gd"))
	agua.add_to_group("peligros_pueblo",true)
	agua.collision_layer = 0
	agua.collision_mask = 1
	agregar(agua)
	forma(agua,Vector2(9000,100),Vector2(-6500,810))
	for dato in [[-2900,420],[-5700,580],[-8500,320]]:
		var punto = load("res://escenas/checkpoint_cascadas.tscn").instantiate()
		punto.position = Vector2(dato[0],dato[1])
		punto.reaparicion = punto.position-Vector2(0,65)
		punto.add_to_group("checkpoints_pueblo",true)
		agregar(punto)
	for palabra: Dictionary in VOCABULARIO.PALABRAS:
		for i in palabra.lugares.size():
			var letra = load("res://escenas/letra_cascadas.tscn").instantiate()
			letra.name = "Letra_"+str(palabra.id)+"_"+str(palabra.orden[i])
			letra.palabra_id = palabra.id
			letra.indice = palabra.orden[i]
			letra.position = palabra.lugares[i]
			agregar(letra)
	for x in [-11000,2260]:
		var pared := StaticBody2D.new()
		pared.position = Vector2(x,0)
		agregar(pared)
		forma(pared,Vector2(50,4000))
	var escena := PackedScene.new()
	escena.pack(nivel)
	var resultado := ResourceSaver.save(escena,"res://escenas/ampliacion_cascadas.tscn")
	print("Ampliación guardada ",resultado)
	nivel.free()
	quit(resultado)
