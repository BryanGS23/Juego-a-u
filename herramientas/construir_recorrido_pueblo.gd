extends SceneTree
## Genera una escena editable, no construye el nivel durante la partida.
## El recorrido se valida con la configuracion del jugador en pueblo.tscn.

var nivel := Node2D.new()
var indice: int = 0
const PELIGRO = preload("res://escenas/peligro_pueblo.gd")
const CHECKPOINT = preload("res://escenas/checkpoint_pueblo.tscn")
const LETRA = preload("res://escenas/letra_pueblo.tscn")
const VOCABULARIO = preload("res://escenas/vocabulario_pueblo.gd")

func _initialize() -> void:
	nivel.name = "RecorridoPueblo"
	call_deferred("construir")

func agregar(nodo: Node, padre: Node = nivel) -> Node:
	padre.add_child(nodo)
	nodo.owner = nivel
	return nodo

func nombre(prefijo: String) -> String:
	indice += 1
	return prefijo + str(indice)

func textura(pieza: String) -> Texture2D:
	return load("res://assets/images/pueblo/" + pieza + ".png")

func arte(pieza: String, x: float, base: float, ancho: float, capa: int = 3, padre: Node = nivel) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.name = nombre(pieza.capitalize())
	sprite.texture = textura(pieza)
	var escala := ancho / sprite.texture.get_width()
	sprite.scale = Vector2.ONE * escala
	sprite.position = Vector2(x, base - sprite.texture.get_height() * escala / 2.0)
	sprite.z_index = capa
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	agregar(sprite, padre)
	return sprite

func rectangulo(posicion: Vector2, medida: Vector2, color: Color, capa: int, padre: Node = nivel) -> Polygon2D:
	var dibujo := Polygon2D.new()
	dibujo.name = nombre("Detalle")
	dibujo.position = posicion
	dibujo.polygon = PackedVector2Array([Vector2.ZERO, Vector2(medida.x, 0), medida, Vector2(0, medida.y)])
	dibujo.color = color
	dibujo.z_index = capa
	agregar(dibujo, padre)
	return dibujo

func colision(padre: Node, posicion: Vector2, medida: Vector2, unidireccional: bool = false) -> void:
	var forma := RectangleShape2D.new()
	forma.size = medida
	var nodo := CollisionShape2D.new()
	nodo.name = "CollisionShape2D"
	nodo.shape = forma
	nodo.position = posicion
	nodo.one_way_collision = unidireccional
	agregar(nodo, padre)

func suelo(desde: float, hasta: float) -> void:
	var cuerpo := StaticBody2D.new()
	cuerpo.name = nombre("Calle")
	cuerpo.position = Vector2((desde + hasta) / 2, 206)
	cuerpo.add_to_group("suelo_pueblo", true)
	agregar(cuerpo)
	colision(cuerpo, Vector2(0, 100), Vector2(hasta - desde, 200))
	rectangulo(Vector2(desde, 206), Vector2(hasta - desde, 500), Color("302b2d"), 2)
	# La superficie se repite a escala uniforme, sin estirar los adoquines.
	var tramo := desde
	while tramo < hasta:
		var ancho := minf(240, hasta - tramo)
		var piedra := textura("piedra")
		var escala := 240.0 / piedra.get_width()
		for fila in 2:
			var sprite := Sprite2D.new()
			sprite.name = nombre("Cimiento")
			sprite.texture = piedra
			sprite.centered = false
			sprite.scale = Vector2.ONE * escala
			sprite.position = Vector2(tramo, 206 + fila * piedra.get_height() * escala)
			sprite.region_enabled = true
			sprite.region_rect = Rect2(0, 0, ancho / escala, piedra.get_height())
			sprite.z_index = 3
			sprite.modulate = Color(0.85, 0.77, 0.64, 1) if fila == 0 else Color(0.58, 0.55, 0.52, 1)
			agregar(sprite)
		tramo += ancho

