extends "res://personaje/player_pueblo.gd"
## La pose quieta tiene los pies más arriba que la carrera en las hojas originales.
## Este ajuste mantiene ambos apoyos sobre la misma base de la colisión.


func actualizar_animacion() -> void:
	super.actualizar_animacion()
	sprite.position = posicion_sprite
	if is_on_floor() and is_zero_approx(velocity.x):
		sprite.position.y += 4.9
