extends SceneTree
## Ejecutar una sola vez con --headless --script para extraer el atlas original.

func _initialize() -> void:
	var atlas := Image.load_from_file("res://assets/images/pueblo_atlas.png")
	print("ATLAS ", atlas.get_size(), " esquina ", atlas.get_pixel(0, 0), " centro celda ", atlas.get_pixel(160, 400))
	DirAccess.make_dir_recursive_absolute("res://assets/images/pueblo")
	var nombres := ["casa_madera", "casa_piedra", "carreta", "pozo", "caja", "barril", "cerca", "tronco", "pasarela", "piedra", "pinchos", "farol", "arbusto", "arbol", "fuente", "brasero"]
	# Limites observados del atlas final; sus filas no son equidistantes.
	var filas := [0, 390, 650, 970, atlas.get_height()]
	for i in nombres.size():
		var fila: int = i / 4
		var izquierda: int = (i % 4) * atlas.get_width() / 4
		var derecha: int = ((i % 4) + 1) * atlas.get_width() / 4
		var pieza := atlas.get_region(Rect2i(izquierda, filas[fila], derecha - izquierda, filas[fila + 1] - filas[fila]))
		# El atlas generado puede contener pixeles residuales casi transparentes.
		var minimo := Vector2i(pieza.get_width(), pieza.get_height())
		var maximo := Vector2i.ZERO
		for y in pieza.get_height():
			for x in pieza.get_width():
				if pieza.get_pixel(x, y).a > 0.6:
					minimo = minimo.min(Vector2i(x, y))
					maximo = maximo.max(Vector2i(x, y))
		pieza = pieza.get_region(Rect2i(minimo, maximo - minimo + Vector2i.ONE))
		var error := pieza.save_png("res://assets/images/pueblo/" + nombres[i] + ".png")
		if error != OK:
			push_error("No se pudo guardar: " + nombres[i])
			quit(1)
			return
		print(nombres[i], " ", pieza.get_size())
	quit()