func objeto_solido(pieza: String, x: float, ancho: float) -> void:
	var sprite := arte(pieza, x, 206, ancho, 5)
	var alto := sprite.texture.get_height() * sprite.scale.y
	var cuerpo := StaticBody2D.new()
	cuerpo.name = nombre("Obstaculo")
	cuerpo.position = Vector2(x, 206 - alto)
	agregar(cuerpo)
	colision(cuerpo, Vector2(0, alto / 2), Vector2(ancho * 0.88, alto))

func plataforma(x: float, y: float, ancho: float, pieza: String = "pasarela", pilares: bool = true) -> void:
	var cuerpo := StaticBody2D.new()
	cuerpo.name = nombre("Plataforma")
	cuerpo.position = Vector2(x, y)
	cuerpo.add_to_group("plataformas_pueblo", true)
	agregar(cuerpo)
	colision(cuerpo, Vector2(0, 10), Vector2(ancho - 8, 20), true)
	arte(pieza, x, y + ancho * textura(pieza).get_height() / textura(pieza).get_width(), ancho, 4)
	if pilares:
		for lado in [-1, 1]:
			var px: float = x + lado * (ancho / 2 - 17)
			rectangulo(Vector2(px - 7, y + 35), Vector2(14, 206 - y - 35), Color("68432d"), 1)
			rectangulo(Vector2(px - 3, y + 35), Vector2(3, 206 - y - 35), Color("b98247"), 1)

func luz(x: float, y: float, energia: float = 0.25, radio: float = 190) -> PointLight2D:
	var punto := PointLight2D.new()
	punto.name = nombre("FarolLuz")
	punto.position = Vector2(x, y)
	punto.texture = load("res://personaje/degradado_luz.tres")
	punto.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	punto.texture_scale = radio / 256.0
	punto.color = Color(1, 0.73, 0.4)
	punto.energy = energia
	punto.add_to_group("luces_pueblo", true)
	agregar(punto)
	return punto

func farol(x: float) -> void:
	arte("farol", x, 206, 76, 3)
	luz(x + 19, 105)

func cartel(x: float, titulo: String, texto: String, y: float = -245) -> void:
	var label := Label.new()
	label.name = nombre("Cartel")
	label.position = Vector2(x - 185, y)
	label.size = Vector2(370, 90)
	label.text = titulo + "\n" + texto
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 19)
	label.add_theme_color_override("font_color", Color("f5dc9b"))
	label.add_theme_color_override("font_shadow_color", Color("10141c"))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	var material := CanvasItemMaterial.new()
	material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	label.material = material
	label.z_index = 7
	agregar(label)

func peligro(x: float, y: float, medida: Vector2, descripcion: String, pieza: String = "", ancho: float = 0) -> Area2D:
	var area := Area2D.new()
	area.name = nombre("Peligro")
	area.position = Vector2(x, y)
	area.collision_layer = 0
	area.collision_mask = 1
	area.set_script(PELIGRO)
	area.set("descripcion", descripcion)
	area.add_to_group("peligros_pueblo", true)
	agregar(area)
	colision(area, Vector2.ZERO, medida)
	if not pieza.is_empty():
		var sprite := arte(pieza, 0, medida.y / 2, ancho, 6, area)
		sprite.name = "Visual"
		var material := CanvasItemMaterial.new()
		material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		sprite.material = material
	return area

func pinchos(x: float, ancho: float) -> void:
	# El Area queda dentro de las puntas, no incluye la base ni los margenes.
	var alto := ancho * textura("pinchos").get_height() / textura("pinchos").get_width()
	var trampa := peligro(x, 206 - alto / 2, Vector2(ancho - 24, alto - 16), "Pinchos", "pinchos", ancho)
	trampa.get_node("Visual").position.y += 8.0

func hueco(desde: float, hasta: float) -> void:
	var vacio := rectangulo(Vector2(desde, 206), Vector2(hasta - desde, 1000), Color("080e1b"), 4)
	var material := CanvasItemMaterial.new()
	material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	vacio.material = material
	for x in [desde - 8, hasta + 8]:
		arte("cerca", x, 206, 65, 5)
		luz(x, 170, 0.12, 120)
	peligro((desde + hasta) / 2, 650, Vector2(hasta - desde - 20, 650), "Caida al pozo")

