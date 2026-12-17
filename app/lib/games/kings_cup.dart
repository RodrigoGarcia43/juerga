import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'cards.dart';
import 'common.dart';

const Strings _s = {
  'es': {
    'qRule': 'La Q es…',
    'waterfall': 'Cascada (cerveza)',
    'reverse': 'Cambio de dirección (algo fuerte)',
    'startGame': 'Barajar y empezar',
    'tapDeck': 'Toca el mazo para sacar carta',
    'left': 'Quedan {n}',
    'kings': 'Reyes {k}/4',
    'r1': '¡Rum!',
    'r2': 'Toman ellas',
    'r3': 'Toman ellos',
    'r4': 'Manos arriba: el último en levantarlas bebe',
    'r5': 'Manos abajo: el último en bajarlas bebe',
    'r6': 'Categoría: di una y vayan en ronda. Quien falle o repita bebe',
    'r7': 'Rima: di una palabra y vayan rimando en ronda. Quien falle bebe',
    'r8': 'Nueva regla: inventa una que dure toda la partida',
    'r9': 'Enlace: di una palabra y el siguiente otra relacionada con la anterior. Quien se trabe bebe',
    'r10': 'Tomas tú',
    'r11': 'Reparte {n} tragos (lo que valía la carta anterior)',
    'r12w': 'Cascada: todos beben a la vez y nadie puede parar hasta que pare el anterior',
    'r12r': 'Cambio de dirección: ahora el turno va al revés',
    'r13': 'Rey {k}/4: echa un cuarto de tu bebida en la copa',
    'r13last': '¡Cuarto rey! Bébete la copa del rey',
    'whoLoses': '¿Quién pierde?',
    'whoDrinks': '¿Quiénes beben?',
    'giveTo': '¿A quién se los das? ({n} cada uno)',
    'distribute': 'Repartir {n}',
    'newRule': 'Escribe la nueva regla',
    'addRule': 'Añadir regla',
    'rulesList': 'Reglas activas',
    'noRules': 'Todavía no hay reglas inventadas',
    'deckDone': 'Se acabó la baraja',
    'deckDoneSub': 'Si alguien sigue en pie, el juego fue demasiado suave.',
    'direction': 'Sentido',
  },
  'en': {
    'qRule': 'Queen means…',
    'waterfall': 'Waterfall (beer)',
    'reverse': 'Reverse direction (hard stuff)',
    'startGame': 'Shuffle and start',
    'tapDeck': 'Tap the deck to draw',
    'left': '{n} left',
    'kings': 'Kings {k}/4',
    'r1': 'Rum!',
    'r2': 'Girls drink',
    'r3': 'Guys drink',
    'r4': 'Hands up: last one to raise them drinks',
    'r5': 'Hands down: last one to lower them drinks',
    'r6': 'Category: name one and go around. Whoever fails or repeats drinks',
    'r7': 'Rhyme: say a word and go around rhyming. Whoever fails drinks',
    'r8': 'New rule: make up one that lasts all game',
    'r9': 'Chain: say a word, next player says one related to it, and so on. Whoever stalls drinks',
    'r10': 'You drink',
    'r11': 'Give out {n} sips (the previous card\'s value)',
    'r12w': 'Waterfall: everyone drinks, nobody stops until the person before them stops',
    'r12r': 'Reverse: turns now go the other way',
    'r13': 'King {k}/4: pour a quarter of your drink into the cup',
    'r13last': 'Fourth king! Drink the King\'s Cup',
    'whoLoses': 'Who lost?',
    'whoDrinks': 'Who drinks?',
    'giveTo': 'Who gets them? ({n} each)',
    'distribute': 'Give out {n}',
    'newRule': 'Write the new rule',
    'addRule': 'Add rule',
    'rulesList': 'Active rules',
    'noRules': 'No custom rules yet',
    'deckDone': 'Deck finished',
    'deckDoneSub': 'If anyone is still standing, it was too soft.',
    'direction': 'Direction',
  },
};

class KingsCupGame extends StatefulWidget {
  const KingsCupGame({super.key});
  @override
  State<KingsCupGame> createState() => _KingsCupGameState();
}

