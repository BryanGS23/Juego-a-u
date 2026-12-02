extends RefCounted
## Diccionario del hñähñu del Valle del Mezquital, ILV, segunda edicion 2010.
## La actividad inicial admite las letras basicas y muestra la forma de referencia.

const FUENTE = "https://www.idiomaotomi.org/sites/www.idiomaotomi.org/files/uploads/DicOtomiMezq_ote.pdf"
const PALABRAS = [
	{
		"id": "ugi",
		"respuesta": "ugi",
		"referencia": "ugi",
		"significado": "endulzar",
		"letras": ["u", "g", "i"],
		"pista": "Empieza con U, sigue G y termina con I.",
		"ejemplo": "Endulzar es darle un sabor dulce a algo.",
		"pagina": 364,
		"lugares": [Vector2(-1730, 87), Vector2(-530, -105), Vector2(1780, -65)],
		"orden": [1, 2, 0],
		"zonas": ["la caja de la entrada", "los tejados del pueblo", "la salida del sector peligroso"]
	},
	{
		"id": "enxe",
		"respuesta": "enxe",
		"referencia": "e̱nxe̱",
		"significado": "ángel",
		"letras": ["e", "n", "x", "e"],
		"pista": "Empieza con E, sigue N, después X y termina con otra E.",
		"ejemplo": "Aquí aprendemos el sentido de ángel. Observa las marcas bajo las vocales.",
		"pagina": 59,
		"lugares": [Vector2(2660, -5), Vector2(3900, -185), Vector2(5600, -85), Vector2(7180, -205)],
		"orden": [2, 0, 1, 3],
		"zonas": ["la carreta de la plaza", "el mercado elevado", "la entrada del bosque", "las pasarelas del bosque"]
	},
	{
		"id": "ofo",
		"respuesta": "ofo",
		"referencia": "ofo",
		"significado": "escribir",
		"letras": ["o", "f", "o"],
		"pista": "Empieza con O, sigue F y termina con otra O.",
		"ejemplo": "Escribir permite compartir nuestras ideas. ¡Ya escribiste una palabra en hñähñu!",
		"pagina": 283,
		"lugares": [Vector2(8230, -145), Vector2(9560, -205), Vector2(10800, -45)],
		"orden": [1, 2, 0],
		"zonas": ["los tejados del patio de hornos", "el último barrio de casas", "la pasarela del santuario"]
	}
]


static func buscar(id: String) -> Dictionary:
	for palabra: Dictionary in PALABRAS:
		if palabra.id == id:
			return palabra
	return {}


static func normalizar(texto: String) -> String:
	return texto.strip_edges().to_lower().replace("\u0331", "")