func fondo_continuado() -> void:
	var imagen: Texture2D = load("res://assets/Atardecer pixelado sobre montañas y desierto.png")
	var escala := 2.202381
	for i in [1, 2]:
		var fondo := Sprite2D.new()
		fondo.name = "FondoExtension" + str(i)
		fondo.texture = imagen
		fondo.scale = Vector2.ONE * escala
		fondo.position = Vector2(11.000001 + imagen.get_width() * escala * i, -268.00003)
		fondo.flip_h = i % 2 == 1
		fondo.z_index = -10
		agregar(fondo)

func puente(desde: float, hasta: float, altura: float) -> void:
	var centro := (desde + hasta) / 2.0
	hueco(desde, hasta)
	plataforma(centro, -190, hasta - desde + 50)
	plataforma(centro, altura, 180, "pasarela", false)
	for lado in [-1, 1]:
		var cadena := Line2D.new()
		cadena.name = nombre("CadenaNueva")
		cadena.points = PackedVector2Array([Vector2(centro + lado * 60, -190), Vector2(centro + lado * 60, altura)])
		cadena.width = 3
		cadena.default_color = Color("7e7b68")
		cadena.z_index = 1
		agregar(cadena)

func brasero(x: float, periodo: float, duracion: float) -> void:
	var fuego := peligro(x, 167, Vector2(58, 78), "Brasero encendido", "brasero", 84)
	fuego.get_node("CollisionShape2D").position.y = -30
	fuego.get_node("CollisionShape2D").shape.size = Vector2(50, 60)
	fuego.set("intermitente", true)
	fuego.set("periodo", periodo)
	fuego.set("duracion_activa", duracion)
	var llama := PointLight2D.new()
	llama.name = "Luz"
	llama.texture = load("res://personaje/degradado_luz.tres")
	llama.color = Color(1, 0.45, 0.12)
	llama.texture_scale = 0.8
	llama.energy = 0.35
	llama.add_to_group("luces_pueblo", true)
	agregar(llama, fuego)

func tronco_movil(x: float, amplitud: float, periodo: float) -> void:
	var movil := peligro(x, 112, Vector2(115, 54), "Tronco espinado movil", "tronco", 140)
	movil.get_node("CollisionShape2D").position.y = -20
	movil.get_node("CollisionShape2D").shape.size = Vector2(115, 94)
	movil.set("desplazamiento", Vector2(amplitud, 0))
	movil.set("periodo", periodo)
	arte("pinchos", 0, -20, 118, 7, movil)
	var rail := Line2D.new()
	rail.name = nombre("GuiaTrampa")
	rail.points = PackedVector2Array([Vector2(x - amplitud - 30, 112), Vector2(x + amplitud + 30, 112)])
	rail.width = 4
	rail.default_color = Color("b36853")
	rail.z_index = 0
	agregar(rail)

func punto_seguro(x: float) -> void:
	var punto := CHECKPOINT.instantiate()
	punto.name = nombre("PuntoSeguro")
	punto.position = Vector2(x, 206)
	punto.reaparicion = Vector2(x, 156)
	punto.add_to_group("checkpoints_pueblo", true)
	agregar(punto)
	for hijo in punto.get_children():
		hijo.owner = punto

func letras_del_recorrido() -> void:
	for datos: Dictionary in VOCABULARIO.PALABRAS:
		for i in datos.lugares.size():
			var letra := LETRA.instantiate()
			letra.name = "Letra_" + str(datos.id) + "_" + str(datos.orden[i])
			letra.palabra_id = str(datos.id)
			letra.indice = int(datos.orden[i])
			letra.position = datos.lugares[i]
			agregar(letra)