class _KingsCupGameState extends State<KingsCupGame> {
  static const id = 'kings_cup';
  final raw = <String, num>{};
  bool started = false;
  String qMode = 'waterfall';
  List<PlayingCardData> deck = [];
  PlayingCardData? card;
  PlayingCardData? prev;
  int turn = 0;
  int dir = 1;
  int kings = 0;
  final rules = <String>[];
  final outcome = <(Player, String)>[];
  final ruleCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    qMode = context.read<AppState>().configFor(id)['qMode'] ?? 'waterfall';
  }

  @override
  void dispose() {
    ruleCtrl.dispose();
    super.dispose();
  }

  void _start() {
    context.read<AppState>().saveConfig(id, {'qMode': qMode});
    setState(() {
      deck = buildDeck();
      started = true;
      turn = rng.nextInt(sessionPlayers(context).length);
    });
  }

  void _draw() {
    if (deck.isEmpty) return;
    final players = sessionPlayers(context);
    setState(() {
      if (card != null) {
        turn = (turn + dir) % players.length;
        if (turn < 0) turn += players.length;
      }
      prev = card;
      card = deck.removeLast();
      outcome.clear();
      ruleCtrl.clear();
    });
    Sfx.play('flip');
    final c = card!;
    final p = players[turn % players.length];
    if (c.rank == 10) {
      setState(() => outcome.add((p, penalize(raw, p.id))));
    } else if (c.rank == 12 && qMode == 'reverse') {
      setState(() => dir = -dir);
    } else if (c.rank == 13) {
      setState(() => kings++);
      if (kings == 4) {
        Sfx.play('boom');
        Sfx.vibrate(heavy: true);
        setState(() => outcome.add((p, penalize(raw, p.id, 4))));
      }
    }
  }

  String _ruleText(PlayingCardData c) {
    switch (c.rank) {
      case 11:
        return trg(_s, 'r11', {'n': prev?.drinkValue ?? 1});
      case 12:
        return trg(_s, qMode == 'waterfall' ? 'r12w' : 'r12r');
      case 13:
        return kings >= 4 ? trg(_s, 'r13last') : trg(_s, 'r13', {'k': kings});
      default:
        return trg(_s, 'r${c.rank}');
    }
  }

  Future<void> _pickLosers(String title, int n) async {
    final sel = await pickPlayers(context,
        players: sessionPlayers(context), title: title, multi: true, allowNone: true);
    if (sel == null || !mounted) return;
    setState(() {
      for (final p in sel) {
        outcome.add((p, penalize(raw, p.id, n)));
      }
    });
    if (sel.isNotEmpty) Sfx.play('wrong');
  }

  void _showRules() => showModalBottomSheet(
        context: context,
        backgroundColor: C.surface,
        builder: (c) => SafeArea(
          child: ListView(padding: const EdgeInsets.all(16), shrinkWrap: true, children: [
            Text(trg(_s, 'rulesList'), style: display(24), textAlign: TextAlign.center),
            const SizedBox(height: 10),
            if (rules.isEmpty)
              Text(trg(_s, 'noRules'), style: const TextStyle(color: C.muted), textAlign: TextAlign.center),
            for (var i = 0; i < rules.length; i++)
              ListTile(leading: Text('${i + 1}.', style: display(18, color: C.yellow)), title: Text(rules[i])),
          ]),
        ),
      );

  Widget _actions(PlayingCardData c) {
    final r = c.rank;
    final buttons = <Widget>[];
    if ([4, 5, 6, 7, 9].contains(r) || (r == 12 && qMode == 'waterfall')) {
      buttons.add(OutlinedButton.icon(
          onPressed: () => _pickLosers(trg(_s, 'whoLoses'), 1),
          icon: const Icon(Icons.thumb_down_alt_outlined),
          label: Text(trg(_s, 'whoLoses'))));
    } else if (r == 2 || r == 3) {
      buttons.add(OutlinedButton.icon(
          onPressed: () => _pickLosers(trg(_s, 'whoDrinks'), 1),
          icon: const Icon(Icons.local_bar_rounded),
          label: Text(trg(_s, 'whoDrinks'))));
    } else if (r == 11) {
      final n = prev?.drinkValue ?? 1;
      buttons.add(OutlinedButton.icon(
          onPressed: () => _pickLosers(trg(_s, 'giveTo', {'n': n}), n),
          icon: const Icon(Icons.call_split_rounded),
          label: Text(trg(_s, 'distribute', {'n': n}))));
    } else if (r == 8) {
      buttons.add(Row(children: [
        Expanded(
          child: TextField(
            controller: ruleCtrl,
            decoration: InputDecoration(hintText: trg(_s, 'newRule')),
            textCapitalization: TextCapitalization.sentences,
          ),
        ),
        const SizedBox(width: 8),
        IconButton.filled(
          onPressed: () {
            final t = ruleCtrl.text.trim();
            if (t.isEmpty) return;
            setState(() {
              rules.add(t);
              ruleCtrl.clear();
            });
            FocusScope.of(context).unfocus();
          },
          icon: const Icon(Icons.add),
        ),
      ]));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: buttons);
  }

  @override
  Widget build(BuildContext context) {
    final players = sessionPlayers(context);
    if (!started) {
      return GameShell(
        gameId: id,
        raw: raw,
        body: ListView(padding: const EdgeInsets.all(20), children: [
          const Center(child: Text('👑', style: TextStyle(fontSize: 90))),
          const SizedBox(height: 12),
          ChoiceRow<String>(
            label: trg(_s, 'qRule'),
            options: const ['waterfall', 'reverse'],
            value: qMode,
            labelOf: (o) => trg(_s, o),
            onChanged: (v) => setState(() => qMode = v),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(onPressed: _start, icon: const Icon(Icons.style_rounded), label: Text(trg(_s, 'startGame'))),
        ]),
      );
    }

    final p = players[turn % players.length];
    final c = card;
    final finished = deck.isEmpty;
    return GameShell(
      gameId: id,
      raw: raw,
      extraActions: [
        IconButton(icon: const Icon(Icons.gavel_rounded), tooltip: trg(_s, 'rulesList'), onPressed: _showRules),
      ],
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Row(children: [
            Expanded(child: PlayerBadge(p, size: 44)),
            Icon(dir == 1 ? Icons.rotate_right_rounded : Icons.rotate_left_rounded, color: C.cyan),
            const SizedBox(width: 10),
            Pill(trg(_s, 'kings', {'k': kings}), color: C.yellow),
          ]),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                Column(children: [
                  PlayingCard(
                    faceUp: false,
                    width: 70,
                    onTap: finished ? null : _draw,
                    card: deck.isEmpty ? null : deck.last,
                  ),
                  const SizedBox(height: 4),
                  Text(trg(_s, 'left', {'n': deck.length}), style: const TextStyle(color: C.muted)),
                ]),
                const SizedBox(width: 18),
                PlayingCard(key: ValueKey(52 - deck.length), card: c, faceUp: c != null, width: 170, onTap: finished ? null : _draw),
              ]),
              const SizedBox(height: 18),
              if (c == null)
                Text(trg(_s, 'tapDeck'), style: display(22, color: C.muted), textAlign: TextAlign.center)
              else ...[
                Text(_ruleText(c), style: display(c.rank == 1 ? 48 : 26), textAlign: TextAlign.center),
                const SizedBox(height: 14),
                _actions(c),
              ],
              if (outcome.isNotEmpty) ...[
                const SizedBox(height: 14),
                Wrap(spacing: 12, runSpacing: 10, alignment: WrapAlignment.center, children: [
                  for (final (op, txt) in outcome)
                    Column(mainAxisSize: MainAxisSize.min, children: [
                      AvatarImg(op.avatar, size: 46),
                      Text(playerName(op), style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text(txt, style: const TextStyle(color: C.yellow, fontSize: 12)),
                    ]),
                ]),
              ],
              if (finished) ...[
                const SizedBox(height: 24),
                Text(trg(_s, 'deckDone'), style: display(30, color: C.yellow)),
                Text(trg(_s, 'deckDoneSub'), style: const TextStyle(color: C.muted), textAlign: TextAlign.center),
              ],
            ]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity,
            child: finished
                ? FilledButton.icon(
                    onPressed: () => finishGame(context, id, raw),
                    icon: const Icon(Icons.emoji_events),
                    label: Text(tr('finishGame')))
                : FilledButton.icon(
                    onPressed: _draw,
                    icon: const Icon(Icons.style_rounded),
                    label: Text(c == null ? tr('start') : tr('next'))),
          ),
        ),
      ]),
    );
  }
}
