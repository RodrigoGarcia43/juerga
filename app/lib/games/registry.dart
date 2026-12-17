import 'package:flutter/widgets.dart';

import '../core/app_state.dart';
import 'auction.dart';
import 'blind_ranking.dart';
import 'bomb.dart';
import 'bottle.dart';
import 'charades.dart';
import 'confessions.dart';
import 'drawing.dart';
import 'fill_blank.dart';
import 'fishbowl.dart';
import 'five_seconds.dart';
import 'impostor_classic.dart';
import 'impostor_written.dart';
import 'kings_cup.dart';
import 'liars_dice.dart';
import 'mime.dart';
import 'paranoia.dart';
import 'prompt_games.dart';
import 'pyramid.dart';
import 'reflexes.dart';
import 'suitcases.dart';
import 'taboo.dart';
import 'truth_dare.dart';
import 'who_am_i.dart';
import 'wit_duel.dart';

enum GameGroup { noJudge, passPhone, drinking }

class GameDef {
  final String id;
  final String emoji;
  final GameGroup group;
  final int minPlayers;
  final bool drinking;
  final Map<String, String> names;
  final Map<String, String> descs;
  final Map<String, String> rulesText;
  final Widget Function() builder;

  const GameDef({
    required this.id,
    required this.emoji,
    required this.group,
    required this.minPlayers,
    this.drinking = false,
    required this.names,
    required this.descs,
    required this.rulesText,
    required this.builder,
  });

  String get name => names[AppState.langStatic] ?? names['es']!;
  String get desc => descs[AppState.langStatic] ?? descs['es']!;
  String get rules => rulesText[AppState.langStatic] ?? rulesText['es']!;
}

GameDef gameById(String id) => kGames.firstWhere((g) => g.id == id);