func ampliacion() -> void:
	fondo_continuado()
	for tramo in [Vector2(3300, 3980), Vector2(4280, 5050), Vector2(5390, 6320), Vector2(6610, 7280), Vector2(7600, 8680), Vector2(8980, 9920), Vector2(10220, 11120)]:
		suelo(tramo.x, tramo.y)
	for tramo in [Vector2(3020, 3300), Vector2(3980, 4280), Vector2(5050, 5390), Vector2(6320, 6610), Vector2(7280, 7600), Vector2(8680, 8980), Vector2(9920, 10220)]:
		puente(tramo.x, tramo.y, 25)
	for datos in [Vector3(2660, 40, 240), Vector3(3540, -60, 220), Vector3(3900, -140, 180), Vector3(4530, -110, 230), Vector3(4890, 10, 220), Vector3(5600, -40, 220), Vector3(5900, -140, 180), Vector3(6250, -30, 200), Vector3(6810, -90, 220), Vector3(7180, -160, 170), Vector3(7840, -60, 240), Vector3(8230, -100, 220), Vector3(8590, 0, 210), Vector3(9210, -100, 200), Vector3(9560, -160, 160), Vector3(9820, -40, 210), Vector3(10420, -80, 240), Vector3(10800, 0, 220)]:
		plataforma(datos.x, datos.y, datos.z)
	# La plaza permite descansar antes de entrar en los retos nuevos.
	arte("fuente", 2440, 206, 180, 1)
	arte("pozo", 2780, 206, 120, 1)
	arte("carreta", 2660, 206, 210, 2)
	objeto_solido("caja", 2520, 70)
	arte("casa_madera", 3500, 206, 270, 0)
	arte("casa_piedra", 3820, 206, 230, 0)
	arte("carreta", 4350, 206, 180, 2)
	arte("casa_madera", 4530, 206, 290, 0)
	arte("pozo", 4970, 206, 100, 2)
	arte("arbol", 5520, 206, 250, 1)
	arte("arbol", 6150, 206, 200, 0)
	objeto_solido("tronco", 5800, 130)
	arte("arbusto", 6260, 206, 110, 2)
	arte("casa_piedra", 6840, 206, 270, 0)
	objeto_solido("barril", 7100, 70)
	arte("casa_piedra", 7840, 206, 290, 0)
	arte("carreta", 8390, 206, 200, 1)
	arte("arbol", 8530, 206, 200, 1)
	arte("casa_madera", 9210, 206, 270, 0)
	arte("casa_piedra", 9740, 206, 240, 0)
	arte("pozo", 10310, 206, 120, 2)
	arte("fuente", 10650, 206, 170, 1)
	arte("arbol", 11070, 206, 160, 1)
	arte("piedra", 10980, 220, 140, 3)
	for x in [3550, 4560, 6970, 9250]:
		pinchos(x, 140)
	brasero(4790, 3.6, 1.5)
	brasero(8070, 4.6, 2.1)
	tronco_movil(6000, 110, 4.2)
	tronco_movil(9430, 120, 4.0)
	for x in [2390, 2830, 3370, 3740, 4390, 4930, 5470, 6180, 6690, 7160, 7710, 8480, 9060, 9660, 10360, 11060]:
		farol(x)
	for x in [2250, 5700, 8300]:
		punto_seguro(x)
	cartel(2440, "PLAZA DE LA FUENTE", "Pasa junto al farol para guardar tu avance.", -230)
	cartel(3670, "MERCADO ELEVADO", "El camino alto evita las trampas de la calle.", -330)
	cartel(5980, "PUENTES DEL BOSQUE", "Ajusta la caida sobre las pasarelas.", -330)
	cartel(8080, "PATIO DE LOS HORNOS", "Observa el fuego antes de avanzar.", -330)
	cartel(10720, "SANTUARIO DE LA GEMA", "La luz del pueblo esta cerca.", -280)

