# Contenido de Juerga

Qué tono buscamos y qué formato tiene cada archivo de contenido. Juerga es un proyecto no comercial que funciona sin internet. Todo el contenido escrito vive en archivos JSON en `app/assets/content/es/` y `app/assets/content/en/`. Cada archivo existe en los dos idiomas con el mismo nombre y la misma estructura. Los `id` de categoría son idénticos en los dos idiomas (en inglés, snake_case), solo cambian `name` y el texto.

## Tono (lo más importante)

- Público: grupo de amigos adultos de fiesta, muchos tomando. Lo quieren MUY picante, adulto, con mucho humor negro y ácido. Nada de contenido blandito de app familiar: si una carta podría salir en un juego para niños, sobra.
- Humor negro bienvenido: muerte, funerales, tragedias absurdas, decadencia, resacas, exes tóxicos, familias disfuncionales, sexo, fluidos corporales, vergüenza ajena, autodesprecio, trabajos miserables, terapia, crisis existencial, dinero, religión como institución, política en general, celebridades y figuras públicas.
- Lo que no entra: nada sexual que involucre o insinúe menores (ojo con las cartas que se combinan al azar: una carta con niños más una blanca sexual ya cruza la línea), nada de insultos contra colectivos ni cartas cuya única gracia sea denigrar a alguien por raza, etnia, origen, fe, discapacidad, orientación o identidad de género, y nada sobre personas privadas reales. La sátira sobre esos temas sí entra. Los retos no pueden ser peligrosos (conducir, cantidades peligrosas de alcohol, fuego, alturas, nada ilegal ni sin consentimiento).
- Menos es más: tras la primera fiesta quedó claro que importa más que todo haga gracia que tener mucha variedad. Las cartas largas no funcionan.
- Que no se repitan estructuras ("¿Quién es más probable que...?" no debe parecer siempre la misma frase con otra palabra). Mezclar temas, longitudes y niveles de crudeza.
- Español: latino neutro, tuteo y "ustedes" (nunca "vosotros"), "tomar", "trago", "bebida". Se permite algún giro caribeño. Nada de raya larga (—) ni semirraya (–): usar paréntesis, comas o dos puntos. Escribir "array", nunca "arreglo" (si hiciera falta).
- Inglés: inglés de EE. UU. casual, igual de crudo. No traducir literalmente: adaptar o escribir contenido propio equivalente en cantidad y tono (las películas, famosos y marcas pueden ser los mismos si son globales, con su título en inglés). Tampoco raya larga en inglés.
- Referencias culturales: globales (Hollywood, música latina y anglo, internet, series conocidas). En español se valen también referencias latinas.

## Formato técnico

- JSON UTF-8 válido, indentado con 1 o 2 espacios, sin comentarios. Validar cada archivo con `python3 -I -c "import json,sys; json.load(open(sys.argv[1]))" RUTA`.
- Sin duplicados dentro de un archivo (comprobar con un script, ignorando mayúsculas).
- Textos cortos que se lean bien en un móvil: palabras de charadas de 1 a 4 palabras, preguntas de una o dos líneas.
- Archivos grandes: escribirlos por partes si hace falta (por ejemplo, un JSON por categoría en el scratchpad y un script que los una), pero el resultado final es un único archivo por juego e idioma.

## Archivos y esquemas

### charades.json (charadas tipo "en la frente": el jugador adivina lo que describen los demás)
`{"categories":[{"id":"movies","name":"Películas","icon":"🎬","words":["Titanic", ...]}, ...]}`
Categorías (ids exactos): movies, series, celebrities, characters (personajes de ficción), cartoons (dibujos animados y de la infancia), animals, food (comida y bebida), professions, objects, places (países, ciudades, lugares), brands, music (cantantes, grupos y canciones), sports (deportes, deportistas, cosas de deporte), history (personajes y hechos históricos), internet (memes, redes, apps, fenómenos virales), party (fiesta, alcohol, resaca, ligar), adult (+18, sexo, cosas picantes), dark (humor negro: muertes absurdas, funerales, desgracias, cosas macabras pero conocidas). Mínimo 110 palabras por categoría y por idioma.

### mime.json (mímica: un jugador actúa sin hablar)
Mismo esquema que charades. Categorías (ids exactos): movies, actions, awkward, professions, animals, sports, celebrities, adult, dark, disasters. La app calcula la dificultad por número de palabras: 1 palabra es fácil, 2 o 3 es media, 4 o más es difícil. Cada categoría necesita al menos 40 entradas de cada dificultad y por idioma, todas actuables con gestos.

