extends RefCounted
## Vocabulario de naturaleza. Diccionario hñähñu del Valle del Mezquital, ILV 2010.
## Las entradas principales se escriben za, hai y dehe. Los tonos entre paréntesis son indicaciones de pronunciación.
const FUENTE = "https://www.idiomaotomi.org/sites/www.idiomaotomi.org/files/uploads/DicOtomiMezq_ote.pdf"
const PALABRAS = [
	{
		"id": "za",
		"respuesta": "za",
		"referencia": "za",
		"significado": "árbol",
		"letras": ["z","a"],
		"pista": "Dos letras. Empieza con Z y termina con A.",
		"ejemplo": "Un árbol da sombra y refugio. Busca los árboles junto al río.",
		"pagina": 397,
		"lugares": [Vector2(1302, 85), Vector2(127, 280)],
		"orden": [1,0],
		"zonas": ["la primera isla del río","la plataforma central del río"]
	},
	{
		"id": "hai",
		"respuesta": "hai",
		"referencia": "hai",
		"significado": "tierra",
		"letras": ["h","a","i"],
		"pista": "Tres letras. Empieza con H, sigue A y termina con I.",
		"ejemplo": "La tierra sostiene las plantas. Observa las orillas entre los puentes.",
		"pagina": 78,
		"lugares": [Vector2(-1881, 550), Vector2(-2900, 330), Vector2(-3700, 230)],
		"orden": [2,0,1],
		"zonas": ["la orilla del bosque","el primer punto seguro","el puente alto del bosque"]
	},
	{
		"id": "dehe",
		"respuesta": "dehe",
		"referencia": "dehe",
		"significado": "agua",
		"letras": ["d","e","h","e"],
		"pista": "Cuatro letras. Empieza con D, sigue E, después H y termina con otra E.",
		"ejemplo": "El agua alimenta el río y las cascadas. ¡Ahora sabes escribir su nombre!",
		"pagina": 43,
		"lugares": [Vector2(-6100, 330), Vector2(-7300, 430), Vector2(-8500, 230), Vector2(-9700, 330)],
		"orden": [2,0,3,1],
		"zonas": ["la garganta del río","las islas de los troncos","el último punto seguro","la entrada del manantial"]
	}
]

static func buscar(id: String) -> Dictionary:
	for palabra: Dictionary in PALABRAS:
		if palabra.id == id:
			return palabra
	return {}

static func normalizar(texto: String) -> String:
	return texto.strip_edges().to_lower().replace("\u0331", "")