func construir() -> void:
	for tramo in [Vector2(-2280, -1040), Vector2(-800, 160), Vector2(420, 1120), Vector2(1440, 3020)]:
		suelo(tramo.x, tramo.y)
	for tramo in [Vector2(-1040, -800), Vector2(160, 420), Vector2(1120, 1440)]:
		hueco(tramo.x, tramo.y)
		# Portico alto que sostiene las cadenas de cada puente colgante.
		plataforma((tramo.x + tramo.y) / 2, -310, tramo.y - tramo.x + 50)
	# Cinco hitos visuales, con variedad sin llenar el camino de decoracion.
	arte("casa_madera", -1960, 206, 255, 0)
	arte("pozo", -2135, 206, 100, 3)
	arte("arbol", -2240, 206, 180, 1)
	arte("arbusto", -1830, 206, 85, 3)
	objeto_solido("caja", -1730, 75)
	objeto_solido("barril", -1510, 68)
	objeto_solido("cerca", -1250, 100)
	arte("casa_piedra", -1350, 206, 250, 0)
	arte("casa_madera", -530, 206, 280, 0)
	arte("carreta", -330, 206, 190, 4)
	var carreta := StaticBody2D.new()
	carreta.name = "CarretaJugable"
	carreta.position = Vector2(-330, 130)
	agregar(carreta)
	colision(carreta, Vector2(0, 12), Vector2(175, 24), true)
	objeto_solido("tronco", -100, 140)
	arte("casa_piedra", 550, 206, 310, 0)
	objeto_solido("caja", 470, 80)
	arte("arbol", 1000, 206, 220, 0)
	arte("carreta", 1680, 206, 155, 1)
	arte("casa_madera", 1870, 206, 240, 0)
	arte("fuente", 2030, 206, 150, 3)
	arte("arbusto", 2220, 206, 100, 4)
	arte("piedra", 2130, 220, 130, 3)
	for datos in [Vector3(-1370, -30, 250), Vector3(-940, 40, 150), Vector3(-530, -60, 240), Vector3(-170, -170, 210), Vector3(190, -70, 190), Vector3(530, -190, 200), Vector3(920, -90, 210), Vector3(1270, 10, 150), Vector3(1560, -130, 150), Vector3(1780, -20, 190)]:
		plataforma(datos.x, datos.y, datos.z, "pasarela", datos.x not in [-940.0, 190.0, 1270.0])
	# Los puentes tienen cadenas visibles, no se confunden con suelo invisible.
	for x in [-940, 190, 1270]:
		for lado in [-1, 1]:
			var cadena := Line2D.new()
			cadena.name = nombre("Cadena")
			cadena.points = PackedVector2Array([Vector2(x + lado * 55, -310), Vector2(x + lado * 55, -70 if x == 190 else (40 if x == -940 else 10))])
			cadena.width = 3
			cadena.default_color = Color("7e7b68")
			cadena.z_index = 0
			agregar(cadena)
	pinchos(-655, 145)
	pinchos(1510, 140)
	brasero(780, 4.0, 1.8)
	tronco_movil(1650, 85, 3.6)
	for x in [-2150, -1620, -850, -380, 450, 1060, 1460, 1930]:
		farol(x)
	ampliacion()
	letras_del_recorrido()
	for x in [-2260, 11100]:
		var borde := StaticBody2D.new()
		borde.name = nombre("LimitePueblo")
		borde.position = Vector2(x, -400)
		agregar(borde)
		colision(borde, Vector2.ZERO, Vector2(20, 1600))
		arte("arbol", x, 206, 120, 5)
	peligro(4400, 850, Vector2(15000, 100), "Caida fuera del escenario")
	cartel(-1990, "01  ENTRADA", "A / D o flechas  •  Espacio para saltar", -170)
	cartel(-1280, "02  CALLES DEL PUEBLO", "Salta las cajas. Cuidado con los pinchos.", -320)
	cartel(-180, "03  TEJADOS Y PASARELAS", "Suelta la direccion para ajustar el aterrizaje.", -330)
	cartel(1050, "04  SECTOR PELIGROSO", "El brasero se apaga. Espera o salta.", -340)
	var escena := PackedScene.new()
	var resultado := escena.pack(nivel)
	if resultado == OK:
		resultado = ResourceSaver.save(escena, "res://escenas/recorrido_pueblo.tscn")
	print("RECORRIDO GUARDADO: ", resultado, " nodos ", nivel.get_child_count())
	nivel.free()
	quit(0 if resultado == OK else 1)
