extends Node
## Un guardado local, con escritura temporal y copia de respaldo.

signal guardado_actualizado
signal error_guardado(mensaje: String)

const VERSION := 1
const NIVELES := [&"pueblo_nivel_2", &"cascadas", &"laberinto", &"memorama"]
var ruta_guardado := "user://partida.cfg"
var activa := false
var estados: Dictionary = {}
var palabras: Dictionary = {}
var _restaurando := false
var ultimo_error := ""
var _aviso_error: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ProgresoOscuridad.progreso_actualizado.connect(_al_cambiar_progreso)
	var capa := CanvasLayer.new()
	capa.layer = 60
	add_child(capa)
	_aviso_error = Label.new()
	capa.add_child(_aviso_error)
	_aviso_error.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_aviso_error.offset_left = 20
	_aviso_error.offset_right = -20
	_aviso_error.offset_top = -64
	_aviso_error.offset_bottom = -16
	_aviso_error.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso_error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_aviso_error.add_theme_color_override("font_color", Color("ffcb92"))
	_aviso_error.add_theme_color_override("font_outline_color", Color("342037"))
	_aviso_error.add_theme_constant_override("outline_size", 6)
	_aviso_error.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aviso_error.hide()

func _al_cambiar_progreso(_antes: float, _ahora: float, _luz: float) -> void:
	guardar()

func _leer_archivo(ruta: String) -> Dictionary:
	if not FileAccess.file_exists(ruta):
		return {}
	var archivo := ConfigFile.new()
	if archivo.load(ruta) != OK or archivo.get_value("partida", "version", 0) != VERSION:
		return {}
	for clave in ["niveles", "estados", "palabras"]:
		if not archivo.has_section_key("partida", clave):
			return {}
	var niveles: Variant = archivo.get_value("partida", "niveles")
	var datos: Variant = archivo.get_value("partida", "estados")
	var aprendidas: Variant = archivo.get_value("partida", "palabras")
	if not niveles is Array or not datos is Dictionary or not aprendidas is Dictionary:
		return {}
	for nivel in niveles:
		if not StringName(str(nivel)) in NIVELES:
			return {}
	return {"niveles": niveles, "estados": datos, "palabras": aprendidas}

func datos_guardados() -> Dictionary:
	var datos := _leer_archivo(ruta_guardado)
	return _leer_archivo(ruta_guardado + ".bak") if datos.is_empty() else datos

func hay_partida() -> bool:
	return not datos_guardados().is_empty()

func _limpiar_transitorios() -> void:
	for clave in ["reaparicion_cascadas", "reaparicion_pueblo_nivel_2", "pueblo_central_oscuridad_presentada"]:
		if get_tree().has_meta(clave):
			get_tree().remove_meta(clave)

func nueva_partida() -> bool:
	_restaurando = true
	estados.clear()
	palabras.clear()
	_limpiar_transitorios()
	ProgresoOscuridad.reiniciar_progreso()
	activa = true
	_restaurando = false
	return guardar()

func continuar_partida() -> bool:
	var datos := datos_guardados()
	if datos.is_empty():
		return false
	_restaurando = true
	_limpiar_transitorios()
	estados = datos.estados.duplicate(true)
	palabras = datos.palabras.duplicate(true)
	ProgresoOscuridad.reiniciar_progreso()
	for nivel in datos.niveles:
		ProgresoOscuridad.registrar_nivel_completado(StringName(str(nivel)))
	get_tree().set_meta("pueblo_central_oscuridad_presentada", ProgresoOscuridad.obtener_oscuridad())
	activa = true
	_restaurando = false
	return true

func estado_nivel(id: String) -> Dictionary:
	if not activa:
		return {}
	var datos: Variant = estados.get(id, {})
	return datos.duplicate(true) if datos is Dictionary else {}

func guardar_nivel(id: String, datos: Dictionary) -> void:
	if not activa or _restaurando:
		return
	estados[id] = datos.duplicate(true)
	guardar()

func reiniciar_nivel(id: String) -> void:
	if activa:
		estados.erase(id)
		guardar()

func aprender(palabra: String, significado: String) -> void:
	if not activa or _restaurando:
		return
	var clave := palabra.strip_edges().to_lower().replace("\u0331", "")
	palabras[clave] = {"palabra": palabra, "significado": significado}
	guardar()

func guardar() -> bool:
	if not activa or _restaurando:
		return false
	var archivo := ConfigFile.new()
	archivo.set_value("partida", "version", VERSION)
	archivo.set_value("partida", "niveles", Array(ProgresoOscuridad.obtener_niveles_completados()))
	archivo.set_value("partida", "estados", estados)
	archivo.set_value("partida", "palabras", palabras)
	var temporal := ruta_guardado + ".tmp"
	if archivo.save(temporal) != OK:
		return _fallar()
	var destino := ProjectSettings.globalize_path(ruta_guardado)
	var respaldo := destino + ".bak"
	var tenia_archivo := FileAccess.file_exists(destino)
	if tenia_archivo:
		if FileAccess.file_exists(respaldo) and DirAccess.remove_absolute(respaldo) != OK:
			return _fallar()
		if DirAccess.rename_absolute(destino, respaldo) != OK:
			return _fallar()
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(temporal), destino) != OK:
		if tenia_archivo:
			DirAccess.rename_absolute(respaldo, destino)
		return _fallar()
	ultimo_error = ""
	_aviso_error.hide()
	guardado_actualizado.emit()
	return true

func _fallar() -> bool:
	ultimo_error = "No se pudo guardar la partida. Revisa el espacio disponible."
	_aviso_error.text = ultimo_error
	_aviso_error.show()
	error_guardado.emit(ultimo_error)
	return false