### taboo.json (tabú: describir la palabra sin decir las prohibidas)
`{"cards":[{"word":"Resaca","forbidden":["alcohol","cabeza","mañana","tomar","dolor"]}]}`
Exactamente 5 prohibidas por carta, las más obvias. Mínimo 250 cartas por idioma, con muchas picantes, de fiesta y de humor negro mezcladas con palabras normales.

### five_seconds.json (di 3 cosas en 5 segundos)
`{"prompts":["3 excusas para no ir a un funeral", ...]}`
Siempre "3 ..." (o "Tres ..."), algo que se pueda responder rápido. Mínimo 250 por idioma.

### bomb.json (bomba de tiempo: cada uno dice algo de la categoría hasta que explota)
`{"categories":["Cosas que dirías en un funeral y también en la cama", ...]}`
Categorías con muchas respuestas posibles (al menos 15 o 20), para ir en ronda. Mínimo 200 por idioma.

### impostor_written.json (impostor escrito)
`{"pairs":[{"real":"¿Cuál es tu actor o actriz favorito?","impostor":"Dime un actor o actriz con quien tengas un crush"}]}`
Todos responden por escrito a la pregunta real, el impostor a la suya, sin saber que es distinta. Luego se revela solo la pregunta real con todas las respuestas, y el impostor tiene que defender su respuesta. La pregunta impostora debe parecerse lo suficiente para que la respuesta sea defendible, pero empujar a respuestas comprometedoras, picantes o que lo delaten si no improvisa bien. Respuestas cortas (una palabra, un nombre, un número, un lugar). Mínimo 150 parejas por idioma.

### impostor_classic.json (impostor clásico: todos ven la palabra menos el impostor, que solo ve la categoría si está activada la pista)
`{"categories":[{"id":"places","name":"Lugares","icon":"📍","words":[...]}]}`
Categorías (ids exactos): places, food, objects, animals, professions, celebrities, movies, brands, party, adult. Mínimo 60 palabras por categoría y por idioma. Palabras concretas y conocidas.

### auction.json (subasta: $20 por jugador, se puja en voz alta por elementos para lograr el objetivo, gana quien lo logre mejor por votación del grupo)
`{"scenarios":[{"goal":"Arma tu isla privada","icon":"🏝️","items":[{"name":"Playa de agua cristalina","desc":"Arena blanca, sin turistas","value":"high"}]}]}`
Sin puja forzada ni elementos negativos: todos son ventajas, unas mucho más valiosas que otras. Si nadie quiere algo, queda sin vender. La app saca de 10 elementos (2 jugadores) a 20 (20 jugadores) respetando la proporción de valores, así que cada escenario tiene entre 22 y 24 elementos: unos 6 "high", 10 "mid" y 7 "low". El valor no se muestra en la app. Escenarios locos y originales.

### fill_blank.json (rellena el hueco: cartas negras con hueco y cartas blancas de respuesta)
`{"packs":[{"id":"base","name":"Base Set","black":["Lo último que dijo el abuelo antes de morir fue: ____."],"white":["Un consolador con Bluetooth"]}]}`
Las cartas van por packs, que el grupo elige al configurar: los oficiales de Cards Against Humanity con su nombre original en inglés (Base Set, First Expansion…, cajas y packs temáticos) y el pack propio "Juerga". El hueco se escribe siempre como `____` (4 guiones bajos), una sola vez por carta. Solo cartas de una respuesta. Criterio tras la primera fiesta: menos cartas pero todas graciosas y crudas; negras de unos 100 caracteres como mucho y blancas de unos 40. Las blancas en español llevan artículo para encajar en muchas negras.

### wit_duel.json (duelo de ingenio: dos jugadores escriben la respuesta más graciosa, los demás votan)
`{"prompts":["El peor nombre para un crematorio", ...]}`
Preguntas abiertas que pidan una respuesta inventada corta. Mínimo 250 por idioma.

### drawing.json (teléfono dibujado: frase inicial que hay que dibujar)
`{"prompts":["Un pulpo en su propio funeral", ...]}`
Escenas dibujables, absurdas, con humor negro y adulto, que se deformen de forma graciosa al pasar de mano en mano. Mínimo 250 por idioma.

### most_likely.json (¿quién es más probable que...? todos señalan a la vez, el más votado bebe)
`{"prompts":["...muera en un accidente ridículo que salga en las noticias", ...]}`
Solo el final de la frase: la app antepone "¿Quién es más probable que" / "Who's most likely to". Empezar siempre con "..." y un verbo en subjuntivo en español ("...termine", "...se case") o infinitivo en inglés ("...end up"). Mínimo 300 por idioma.

