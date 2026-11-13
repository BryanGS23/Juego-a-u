extends "res://personaje/player.gd"
## Mismas fisicas del zorro; controles de plataformas exclusivos del Pueblo.

var _salto_teclado: bool = false


func _unhandled_key_input(event: InputEvent) -> void:
	if is_physics_processing() and event is InputEventKey:
		if event.pressed and not event.echo and event.physical_keycode == KEY_W:
			_salto_teclado = true


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += gravedad * delta
	if is_on_floor() and (Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("ui_up") or _salto_teclado):
		velocity.y = fuerza_salto
	_salto_teclado = false
	var direccion := Input.get_axis("ui_left", "ui_right")
	if Input.is_physical_key_pressed(KEY_A):
		direccion = -1.0
	elif Input.is_physical_key_pressed(KEY_D):
		direccion = 1.0
	velocity.x = direccion * velocidad
	if direccion != 0.0:
		sprite.flip_h = direccion < 0.0
	move_and_slide()
	actualizar_animacion()
