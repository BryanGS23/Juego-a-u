extends Node2D

signal victoria_completada
signal muerte_activada

var victoria: bool = false
var muerto: bool = false
var _cambiando: bool = false

const BOTONES = "Pantalla/Centro/Panel/Margen/Contenido/Botones/"
const INICIO = Vector2(1783.7458, 545.16693)
const REAPARICION_PENDIENTE = "reaparicion_cascadas"

var punto_reaparicion: Vector2 = INICIO

@onready var jugador: CharacterBody2D = $Player
@onready var gema: Area2D = $GemaVictoria
@onready var panel: CanvasLayer = $VictoriaPueblo
@onready var derrota: CanvasLayer = $DerrotaPueblo
@onready var aprendizaje: Node = $AprendizajePueblo
@onready var reintentar: Button = panel.get_node(BOTONES + "Reintentar")
@onready var continuar: Button = panel.get_node(BOTONES + "Continuar")
@onready var menu: Button = panel.get_node(BOTONES + "Menu")


func _ready() -> void:
	get_child(0).add_to_group("fondos_cascadas")
	gema.recogida.connect(_al_recoger_gema)
	panel.get_node("Pantalla/Centro/Panel/Margen/Contenido/Mensaje").text = "¡Aprendiste las palabras y devolviste la luz a las cascadas!"
	reintentar.pressed.connect(_reintentar)
	continuar.pressed.connect(_continuar)
	menu.pressed.connect(_menu)
	aprendizaje.menu_solicitado.connect(_menu)
	aprendizaje.exploracion_reanudada.connect(_al_reanudar_exploracion)
	derrota.get_node(BOTONES + "Reintentar").pressed.connect(_reintentar)
	derrota.get_node(BOTONES + "Menu").pressed.connect(_menu)
	for peligro in get_tree().get_nodes_in_group("peligros_pueblo"):
		if is_ancestor_of(peligro):
			peligro.contacto.connect(morir)
	if not get_tree().has_meta(REAPARICION_PENDIENTE):
		var guardado := Partida.estado_nivel("cascadas")
		if not guardado.is_empty() and guardado.get("posicion") is Vector2 and guardado.get("aprendizaje") is Dictionary:
			get_tree().set_meta(REAPARICION_PENDIENTE, guardado)
	if get_tree().has_meta(REAPARICION_PENDIENTE):
		var estado: Variant = get_tree().get_meta(REAPARICION_PENDIENTE)
		get_tree().remove_meta(REAPARICION_PENDIENTE)
		if estado is Dictionary:
			punto_reaparicion = estado.get("posicion", INICIO)
			aprendizaje.cargar_estado(estado.get("aprendizaje", {}))
		elif estado is Vector2:
			punto_reaparicion = estado
		jugador.position = punto_reaparicion
		jugador.get_node("Camera2D").reset_smoothing()
	for punto in get_tree().get_nodes_in_group("checkpoints_pueblo"):
		if is_ancestor_of(punto):
			punto.alcanzado.connect(_al_checkpoint)
			if punto.reaparicion.x >= punto_reaparicion.x:
				punto.marcar_activado()
	if punto_reaparicion != INICIO:
		if aprendizaje.todas_completadas():
			$HUDPueblo/Marco/Margen/Contenido/Objetivo.text = "¡Ya aprendiste las tres! Recupera la gema."
		else:
			$HUDPueblo/Marco/Margen/Contenido/Objetivo.text = "Punto seguro activo. Sigue reuniendo letras."


func _al_checkpoint(punto: Area2D, cuerpo: Node2D) -> void:
	if cuerpo != jugador or muerto or victoria or punto.reaparicion.x >= punto_reaparicion.x:
		return
	punto_reaparicion = punto.reaparicion
	punto.marcar_activado()
	aprendizaje.guardar_progreso()
	if aprendizaje.todas_completadas():
		$HUDPueblo/Marco/Margen/Contenido/Objetivo.text = "¡Ya aprendiste las tres! Recupera la gema."
	else:
		$HUDPueblo/Marco/Margen/Contenido/Objetivo.text = "Punto seguro activo. Sigue reuniendo letras."


func _physics_process(delta: float) -> void:
	if muerto:
		return
	if victoria:
		# Se bloquea el control, pero el zorro termina de aterrizar naturalmente.
		if not jugador.is_on_floor():
			jugador.velocity.y += jugador.gravedad * delta
			jugador.move_and_slide()
			jugador.actualizar_animacion()
		else:
			jugador.velocity = Vector2.ZERO
			jugador.reproducir_animacion("idle")
		return
	if jugador.global_position.y > 760.0:
		morir(jugador)
	var x := jugador.global_position.x
	var zona := "CASCADAS · ORILLAS DEL RÍO"
	if x < -8500:
		zona = "CASCADAS · SANTUARIO DEL MANANTIAL"
	elif x < -5700:
		zona = "CASCADAS · GARGANTA DE LOS TRONCOS"
	elif x < -3000:
		zona = "CASCADAS · PUENTES DEL BOSQUE"
	$HUDPueblo/Marco/Margen/Contenido/Zona.text = zona