### never.json (yo nunca: quien lo haya hecho bebe)
`{"prompts":["...he fingido un orgasmo", ...]}`
Solo el final: la app antepone "Yo nunca" / "Never have I ever". Español en pretérito perfecto ("...he", "...me he"), inglés en participio ("...faked an orgasm"). Mínimo 300 por idioma.

### paranoia.json (paranoia: se lee en secreto, se responde en voz alta con el nombre de alguien del grupo)
`{"prompts":["¿Con quién del grupo te encerrarías en un ascensor 3 horas?", ...]}`
Siempre preguntas cuya respuesta es una persona del grupo. Muy comprometedoras. Mínimo 250 por idioma.

### truth_dare.json (verdad o reto)
`{"truths":["¿Cuál es la peor mentira que le has dicho a una pareja?", ...],"dares":["Deja que el grupo escriba tu próximo estado de WhatsApp y déjalo 1 hora", ...]}`
Los retos se hacen ahí mismo, en una fiesta, con lo que hay a mano (móvil, bebida, el grupo). Picantes y vergonzosos, no peligrosos. Mínimo 250 verdades y 250 retos por idioma.

### would_rather.json (¿qué prefieres? todos votan a la vez, la minoría bebe)
`{"prompts":[{"a":"Que tu madre lea tu historial de búsqueda","b":"Que tu jefe lea tus chats"}]}`
Dilemas difíciles, crudos y equilibrados (que no haya respuesta obvia). La app antepone "¿Qué prefieres?". Mínimo 250 por idioma.

### who_am_i.json (¿quién soy?: móvil en la frente, preguntas de sí o no)
Mismo esquema que charades. Categorías (ids exactos): celebrities, characters, movies, history, numbers, objects, places, animals, awkward, professions. Cosas conocidas que se puedan adivinar con preguntas de sí o no, mejor si son medio incómodas. En numbers la palabra es el número tal cual (69, 420, 666). Al menos 60 por categoría e idioma (40 en numbers).

### blind_ranking.json (ranking a ciegas: colocar 5 elementos en puestos del 1 al 5 sin ver los siguientes)
`{"topics":[{"title":"Peores formas de morir","hint":"1 = la peor","items":["...", "..."]}]}`
"hint" dice qué significa el puesto 1. Entre 10 y 14 elementos por tema (la app elige 5 al azar). Temas ácidos que den rankings polémicos.

### suitcases.json (las maletas: una maleta por ronda, quedársela o cambiarla)
`{"scenarios":[{"goal":"Defenderte de Thanos","icon":"🧤","rounds":[{"name":"Arma","options":[{"name":"La chancla de tu mamá","desc":"Precisión letal"}]}]}]}`
Exactamente 4 rondas por misión, distintas según la misión (no siempre "Comodín": la cuarta tiene que encajar con el objetivo). Entre 9 y 12 opciones por ronda (la app sortea 6), mezclando muy buenas, inútiles y absurdas para que cambiar o no tenga drama.

### confessions.json (confesiones: todos responden en secreto y el grupo adivina de quién es cada respuesta)
`{"prompts":["Lo más vergonzoso que hiciste borracho", ...]}`
En cada ronda sale una pregunta, todos escriben su respuesta pasando el móvil y la app las muestra una a una para adivinar el autor. Frases sin signos de pregunta, que pidan confesiones jugosas, comprometedoras y graciosas respondibles en una frase corta. Todas tienen que aplicar a cualquiera (nada que dependa de tener pareja, hijos o una experiencia concreta). Mínimo 150 por idioma.

### bottle.json (la botella: la app elige a dos jugadores, A y B, y les toca un reto o una pregunta entre ellos)
`{"dares":["{A} le da un beso a {B} donde {B} elija", ...],"questions":["{A}: ¿qué le cambiarías a {B} de su cuerpo?", ...]}`
Cada texto lleva los dos placeholders exactos `{A}` y `{B}`. Retos picantes, vergonzosos y graciosos que se hacen ahí mismo, y el contacto físico subido de tono siempre condicionado ("si {B} se deja", "si los dos quieren"). Las preguntas empiezan por "{A}:" y son incómodas de uno sobre el otro. Sin pronombres ni adjetivos con género para A y B (en inglés, "they/their"), porque pueden tocarle a cualquiera. Mínimo 150 retos y 150 preguntas por idioma.

### Dibujos de ejemplo (teléfono dibujado)
No están en `assets/content/` sino en `app/assets/drawings/`: un PNG de 480x480 por dibujo (line art negro sobre blanco, de OpenMoji) y `index.json` con `[{"id":"octopus","es":"Pulpo","en":"Octopus"}]`. Para añadir uno, el PNG se llama `<id>.png` y se añade su entrada al índice.

