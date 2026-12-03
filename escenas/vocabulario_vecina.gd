extends RefCounted
## Leer los mismos datos que los retos evita enseñar un vocabulario distinto.

const ROCA = preload("res://escenas/vocabulario_pueblo.gd")
const CASCADAS = preload("res://escenas/vocabulario_cascadas.gd")
const LABERINTO = preload("res://escenas/reto_laberinto.gd")
const MEMORAMA = preload("res://escenas/memorama/datos/vocabulario_memorama.tres")
const TEMAS := ["Roca del Alba", "Cascadas", "Laberinto", "Memorias de la tierra"]

static func palabras(tema: int) -> Array[Dictionary]:
	var resultado: Array[Dictionary] = []
	if tema == 0 or tema == 1:
		var datos: Array = ROCA.PALABRAS if tema == 0 else CASCADAS.PALABRAS
		for dato: Dictionary in datos:
			resultado.append({"palabra": dato.referencia, "significado": dato.significado, "ejemplo": dato.ejemplo})
	elif tema == 2:
		for dato: Dictionary in LABERINTO.PALABRAS:
			resultado.append({"palabra": String(dato.palabra).to_lower(), "significado": String(dato.significado).to_lower()})
	elif tema == 3:
		for dato in MEMORAMA.entradas:
			resultado.append({"palabra": dato.palabra_hnahnu, "significado": dato.nombre_espanol.to_lower(), "imagen": dato.ilustracion})
	return resultado

static func conversacion(dato: Dictionary) -> String:
	var palabra: String = dato.palabra
	match String(dato.significado).to_lower():
		"agua":
			return "Después de caminar siempre me da sed. Agua se dice %s. Por ejemplo: «Necesito agua para beber». También puedes decir: «Voy a regar las plantas con agua». ¿Cuándo usas agua tú?" % palabra
		"árbol":
			return "Me gusta sentarme a la sombra cuando hace calor. Árbol se dice %s. Mira cómo lo usamos: «El árbol da sombra» o «Hay un árbol junto a mi casa». ¿Tienes algún árbol favorito?" % palabra
		"tierra":
			return "Esta mañana estuve cuidando mis plantas. Tierra se dice %s. Podemos decir: «La semilla crece en la tierra». O también: «La lluvia mojó la tierra». Piensa en lo que pasa cuando plantas una semilla." % palabra
		"águila":
			return "A veces me quedo mirando las aves. Águila se dice %s. En una oración: «El águila vuela sobre los cerros». También podemos decir: «Vi un águila en el cielo». Imagina sus alas abiertas." % palabra
		"café":
			return "El olor del desayuno me recuerda a mi familia. Café se dice %s. Por ejemplo: «Mi abuela prepara café por la mañana». O «La taza de café está caliente». Así hablamos de esta bebida en una conversación." % palabra
		"coyote":
			return "Mi familia me contaba historias de animales. Coyote se dice %s. Podemos decir: «El coyote camina por el monte». Otra oración es: «Escuchamos un coyote a lo lejos». ¿Cómo te imaginas esa escena?" % palabra
		"serpiente":
			return "Hay animales que se mueven muy distinto a nosotros. Serpiente se dice %s. Por ejemplo: «La serpiente se desliza entre las piedras». También: «La serpiente tiene un cuerpo largo». ¿Notas cómo la oración nos ayuda a imaginarla?" % palabra
		"endulzar":
			return "A veces preparo una bebida y quiero darle un sabor dulce. Endulzar se dice %s. Mira este ejemplo: «Voy a endulzar el té con miel». Endulzar nos cuenta una acción, algo que hacemos." % palabra
		"ángel":
			return "En los cuentos y los dibujos a veces aparecen ángeles. Ángel se dice %s. Podemos decir: «Dibujé un ángel en mi cuaderno». Observa las marcas bajo las vocales de la palabra en hñähñu; también forman parte de su escritura." % palabra
		"escribir":
			return "En mi cuaderno anoto lo que no quiero olvidar. Escribir se dice %s. Por ejemplo: «Me gusta escribir historias». O «Voy a escribir una carta». Como ves, esta palabra nos sirve para contar algo que hacemos." % palabra
	return "%s significa %s. Puedes volver a preguntármelo cuando quieras." % [palabra, dato.significado]
