extends "res://escenas/aprendizaje_pueblo.gd"
## Presentación y pistas propias de los tres retos de naturaleza.

var _intentos: int = 0


func _ready() -> void:
	super._ready()
	var tema := preload("res://escenas/tema_cascadas.tres")
	$Interfaz/Pantalla.theme = tema
	$Notificaciones/Aviso.theme = tema
	$Interfaz/Pantalla/Fondo.color = Color(0.015, 0.07, 0.1, 0.8)
	get_node(CONTENIDO + "Continuar").text = "¡Aprendido! Seguir por el río"
	get_node(CONTENIDO + "Menu").hide()


func _actualizar_hud() -> void:
	super._actualizar_hud()
	for palabra: Dictionary in vocabulario.PALABRAS:
		if not palabra.id in resueltas:
			get_parent().get_node("HUDPueblo/Marco/Margen/Contenido/Objetivo").text = "Naturaleza · Busca letras de " + str(palabra.significado).to_upper() + "."
			return


func _unhandled_input(evento: InputEvent) -> void:
	if minijuego_abierto and evento.is_action_pressed("ui_cancel"):
		mensaje.text = "Completa la palabra para seguir explorando. ¡Puedes volver a intentarlo!"
		get_viewport().set_input_as_handled()


func _abrir_siguiente() -> void:
	var estaba_abierto := minijuego_abierto
	super._abrir_siguiente()
	if estaba_abierto or not minijuego_abierto:
		return
	_desordenar_banco()
	_intentos = 0
	var numero := 1
	for palabra: Dictionary in vocabulario.PALABRAS:
		if palabra.id == _actual.id:
			break
		numero += 1
	get_node(CONTENIDO + "Instruccion").text = "Naturaleza · Reto " + str(numero) + "/3 · " + str(_actual.letras.size()) + " letras\nOrdena las tarjetas o escribe. Puedes probar sin perder vidas."
	mensaje.text = "Piensa en el paisaje. " + _pista_del_paisaje()


func _desordenar_banco() -> void:
	var orden := ""
	for boton in banco.get_children():
		orden += boton.text.to_lower()
	if orden != str(_actual.respuesta):
		return
	# El azar puede producir la respuesta correcta. Intercambiar dos letras
	# distintas garantiza un reto incluso con ZA y con la E repetida de DEHE.
	var primero: Button = banco.get_child(0)
	for indice in range(1, banco.get_child_count()):
		var otro: Button = banco.get_child(indice)
		if otro.text != primero.text:
			banco.move_child(otro, 0)
			banco.move_child(primero, indice)
			return


func _pista_del_paisaje() -> String:
	match str(_actual.id):
		"za":
			return "Tiene raíces, tronco y hojas."
		"hai":
			return "Las plantas crecen en ella, junto a la orilla."
		"dehe":
			return "Fluye por el río y cae en las cascadas."
	return "Observa la naturaleza que te rodea."


func _comprobar() -> void:
	if not minijuego_abierto or _actual.id in resueltas:
		return
	_intentos += 1
	super._comprobar()
	if _actual.id in resueltas:
		return
	if _intentos == 1:
		mensaje.text = "¡Prueba otra vez! " + _pista_del_paisaje() + "\nEmpieza con " + str(_actual.letras[0]).to_upper() + "."
	elif _intentos == 2:
		mensaje.text = "Vas aprendiendo. Empieza con " + str(_actual.letras[0]).to_upper() + " y termina con " + str(_actual.letras[-1]).to_upper() + "."