final List<GameDef> kGames = [
  // ------------------------------------------------------------ sin juez
  GameDef(
    id: 'charades',
    emoji: '🤳',
    group: GameGroup.noJudge,
    minPlayers: 2,
    names: {'es': 'Charadas', 'en': 'Charades'},
    descs: {'es': 'Móvil en la frente, los demás te dan pistas', 'en': 'Phone on your forehead, everyone gives clues'},
    rulesText: {
      'es': 'Un jugador se pone el móvil en la frente (en horizontal, con la pantalla hacia los demás). El resto le da pistas habladas sin decir la palabra.\n\n'
          '• Inclina hacia ARRIBA (pantalla al techo) si acierta.\n• Inclina hacia ABAJO (pantalla al suelo) para pasar.\n'
          '(Se puede invertir en Ajustes. También vale tocar la mitad derecha o izquierda de la pantalla.)\n\n'
          'Individual: cada acierto suma 1 a quien adivina. Por equipos: suma al equipo. Las palabras no se repiten en la sesión.',
      'en': 'One player holds the phone on their forehead (landscape, screen facing the others). Everyone else gives spoken clues without saying the word.\n\n'
          '• Tilt UP (screen to the ceiling) when correct.\n• Tilt DOWN (screen to the floor) to pass.\n'
          '(Can be inverted in Settings. Tapping the right or left half also works.)\n\n'
          'Individual: each correct answer is 1 point for the guesser. Teams: points go to the team. Words never repeat within a session.',
    },
    builder: () => const CharadesGame(),
  ),
  GameDef(
    id: 'mime',
    emoji: '🤐',
    group: GameGroup.noJudge,
    minPlayers: 3,
    names: {'es': 'Mímica', 'en': 'Mime'},
    descs: {'es': 'Actúa sin hablar, que los demás adivinen', 'en': 'Act it out without a word'},
    rulesText: {
      'es': 'El actor ve la palabra a escondidas y la actúa sin hablar ni hacer sonidos. Tiene el tiempo del turno para que adivinen todas las que pueda.\n\n'
          'Individual: cuando alguien acierta, se marca quién fue; suman 1 el actor y el que adivinó. Por equipos: solo adivina su equipo y suma el equipo.\n\n'
          'Opciones: dificultad (fácil = una palabra, media = dos o tres, difícil = frases largas), se puede pasar o no, y hasta 5 minutos por turno.',
      'en': 'The actor secretly sees the word and acts it out with no talking or sounds, as many words as possible before time runs out.\n\n'
          'Individual: when someone gets it, tap who it was; actor and guesser both score 1. Teams: only the actor\'s team guesses and the team scores.\n\n'
          'Options: difficulty (easy = one word, medium = two or three, hard = long phrases), passing allowed or not, and up to 5 minutes per turn.',
    },
    builder: () => const MimeGame(),
  ),
  GameDef(
    id: 'fishbowl',
    emoji: '🐟',
    group: GameGroup.noJudge,
    minPlayers: 4,
    names: {'es': 'Papelito', 'en': 'Fishbowl'},
    descs: {'es': '3 rondas con las mismas tarjetas: hablar, una palabra, mímica', 'en': '3 rounds, same cards: talk, one word, mime'},
    rulesText: {
      'es': 'Por equipos. Se llena el sombrero de papelitos (las escriben ustedes o las pone la app). Se juegan 3 rondas con LAS MISMAS tarjetas:\n\n'
          '1. Describir libremente (sin decir la palabra).\n2. Una sola palabra.\n3. Solo mímica.\n\n'
          'En cada turno, un jugador del equipo describe todas las que pueda antes de que acabe el tiempo. La ronda termina cuando no quedan papelitos. Cada tarjeta acertada suma 1 al equipo.',
      'en': 'Teams. Fill the bowl with cards (you write them or the app picks them). Play 3 rounds with THE SAME cards:\n\n'
          '1. Describe freely (without saying it).\n2. One word only.\n3. Mime only.\n\n'
          'Each turn, one team member clues as many cards as possible before time runs out. A round ends when the bowl is empty. Each card is 1 point for the team.',
    },
    builder: () => const FishbowlGame(),
  ),
  GameDef(
    id: 'taboo',
    emoji: '🚫',
    group: GameGroup.noJudge,
    minPlayers: 3,
    names: {'es': 'Tabú', 'en': 'Taboo'},
    descs: {'es': 'Describe la palabra sin decir las prohibidas', 'en': 'Describe it without the forbidden words'},
    rulesText: {
      'es': 'El que describe ve la palabra y 5 palabras prohibidas. Tiene que lograr que adivinen sin decir ninguna (ni derivados). Alguien del otro equipo vigila.\n\n'
          '✓ Acierto: +1. ✗ Dijo una prohibida: castigo. Pasar no cuesta nada.\n\n'
          'Individual: suman el que describe y el que adivina. Por equipos: suma el equipo.',
      'en': 'The clue-giver sees the word and 5 forbidden words, and must get people to guess without saying any of them. Someone else watches.\n\n'
          '✓ Correct: +1. ✗ Said a forbidden word: penalty. Passing is free.\n\n'
          'Individual: clue-giver and guesser both score. Teams: the team scores.',
    },
    builder: () => const TabooGame(),
  ),
  GameDef(
    id: 'five_seconds',
    emoji: '⏱️',
    group: GameGroup.noJudge,
    minPlayers: 2,
    names: {'es': '5 segundos', 'en': '5 Seconds'},
    descs: {'es': 'Di 3 cosas antes de que suene', 'en': 'Name 3 things before the buzzer'},
    rulesText: {
      'es': 'En tu turno sale una consigna ("3 excusas para no ir a un funeral"). La lees con calma y, cuando tocas la pantalla, empiezan los 5 segundos (configurable) para decir 3 respuestas en voz alta. El grupo decide si valen.\n\nLo logras: +1. No lo logras: castigo.',
      'en': 'On your turn you get a prompt ("3 excuses to skip a funeral"). Read it calmly; when you tap the screen, the 5 seconds (adjustable) start for 3 answers out loud. The group decides if they count.\n\nMade it: +1. Didn\'t: penalty.',
    },
    builder: () => const FiveSecondsGame(),
  ),
  GameDef(
    id: 'reflexes',
    emoji: '⚡',
    group: GameGroup.noJudge,
    minPlayers: 2,
    names: {'es': 'Reflejos', 'en': 'Reflexes'},
    descs: {'es': 'Duelos de reacción, para en 10 s y toque rápido', 'en': 'Reaction duels, stop at 10 s and tap frenzy'},
    rulesText: {
      'es': 'Minijuegos en el mismo móvil:\n\n'
          '• Duelo: dos jugadores, cada uno en su mitad de pantalla. Cuando se ponga verde, toca el primero. Si tocas antes, pierdes.\n'
          '• Para en 10 s: el cronómetro se esconde a los 3 segundos; páralo lo más cerca posible de 10,00.\n'
          '• Toque rápido: toca todo lo que puedas en 5 segundos.\n\n'
          'Duelo: el ganador suma 1 y el perdedor tiene castigo. En los otros dos, cuando todos han jugado, el mejor suma 2 y el segundo 1.',
      'en': 'Mini games on one phone:\n\n'
          '• Duel: two players, each on their half of the screen. When it turns green, tap first. Tap early and you lose.\n'
          '• Stop at 10 s: the timer hides after 3 seconds; stop it as close to 10.00 as you can.\n'
          '• Tap frenzy: tap as many times as you can in 5 seconds.\n\n'
          'Duel: winner gets 1, loser gets a penalty. In the other two, once everyone played, best gets 2 and second gets 1.',
    },
    builder: () => const ReflexesGame(),
  ),
  GameDef(
    id: 'bomb',
    emoji: '💣',
    group: GameGroup.noJudge,
    minPlayers: 2,
    names: {'es': 'Bomba de tiempo', 'en': 'Time Bomb'},
    descs: {'es': 'Di algo de la categoría y pasa la bomba', 'en': 'Say something and pass the bomb'},
    rulesText: {
      'es': 'Sale una categoría. Por turnos, cada uno dice algo de esa categoría (sin repetir) y toca la pantalla para pasar la bomba al siguiente. La bomba explota en un momento al azar: a quien le explote, castigo.\n\nSi alguien se queda en blanco o repite, el grupo puede obligarlo a quedarse con la bomba hasta que diga algo válido.',
      'en': 'A category appears. In turn, each player says something from it (no repeats) and taps the screen to pass the bomb. It explodes at a random moment: whoever holds it gets a penalty.\n\nIf someone blanks or repeats, the group can make them keep the bomb until they say something valid.',
    },
    builder: () => const BombGame(),
  ),
  GameDef(
    id: 'who_am_i',
    emoji: '🤔',
    group: GameGroup.noJudge,
    minPlayers: 2,
    names: {'es': '¿Quién soy?', 'en': 'Who Am I?'},
    descs: {'es': 'En la frente y a preguntas de sí o no', 'en': 'On your forehead, yes-or-no questions only'},
    rulesText: {
      'es': 'Un jugador se pone el móvil en la frente. Le sale algo (un famoso, un número, un hecho histórico, algo incómodo…) con su categoría debajo, que ven todos menos él.\n\n'
          'Hace preguntas de sí o no y el resto responde. Los demás tocan la pantalla para contar cada pregunta. Cuando lo adivina, se marca. Menos preguntas, más puntos. Si se rinde o llega al límite, castigo.',
      'en': 'One player puts the phone on their forehead. Something appears (a celebrity, a number, a historical event, something awkward…) with its category below, visible to everyone but them.\n\n'
          'They ask yes-or-no questions and the rest answer. The others tap the screen to count each question. Mark it when they guess. Fewer questions, more points. Giving up or hitting the limit means a penalty.',
    },
    builder: () => const WhoAmIGame(),
  ),
  // ------------------------------------------------------- pasando el móvil
  GameDef(
    id: 'impostor_written',
    emoji: '✍️',
    group: GameGroup.passPhone,
    minPlayers: 3,
    names: {'es': 'Impostor escrito', 'en': 'Written Impostor'},
    descs: {'es': 'Todos responden la misma pregunta… casi todos', 'en': 'Everyone answers the same question… almost'},
    rulesText: {
      'es': 'Cada uno recibe en secreto una pregunta y escribe su respuesta. Los impostores reciben una pregunta parecida, pero no igual, y no saben que son impostores.\n\n'
          'Al final se revela la pregunta real y todas las respuestas. Los impostores tienen que defender la suya como si nada. Después el grupo vota.\n\n'
          'Pillan al impostor: los demás suman 1 y el impostor tiene castigo. Se escapa: el impostor suma 3 y los que no eran impostores tienen castigo.',
      'en': 'Everyone secretly gets a question and writes an answer. Impostors get a similar but different question, and don\'t know they are impostors.\n\n'
          'Then the real question and all answers are revealed. Impostors must defend their answer with a straight face. The group votes.\n\n'
          'Impostor caught: everyone else gets 1 and the impostor a penalty. Impostor escapes: impostor gets 3 and everyone else a penalty.',
    },
    builder: () => const ImpostorWrittenGame(),
  ),
  GameDef(
    id: 'impostor_classic',
    emoji: '🕵️',
    group: GameGroup.passPhone,
    minPlayers: 3,
    names: {'es': 'Impostor', 'en': 'Impostor'},
    descs: {'es': 'Todos saben la palabra menos uno', 'en': 'Everyone knows the word except one'},
    rulesText: {
      'es': 'Pasando el móvil, cada uno ve la palabra secreta, menos los impostores (que, si está activada la pista, ven solo la categoría).\n\n'
          'Por turnos, cada uno dice UNA palabra relacionada, sin delatarla. Después se debate y se vota.\n\n'
          'Pillan al impostor: los demás suman 1, el impostor castigo, pero si adivina la palabra secreta, suma 2 igual. Se escapa: el impostor suma 3 y los demás castigo.',
      'en': 'Passing the phone, everyone sees the secret word except the impostors (who, with the hint on, only see the category).\n\n'
          'In turn, each player says ONE related word without giving it away. Then discuss and vote.\n\n'
          'Impostor caught: everyone else gets 1, the impostor a penalty, unless they guess the word, then they still get 2. Impostor escapes: impostor gets 3 and everyone else a penalty.',
    },
    builder: () => const ImpostorClassicGame(),
  ),
  GameDef(
    id: 'auction',
    emoji: '🔨',
    group: GameGroup.passPhone,
    minPlayers: 3,
    names: {'es': 'Subasta', 'en': 'Auction'},
    descs: {'es': '\$20 para armar lo mejor posible', 'en': '\$20 to build the best you can'},
    rulesText: {
      'es': 'Cada jugador tiene \$20. Sale un objetivo (por ejemplo, "Arma tu isla privada") y se subastan los elementos uno a uno, pujando en voz alta.\n\n'
          'Todo lo que sale es bueno, pero unas cosas valen mucho más que otras: decide dónde gastar. Si nadie lo quiere, se queda sin vender.\n\n'
          'Al final cada uno presenta lo que armó y el grupo vota al ganador (que suma 3; segundo 2 y tercero 1 si quieren marcarlos).',
      'en': 'Everyone has \$20. A goal appears (e.g. "Build your private island") and items are auctioned one by one, bidding out loud.\n\n'
          'Everything is good, but some things are worth far more than others: choose where to spend. If nobody wants it, it goes unsold.\n\n'
          'At the end everyone pitches their build and the group votes for the winner (3 points; optionally 2nd gets 2 and 3rd gets 1).',
    },
    builder: () => const AuctionGame(),
  ),
  GameDef(
    id: 'fill_blank',
    emoji: '🃏',
    group: GameGroup.passPhone,
    minPlayers: 3,
    names: {'es': 'Rellena el hueco', 'en': 'Fill the Blank'},
    descs: {'es': 'Humor negro en cartas, gana la más cruel', 'en': 'Dark humor cards, cruelest one wins'},
    rulesText: {
      'es': 'Cada uno tiene una mano de cartas blancas. En cada ronda hay un juez (rota) y una carta negra con un hueco.\n\n'
          'Pasando el móvil, cada jugador (menos el juez) elige en secreto la blanca que mejor (o peor) rellena el hueco. Luego el juez lee todas, anónimas, y elige la ganadora: +1 a su autor.\n\n'
          'Las cartas están separadas por packs (los de Cards Against Humanity y el pack propio Juerga) y se eligen al configurar.\n\n'
          'Opciones: "Votamos todos" (sin juez: juegan todos y el grupo vota la ganadora, con empates) y "Mano nueva cada ronda" (cartas al azar en cada ronda en vez de conservar la mano).',
      'en': 'Everyone holds a hand of white cards. Each round has a judge (rotating) and a black card with a blank.\n\n'
          'Passing the phone, each player except the judge secretly picks the white card that best (or worst) fills the blank. The judge reads them all anonymously and picks a winner: +1 to its author.\n\n'
          'Cards are split into packs (the Cards Against Humanity ones plus our own Juerga pack), picked in the settings.\n\n'
          'Options: "Everyone votes" (no judge: everyone plays and the group votes the winner, ties allowed) and "New hand every round" (random cards each round instead of keeping your hand).',
    },
    builder: () => const FillBlankGame(),
  ),
  GameDef(
    id: 'wit_duel',
    emoji: '🤺',
    group: GameGroup.passPhone,
    minPlayers: 3,
    names: {'es': 'Duelo de ingenio', 'en': 'Wit Duel'},
    descs: {'es': 'Dos escriben, el grupo vota la más graciosa', 'en': 'Two write, the group votes the funniest'},
    rulesText: {
      'es': 'En cada ronda se enfrentan dos jugadores con la misma pregunta absurda ("El peor nombre para un crematorio"). Cada uno escribe su respuesta en secreto.\n\nSe muestran las dos, anónimas, y el resto vota a mano alzada. Gana la más votada: +1. Empate: nadie suma.',
      'en': 'Each round two players face the same absurd prompt ("Worst name for a crematorium"). Each secretly types an answer.\n\nBoth are shown anonymously and the rest vote by raising hands. Most votes wins +1. Tie: nobody scores.',
    },
    builder: () => const WitDuelGame(),
  ),
  GameDef(
    id: 'drawing',
    emoji: '🎨',
    group: GameGroup.passPhone,
    minPlayers: 3,
    names: {'es': 'Teléfono dibujado', 'en': 'Drawing Telephone'},
    descs: {'es': 'La frase se deforma de mano en mano', 'en': 'The idea mutates hand to hand'},
    rulesText: {
      'es': 'Una cadena que pasa por todos los jugadores. Al final se ve la secuencia completa, en orden.\n\n'
          '• Clásico: frase → dibujo → descripción del dibujo → dibujo → …\n'
          '• Réplica: solo dibujos. Cada uno copia el dibujo anterior, viéndolo, y se va degenerando poco a poco.\n'
          '• De memoria: solo dibujos. Ves el anterior unos segundos y lo dibujas de memoria.\n'
          '• Escondite: el dibujo original se parte en trozos y cada jugador ve y dibuja solo el suyo. Al final se juntan y se comparan con el original.\n\n'
          'La cadena puede empezar con una frase de la app, una frase escrita por un jugador, un dibujo libre del primer jugador o un dibujo de ejemplo de la app.\n\n'
          'Al final el grupo puede votar el mejor aporte (+1).',
      'en': 'A chain through all players. At the end the whole sequence is shown in order.\n\n'
          '• Classic: phrase → drawing → description of the drawing → drawing → …\n'
          '• Replica: drawings only. Each player copies the previous drawing while seeing it, and it slowly degenerates.\n'
          '• From memory: drawings only. You see the previous one for a few seconds and draw it from memory.\n'
          '• Hide and seek: the original drawing is cut into pieces and each player only sees and draws theirs. At the end they are put together and compared with the original.\n\n'
          'The chain can start with an app phrase, a phrase written by a player, a free drawing by the first player, or an example drawing from the app.\n\n'
          'At the end the group can vote for the best contribution (+1).',
    },
    builder: () => const DrawingGame(),
  ),
  GameDef(
    id: 'blind_ranking',
    emoji: '📊',
    group: GameGroup.passPhone,
    minPlayers: 2,
    names: {'es': 'Ranking a ciegas', 'en': 'Blind Ranking'},
    descs: {'es': 'Ordena 5 cosas sin saber qué viene', 'en': 'Rank 5 things without knowing what\'s next'},
    rulesText: {
      'es': 'Sale un tema ("Peores formas de morir") y 5 puestos vacíos. Van saliendo elementos de uno en uno y hay que colocar cada uno en un puesto libre sin saber qué viene después. Lo colocado no se mueve.\n\n'
          'Al terminar, el resto decide si el ranking se acepta (+1) o es una vergüenza (castigo).',
      'en': 'A topic appears ("Worst ways to die") with 5 empty slots. Items appear one at a time and each must go into a free slot without knowing what comes next. Placed items can\'t move.\n\n'
          'At the end, the others decide if the ranking is accepted (+1) or a disgrace (penalty).',
    },
    builder: () => const BlindRankingGame(),
  ),
  GameDef(
    id: 'suitcases',
    emoji: '🧳',
    group: GameGroup.passPhone,
    minPlayers: 2,
    names: {'es': 'Las maletas', 'en': 'The Suitcases'},
    descs: {'es': 'Abre, quédatela o cámbiala', 'en': 'Open it, keep it or swap it'},
    rulesText: {
      'es': 'Sale una misión ("Defenderte de Thanos") con 4 rondas (arma, compañero, superpoder…). En cada ronda hay 6 maletas cerradas: abres una y decides si te la quedas o la cambias. Para cambiar eliges tú otra maleta, y esa es la definitiva. Después se destapan las demás para ver qué te perdiste.\n\n'
          'Al final presentas tu combinación y el resto decide si se acepta (+1) o no (castigo).',
      'en': 'A mission appears ("Defend yourself from Thanos") with 4 rounds (weapon, sidekick, superpower…). Each round has 6 closed suitcases: open one and decide to keep it or swap. To swap you pick another suitcase yourself, and that one is final. Then the rest are opened so you see what you missed.\n\n'
          'At the end you pitch your combo and the others decide if it is accepted (+1) or not (penalty).',
    },
    builder: () => const SuitcasesGame(),
  ),
  GameDef(
    id: 'confessions',
    emoji: '🤫',
    group: GameGroup.passPhone,
    minPlayers: 3,
    names: {'es': 'Confesiones', 'en': 'Confessions'},
    descs: {'es': 'Escribe tu secreto, adivina de quién es cada uno', 'en': 'Write your secret, guess whose is whose'},
    rulesText: {
      'es': 'Sale una pregunta ("Lo más vergonzoso que hiciste borracho"). Pasando el móvil, cada uno escribe su respuesta en secreto.\n\n'
          'Después la app muestra las respuestas de una en una, sin nombre, y el grupo decide de quién es. Si aciertan, el autor tiene castigo. Si se equivocan, el autor suma 1 por haberlos engañado.',
      'en': 'A question appears ("The most embarrassing thing you did drunk"). Passing the phone, everyone secretly writes an answer.\n\n'
          'Then the app shows the answers one by one, without names, and the group decides whose it is. If they get it right, the author takes a penalty. If they get it wrong, the author scores 1 for fooling them.',
    },
    builder: () => const ConfessionsGame(),
  ),
  GameDef(
    id: 'liars_dice',
    emoji: '🎲',
    group: GameGroup.passPhone,
    minPlayers: 2,
    names: {'es': 'Mentiroso (dados)', 'en': 'Liar\'s Dice'},
    descs: {'es': 'Apuesta sobre dados que no ves, o di "¡dudo!"', 'en': 'Bid on dice you can\'t see, or call "liar!"'},
    rulesText: {
      'es': 'Cada jugador tiene 5 dados que solo ve él (botón "Ver mis dados", pasando el móvil).\n\n'
          'Por turnos se apuesta cuántos dados de un valor hay EN TOTAL en la mesa ("cinco cuatros"). Cada apuesta tiene que subir: más dados, o los mismos con un valor más alto. Los unos son comodines y cuentan como cualquier valor (se puede desactivar).\n\n'
          'En vez de subir puedes decir "¡Dudo!": se destapan todos los dados. Si había al menos esa cantidad, pierde quien dudó; si no, pierde quien apostó. El que pierde pierde un dado (y bebe). También puedes decir "¡Calzo!" si crees que hay exactamente esa cantidad: si aciertas, recuperas un dado; si fallas, pierdes uno.\n\n'
          'Quien se queda sin dados queda fuera. Gana el último que tenga dados.',
      'en': 'Each player has 5 dice only they can see ("See my dice" button, passing the phone).\n\n'
          'In turn, players bid how many dice of a value there are IN TOTAL on the table ("five fours"). Each bid must go up: more dice, or the same amount of a higher value. Ones are wild and count as any value (can be turned off).\n\n'
          'Instead of raising you can call "Liar!": all dice are revealed. If there were at least that many, the caller loses; otherwise the bidder loses. The loser loses a die (and drinks). You can also call "Exact!" if you think there are exactly that many: if right you get a die back, if wrong you lose one.\n\n'
          'Out of dice, out of the game. The last player with dice wins.',
    },
    builder: () => const LiarsDiceGame(),
  ),
  // ------------------------------------------------------------- de beber
  GameDef(
    id: 'kings_cup',
    emoji: '👑',
    group: GameGroup.drinking,
    minPlayers: 2,
    drinking: true,
    names: {'es': 'Copa del rey', 'en': 'King\'s Cup'},
    descs: {'es': 'La baraja manda', 'en': 'The deck rules'},
    rulesText: {
      'es': 'Por turnos, cada uno saca una carta y cumple su regla:\n\n'
          'A: ¡Rum!\n2: toman ellas\n3: toman ellos\n4: manos arriba (el último bebe)\n5: manos abajo (el último bebe)\n6: categoría\n7: rima\n8: nueva regla\n9: enlace\n10: tomas tú\nJ: repartes tantos tragos como la carta anterior\nQ: cascada o cambio de dirección (se elige al empezar)\nK: echa un cuarto de tu bebida en la copa. El cuarto rey se bebe la copa.\n\n'
          'Cuando alguien pierde, puedes marcarlo para que cuente en el marcador.',
      'en': 'In turn, each player draws a card and follows its rule:\n\n'
          'A: Rum!\n2: girls drink\n3: guys drink\n4: hands up (last one drinks)\n5: hands down (last one drinks)\n6: category\n7: rhyme\n8: new rule\n9: chain\n10: you drink\nJ: give out as many sips as the previous card\nQ: waterfall or reverse direction (chosen at start)\nK: pour a quarter of your drink into the cup. The fourth king drinks the cup.\n\n'
          'When someone loses, mark them so it counts on the scoreboard.',
    },
    builder: () => const KingsCupGame(),
  ),
  GameDef(
    id: 'pyramid',
    emoji: '🔺',
    group: GameGroup.drinking,
    minPlayers: 2,
    drinking: true,
    names: {'es': 'La pirámide', 'en': 'The Pyramid'},
    descs: {'es': 'Farolea, reta y termina en el autobús', 'en': 'Bluff, call it, end up on the bus'},
    rulesText: {
      'es': 'Cada jugador recibe 4 cartas, las memoriza en secreto y se ocultan. Se forma una pirámide de 15 cartas boca abajo (5 filas).\n\n'
          'Se van girando desde la base. Fila 1 = 1 trago, fila 5 = 5 tragos. Si dices que tienes una carta igual a la girada, mandas esos tragos a alguien. Puedes farolear.\n\n'
          'El acusado puede creerte (bebe) o retarte: la app comprueba tu mano. Si la tenías, él bebe el doble; si mentías, bebes tú el doble. Una carta enseñada se cambia por otra.\n\n'
          'Al final, quien más tragos acumuló sube al AUTOBÚS: tiene que acertar 4 seguidas (rojo o negro, mayor o menor, dentro o fuera, palo). Cada fallo bebe y vuelve a empezar.',
      'en': 'Each player gets 4 cards, memorizes them in secret, then they are hidden. A 15-card pyramid is laid face down (5 rows).\n\n'
          'Cards flip from the bottom row. Row 1 = 1 sip, row 5 = 5 sips. If you claim to hold a card matching the flipped one, you send those sips to someone. You may bluff.\n\n'
          'The target can believe you (drinks) or call your bluff: the app checks your hand. If you had it, they drink double; if you lied, you drink double. A revealed card is replaced.\n\n'
          'At the end, whoever drank the most rides THE BUS: guess 4 in a row (red or black, higher or lower, inside or outside, suit). Every miss means drink and start over.',
    },
    builder: () => const PyramidGame(),
  ),
  GameDef(
    id: 'most_likely',
    emoji: '👉',
    group: GameGroup.drinking,
    minPlayers: 3,
    drinking: true,
    names: {'es': '¿Quién es más probable?', 'en': 'Most Likely To'},
    descs: {'es': 'A la de 3 todos señalan', 'en': 'On 3, everyone points'},
    rulesText: {
      'es': 'Sale una frase. A la de 3, todos señalan a la vez a quien crean más probable. El más señalado tiene castigo (si hay empate, todos los empatados).',
      'en': 'A prompt appears. On 3, everyone points at once at whoever is most likely. The most pointed-at player gets a penalty (ties: all tied players).',
    },
    builder: () => const MostLikelyGame(),
  ),
  GameDef(
    id: 'never',
    emoji: '🙊',
    group: GameGroup.drinking,
    minPlayers: 2,
    drinking: true,
    names: {'es': 'Yo nunca', 'en': 'Never Have I Ever'},
    descs: {'es': 'Quien lo haya hecho, bebe', 'en': 'If you did it, you drink'},
    rulesText: {
      'es': 'Sale un "Yo nunca…". Quien SÍ lo haya hecho, bebe (o pierde un punto). Se vale pedir detalles.',
      'en': 'A "Never have I ever…" appears. Whoever HAS done it drinks (or loses a point). Asking for details is encouraged.',
    },
    builder: () => const NeverGame(),
  ),
  GameDef(
    id: 'truth_dare',
    emoji: '😈',
    group: GameGroup.drinking,
    minPlayers: 2,
    drinking: true,
    names: {'es': 'Verdad o reto', 'en': 'Truth or Dare'},
    descs: {'es': 'Negarse sale caro', 'en': 'Refusing costs you'},
    rulesText: {
      'es': 'Por turnos, cada uno elige verdad o reto. Si cumple, no pasa nada. Si se niega, castigo doble.',
      'en': 'In turn, each player picks truth or dare. Do it and nothing happens. Refuse and take a double penalty.',
    },
    builder: () => const TruthDareGame(),
  ),
  GameDef(
    id: 'would_rather',
    emoji: '⚖️',
    group: GameGroup.drinking,
    minPlayers: 3,
    drinking: true,
    names: {'es': '¿Qué prefieres?', 'en': 'Would You Rather'},
    descs: {'es': 'Vota y que beba la minoría', 'en': 'Vote, the minority drinks'},
    rulesText: {
      'es': 'Sale un dilema. A la de 3, todos votan a la vez (mano arriba = A, mano abajo = B). La minoría tiene castigo. Si hay empate, beben todos.',
      'en': 'A dilemma appears. On 3, everyone votes at once (hand up = A, hand down = B). The minority gets a penalty. On a tie, everyone drinks.',
    },
    builder: () => const WouldRatherGame(),
  ),
  GameDef(
    id: 'paranoia',
    emoji: '👀',
    group: GameGroup.drinking,
    minPlayers: 3,
    drinking: true,
    names: {'es': 'Paranoia', 'en': 'Paranoia'},
    descs: {'es': 'Una pregunta secreta, un nombre en voz alta', 'en': 'A secret question, a name out loud'},
    rulesText: {
      'es': 'Le pasas el móvil a alguien: solo esa persona lee la pregunta (siempre se responde con alguien del grupo) y dice el nombre en voz alta.\n\n'
          'La persona nombrada puede beber (o perder un punto) para lanzar una moneda: si sale cara, se revela la pregunta a todos. Si sale cruz, se queda con la duda.',
      'en': 'Pass the phone to someone: only they read the question (always answered with someone in the group) and say the name out loud.\n\n'
          'The named person can drink (or lose a point) to flip a coin: heads, the question is revealed to all. Tails, they never know.',
    },
    builder: () => const ParanoiaGame(),
  ),
  GameDef(
    id: 'bottle',
    emoji: '🍾',
    group: GameGroup.drinking,
    minPlayers: 2,
    drinking: true,
    names: {'es': 'La botella', 'en': 'Spin the Bottle'},
    descs: {'es': 'Gira, elige a dos y que se las arreglen', 'en': 'Spin, pick two, let them deal with it'},
    rulesText: {
      'es': 'La app gira la botella dos veces: la primera elige a quien hace (A) y la segunda a quien le toca (B). Luego sale un reto o una pregunta entre los dos.\n\n'
          'Si se cumple, no pasa nada. Si alguien se niega, castigo doble para quien se niegue.',
      'en': 'The app spins the bottle twice: the first spin picks who does it (A) and the second who it\'s done to (B). Then a dare or a question between them appears.\n\n'
          'Do it and nothing happens. Whoever refuses takes a double penalty.',
    },
    builder: () => const BottleGame(),
  ),
];