func puede_recoger_gema() -> bool:
	if muerto or victoria:
		return false
	if not aprendizaje.todas_completadas():
		aprendizaje.avisar_meta()
		return false
	return true


func puede_aprender() -> bool:
	return not muerto and not victoria


func _al_reanudar_exploracion() -> void:
	if puede_aprender() and aprendizaje.todas_completadas() and gema.overlaps_body(jugador):
		gema._al_entrar(jugador)


func _detener_partida() -> void:
	aprendizaje.cerrar()
	jugador.velocity = Vector2.ZERO
	jugador.set_physics_process(false)
	$Puerta/Area2D.set_deferred("monitoring", false)
	$HUDPueblo.hide()
	for peligro in get_tree().get_nodes_in_group("peligros_pueblo"):
		if is_ancestor_of(peligro):
			peligro.set_physics_process(false)
			peligro.set_deferred("monitoring", false)
	for punto in get_tree().get_nodes_in_group("checkpoints_pueblo"):
		if is_ancestor_of(punto):
			punto.set_deferred("monitoring", false)


func morir(cuerpo: Node2D) -> void:
	if cuerpo != jugador or muerto or victoria or aprendizaje.minijuego_abierto:
		return
	muerto = true
	_detener_partida()
	gema.set_deferred("monitoring", false)
	jugador.animacion.pause()
	muerte_activada.emit()
	var salida := create_tween()
	salida.tween_property(jugador.sprite, "modulate", Color(1, 0.3, 0.22, 1), 0.12)
	salida.tween_property(jugador.sprite, "modulate", Color(0.55, 0.35, 0.4, 0.28), 0.35)
	await salida.finished
	derrota.mostrar()
	derrota.get_node(BOTONES + "Reintentar").grab_focus()


func _al_recoger_gema(cuerpo: CharacterBody2D) -> void:
	if muerto or victoria or cuerpo != jugador or not gema.recolectada or not aprendizaje.todas_completadas():
		return
	victoria = true
	_detener_partida()
	ProgresoOscuridad.registrar_nivel_completado(&"cascadas")
	var ambiente: CanvasModulate = $Player/LuzAntorcha/AmbienteNocturno
	var transicion := create_tween().set_parallel(true)
	transicion.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	transicion.tween_property(ambiente, "color", Color.WHITE, 2.6)
	for fondo in get_tree().get_nodes_in_group("fondos_cascadas"):
		if is_ancestor_of(fondo):
			transicion.tween_property(fondo, "modulate", Color.WHITE, 2.6)
	var luces: Array = [$Player/LuzAntorcha]
	for punto in get_tree().get_nodes_in_group("luces_pueblo"):
		if is_ancestor_of(punto):
			luces.append(punto)
	for luz: PointLight2D in luces:
		luz.set_process(false)
		luz.set_physics_process(false)
		transicion.tween_property(luz, "energy", 0.0, 2.6)
	await transicion.finished
	await get_tree().create_timer(0.25).timeout
	panel.mostrar()
	reintentar.grab_focus()
	victoria_completada.emit()


func _reintentar() -> void:
	if _cambiando:
		return
	_cambiando = true
	if not muerto:
		Partida.reiniciar_nivel("cascadas")
	if muerto:
		get_tree().set_meta(REAPARICION_PENDIENTE, {
			"posicion": punto_reaparicion,
			"aprendizaje": aprendizaje.guardar_estado()
		})
	var resultado := get_tree().reload_current_scene()
	if resultado != OK:
		_cambiando = false
		if get_tree().has_meta(REAPARICION_PENDIENTE):
			get_tree().remove_meta(REAPARICION_PENDIENTE)
		push_error("No se pudo reiniciar Pueblo: " + str(resultado))


func _continuar() -> void:
	_menu()


func _menu() -> void:
	_cambiar_escena("res://escenas/pueblo_nivel_1.tscn")


func _cambiar_escena(ruta: String) -> void:
	if _cambiando:
		return
	_cambiando = true
	aprendizaje.cerrar()
	var resultado := get_tree().change_scene_to_file(ruta)
	if resultado != OK:
		_cambiando = false
		push_error("No se pudo abrir " + ruta + ": " + str(resultado))
