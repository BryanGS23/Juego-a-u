extends Node
## Sonidos originales sintetizados y señales visuales breves para los retos.

signal respuesta_emitida(tipo: StringName)

const FRECUENCIA := 22050
const COLORES := {&"recoger": Color("f3c779"), &"acierto": Color("73d9ba"), &"error": Color("edb28f")}
var sonidos: Dictionary = {}
var reproductores: Array[AudioStreamPlayer] = []
var ultimos: Dictionary = {}
var capa: CanvasLayer

func _ready() -> void:
	# Los retos de palabras pausan el mapa, pero la respuesta debe seguir activa.
	process_mode = Node.PROCESS_MODE_ALWAYS
	if AudioServer.get_bus_index("Efectos") < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, "Efectos")
	sonidos[&"recoger"] = crear_sonido([659.25, 987.77], 0.19)
	sonidos[&"acierto"] = crear_sonido([523.25, 659.25, 783.99], 0.42)
	sonidos[&"error"] = crear_sonido([392.0, 329.63], 0.28)
	for indice in range(4):
		var reproductor := AudioStreamPlayer.new()
		reproductor.bus = "Efectos"
		reproductor.volume_db = -13.0
		add_child(reproductor)
		reproductores.append(reproductor)
	capa = CanvasLayer.new()
	capa.layer = 40
	add_child(capa)
	get_tree().scene_changed.connect(limpiar)

func crear_sonido(notas: Array, duracion: float) -> AudioStreamWAV:
	var cantidad := int(FRECUENCIA * duracion)
	var datos := PackedByteArray()
	datos.resize(cantidad * 2)
	var largo_nota := duracion / notas.size()
	for indice in range(cantidad):
		var tiempo := float(indice) / FRECUENCIA
		var nota := mini(int(tiempo / largo_nota), notas.size() - 1)
		var local := fmod(tiempo, largo_nota)
		var ataque := minf(local / 0.012, 1.0)
		var salida := minf((largo_nota - local) / 0.025, 1.0)
		var envolvente := ataque * salida * exp(-3.5 * local / largo_nota)
		var fase := TAU * float(notas[nota]) * local
		var onda := (sin(fase) + 0.15 * sin(fase * 2.0)) / 1.15
		datos.encode_s16(indice * 2, int(onda * envolvente * 0.55 * 32767))
	var sonido := AudioStreamWAV.new()
	sonido.format = AudioStreamWAV.FORMAT_16_BITS
	sonido.mix_rate = FRECUENCIA
	sonido.stereo = false
	sonido.data = datos
	return sonido

func reproducir(tipo: StringName) -> void:
	if not sonidos.has(tipo):
		return
	var ahora := Time.get_ticks_msec()
	var espera := 55 if tipo == &"recoger" else 180
	if ahora - int(ultimos.get(tipo, -10000)) < espera:
		return
	ultimos[tipo] = ahora
	var elegido: AudioStreamPlayer = reproductores[0]
	for reproductor in reproductores:
		if not reproductor.playing:
			elegido = reproductor
			break
	elegido.stream = sonidos[tipo]
	elegido.play()
	respuesta_emitida.emit(tipo)

func recoger(letra: String, posicion: Vector2) -> void:
	reproducir(&"recoger")
	var efecto := Node2D.new()
	efecto.position = get_viewport().get_canvas_transform() * posicion
	capa.add_child(efecto)
	var aro := Line2D.new()
	aro.width = 2.0
	aro.default_color = COLORES[&"recoger"]
	for indice in range(25):
		aro.add_point(Vector2.from_angle(TAU * indice / 24.0) * 22.0)
	efecto.add_child(aro)
	var etiqueta := Label.new()
	etiqueta.text = "+ " + letra.to_upper()
	etiqueta.position = Vector2(-38, -53)
	etiqueta.size.x = 76
	etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta.add_theme_font_size_override("font_size", 24)
	etiqueta.add_theme_color_override("font_color", COLORES[&"recoger"])
	etiqueta.add_theme_color_override("font_outline_color", Color("342037"))
	etiqueta.add_theme_constant_override("outline_size", 5)
	efecto.add_child(etiqueta)
	var animacion := efecto.create_tween().set_parallel(true)
	animacion.tween_property(efecto, "position:y", efecto.position.y - 25.0, 0.5)
	animacion.tween_property(aro, "scale", Vector2(1.7, 1.7), 0.5)
	animacion.tween_property(efecto, "modulate:a", 0.0, 0.3).set_delay(0.2)
	animacion.chain().tween_callback(efecto.queue_free)

func acierto(control: CanvasItem = null) -> void:
	reproducir(&"acierto")
	destacar(control, COLORES[&"acierto"])

func error(control: CanvasItem = null) -> void:
	reproducir(&"error")
	destacar(control, COLORES[&"error"])

func destacar(control: CanvasItem, color: Color) -> void:
	if not is_instance_valid(control):
		return
	var referencia: Variant = control.get_meta(&"respuesta_animacion") if control.has_meta(&"respuesta_animacion") else null
	var previo: Tween = referencia.get_ref() if referencia is WeakRef else null
	var base := control.modulate
	if previo is Tween and previo.is_running():
		base = control.get_meta(&"respuesta_color", base)
		previo.kill()
	control.set_meta(&"respuesta_color", base)
	var animacion := control.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	control.set_meta(&"respuesta_animacion", weakref(animacion))
	animacion.tween_property(control, "modulate", color, 0.08)
	animacion.tween_property(control, "modulate", base, 0.35)

func limpiar() -> void:
	ultimos.clear()
	for reproductor in reproductores:
		reproductor.stop()
	for efecto in capa.get_children():
		efecto.queue_free()
