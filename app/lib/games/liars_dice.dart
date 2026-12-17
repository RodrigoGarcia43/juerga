import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'common.dart';

const Strings _s = {
  'es': {
    'dicePer': 'Dados por jugador',
    'onesWild': 'Los unos son comodines',
    'onesWildDesc': 'Cuentan como cualquier valor',
    'exactOn': 'Se puede calzar',
    'exactOnDesc': 'Acertar la cantidad exacta devuelve un dado',
    'start': 'Repartir dados',
    'round': 'Ronda {n}',
    'reviewTitle': 'Que cada uno mire sus dados',
    'reviewSkip': 'Saltar el repaso',
    'yourDice': 'Tus dados',
    'hideAndPass': 'Ocultar y pasar',
    'hide': 'Ocultar',
    'seeMyDice': 'Ver mis dados',
    'whoLooks': '¿Quién mira sus dados?',
    'turn': 'Le toca a',
    'currentBid': 'Apuesta actual',
    'noBid': 'Todavía no hay apuesta',
    'by': 'de {name}',
    'totalDice': '{n} dados en la mesa',
    'qty': 'Cantidad',
    'face': 'Valor',
    'bid': 'Apostar',
    'invalid': 'Tiene que subir la apuesta',
    'doubt': '¡Dudo!',
    'exact': '¡Calzo!',
    'reveal': 'Se destapan los dados',
    'counted': 'Hay {n}',
    'bidWas': 'La apuesta era {q} × ',
    'calledDoubt': '{name} dudó',
    'calledExact': '{name} calzó',
    'losesDie': '{name} pierde un dado',
    'gainsDie': '{name} acierta y recupera un dado',
    'eliminated': '{name} queda fuera',
    'nextRound': 'Siguiente ronda',
    'winner': '¡Gana {name}!',
    'results': 'Ver resultados',
    'log': 'Últimas apuestas',
    'logBid': '{name}: {q} × {f}',
    'onesRule': 'Con unos comodines: a unos basta la mitad (redondeando hacia arriba); de unos a otro valor, el doble más uno.',
  },
  'en': {
    'dicePer': 'Dice per player',
    'onesWild': 'Ones are wild',
    'onesWildDesc': 'They count as any value',
    'exactOn': '"Exact" call allowed',
    'exactOnDesc': 'Calling the exact amount gives a die back',
    'start': 'Deal the dice',
    'round': 'Round {n}',
    'reviewTitle': 'Everyone checks their dice',
    'reviewSkip': 'Skip the check',
    'yourDice': 'Your dice',
    'hideAndPass': 'Hide and pass',
    'hide': 'Hide',
    'seeMyDice': 'See my dice',
    'whoLooks': 'Who checks their dice?',
    'turn': 'Turn of',
    'currentBid': 'Current bid',
    'noBid': 'No bid yet',
    'by': 'by {name}',
    'totalDice': '{n} dice on the table',
    'qty': 'Amount',
    'face': 'Value',
    'bid': 'Bid',
    'invalid': 'The bid has to go up',
    'doubt': 'Liar!',
    'exact': 'Exact!',
    'reveal': 'Dice revealed',
    'counted': 'There are {n}',
    'bidWas': 'The bid was {q} × ',
    'calledDoubt': '{name} called liar',
    'calledExact': '{name} called exact',
    'losesDie': '{name} loses a die',
    'gainsDie': '{name} nails it and gets a die back',
    'eliminated': '{name} is out',
    'nextRound': 'Next round',
    'winner': '{name} wins!',
    'results': 'See results',
    'log': 'Latest bids',
    'logBid': '{name}: {q} × {f}',
    'onesRule': 'With wild ones: bidding on ones needs only half (rounded up); from ones to another value, double plus one.',
  },
};

// ---------------------------------------------------------------------------
// Lógica pura (testeada en test/liars_dice_test.dart)
// ---------------------------------------------------------------------------

/// ¿Es [qty]×[face] una subida válida sobre la apuesta anterior?
/// Sin apuesta previa ([prevQty] null) vale cualquier cantidad ≥ 1.
/// Con unos comodines se aplica la regla de Perudo: pasar a unos exige al
/// menos la mitad redondeando hacia arriba; salir de unos, el doble más uno.
bool isValidRaise(int? prevQty, int? prevFace, int qty, int face, {required bool onesWild}) {
  if (qty < 1 || face < 1 || face > 6) return false;
  if (prevQty == null || prevFace == null) return true;
  bool normal() => qty > prevQty || (qty == prevQty && face > prevFace);
  if (!onesWild) return normal();
  final prevOnes = prevFace == 1, newOnes = face == 1;
  if (!prevOnes && !newOnes) return normal();
  if (!prevOnes && newOnes) return qty >= (prevQty + 1) ~/ 2;
  if (prevOnes && newOnes) return qty > prevQty;
  return qty >= prevQty * 2 + 1;
}

/// Cuántos dados cuentan para [face]. Con comodines, los unos cuentan para
/// cualquier valor distinto de 1.
int countDice(Iterable<int> dice, int face, {required bool onesWild}) =>
    dice.where((d) => d == face || (onesWild && face != 1 && d == 1)).length;

bool _counts(int d, int face, bool onesWild) => d == face || (onesWild && face != 1 && d == 1);

// ---------------------------------------------------------------------------
// Dado dibujado
// ---------------------------------------------------------------------------

class DieFace extends StatelessWidget {
  final int value;
  final double size;
  final bool highlight;
  final bool dim;
  const DieFace(this.value, {super.key, this.size = 44, this.highlight = false, this.dim = false});

  static const _pips = <int, List<Alignment>>{
    1: [Alignment.center],
    2: [Alignment.topRight, Alignment.bottomLeft],
    3: [Alignment.topRight, Alignment.center, Alignment.bottomLeft],
    4: [Alignment.topLeft, Alignment.topRight, Alignment.bottomLeft, Alignment.bottomRight],
    5: [Alignment.topLeft, Alignment.topRight, Alignment.center, Alignment.bottomLeft, Alignment.bottomRight],
    6: [
      Alignment.topLeft,
      Alignment.topRight,
      Alignment.centerLeft,
      Alignment.centerRight,
      Alignment.bottomLeft,
      Alignment.bottomRight
    ],
  };

  @override
  Widget build(BuildContext context) {
    final pip = size * 0.18;
    return Opacity(
      opacity: dim ? 0.3 : 1,
      child: Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(size * 0.14),
        decoration: BoxDecoration(
          color: highlight ? C.yellow : Colors.white,
          borderRadius: BorderRadius.circular(size * 0.2),
          border: Border.all(color: highlight ? C.orange : const Color(0xFFCCC4DD), width: 2),
          boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 3, offset: Offset(0, 2))],
        ),
        child: Stack(children: [
          for (final a in _pips[value.clamp(1, 6)]!)
            Align(
              alignment: a,
              child: Container(
                width: pip,
                height: pip,
                decoration: BoxDecoration(color: value == 1 ? C.red : Colors.black, shape: BoxShape.circle),
              ),
            ),
        ]),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Juego
// ---------------------------------------------------------------------------

enum _P { config, review, table, reveal, winner }

class _Bid {
  final int qty;
  final int face;
  final String by;
  const _Bid(this.qty, this.face, this.by);
}

class LiarsDiceGame extends StatefulWidget {
  const LiarsDiceGame({super.key});
  @override
  State<LiarsDiceGame> createState() => _LiarsDiceGameState();
}

class _LiarsDiceGameState extends State<LiarsDiceGame> {
  static const id = 'liars_dice';
  final raw = <String, num>{};
  _P phase = _P.config;

  int dicePer = 5;
  bool onesWild = true;
  bool exactOn = true;

  late List<Player> ps;
  final count = <String, int>{};
  final dice = <String, List<int>>{};
  int turnIdx = 0;
  int round = 0;
  int eliminatedSoFar = 0;
  _Bid? bid;
  final log = <String>[];

  // selector de apuesta
  int selQty = 1;
  int selFace = 2;

  // repaso de dados
  int reviewIdx = 0;
  bool reviewShowing = false;

  // resolución
  String? callerId;
  bool callWasExact = false;
  int counted = 0;
  final outcome = <String>[];
  Player? winner;

  @override
  void initState() {
    super.initState();
    final cfg = context.read<AppState>().configFor(id);
    dicePer = (cfg['dice'] as int?) ?? 5;
    onesWild = (cfg['onesWild'] as bool?) ?? true;
    exactOn = (cfg['exact'] as bool?) ?? true;
    ps = [...sessionPlayers(context)]..shuffle(rng);
  }

  void _saveCfg() =>
      context.read<AppState>().saveConfig(id, {'dice': dicePer, 'onesWild': onesWild, 'exact': exactOn});

  List<Player> get alive => ps.where((p) => (count[p.id] ?? 0) > 0).toList();
  int get totalDice => alive.fold(0, (a, p) => a + count[p.id]!);
  Player get current => ps[turnIdx % ps.length];
  Player _byId(String pid) => ps.firstWhere((p) => p.id == pid);

  void _start() {
    _saveCfg();
    for (final p in ps) {
      count[p.id] = dicePer;
    }
    turnIdx = 0;
    _newRound();
  }

  void _newRound() {
    round++;
    for (final p in ps) {
      final n = count[p.id] ?? 0;
      dice[p.id] = [for (var i = 0; i < n; i++) rng.nextInt(6) + 1];
    }
    bid = null;
    log.clear();
    selQty = 1;
    selFace = 2;
    _skipDead();
    reviewIdx = 0;
    reviewShowing = false;
    Sfx.play('flip');
    setState(() => phase = _P.review);
  }

  void _skipDead() {
    var guard = 0;
    while ((count[current.id] ?? 0) == 0 && guard++ < ps.length) {
      turnIdx = (turnIdx + 1) % ps.length;
    }
  }

  void _nextTurn() {
    turnIdx = (turnIdx + 1) % ps.length;
    _skipDead();
  }

  // ------------------------------------------------------------ apuestas
  bool get _selValid =>
      selQty <= totalDice && isValidRaise(bid?.qty, bid?.face, selQty, selFace, onesWild: onesWild);

  /// Pone el selector en la apuesta válida mínima para la cara elegida.
  void _suggestFor(int face) {
    selFace = face;
    if (bid == null) {
      selQty = selQty.clamp(1, totalDice);
      return;
    }
    var q = 1;
    while (q <= totalDice && !isValidRaise(bid!.qty, bid!.face, q, face, onesWild: onesWild)) {
      q++;
    }
    selQty = q.clamp(1, totalDice);
  }

  void _placeBid() {
    if (!_selValid) return;
    final p = current;
    setState(() {
      bid = _Bid(selQty, selFace, p.id);
      log.insert(0, trg(_s, 'logBid', {'name': playerName(p), 'q': selQty, 'f': selFace}));
      if (log.length > 5) log.removeLast();
      _nextTurn();
      _suggestFor(selFace);
    });
    Sfx.play('tick');
  }

  // ---------------------------------------------------------- resolución
  void _call({required bool exact}) {
    final b = bid;
    if (b == null) return;
    final caller = current;
    final all = [for (final p in alive) ...dice[p.id]!];
    counted = countDice(all, b.face, onesWild: onesWild);
    callerId = caller.id;
    callWasExact = exact;
    outcome.clear();
    String? loserId;
    if (exact) {
      if (counted == b.qty) {
        count[caller.id] = (count[caller.id]! + 1).clamp(0, dicePer);
        award(raw, caller.id, 1);
        outcome.add(trg(_s, 'gainsDie', {'name': playerName(caller)}));
        Sfx.play('correct');
        turnIdx = ps.indexOf(caller);
      } else {
        loserId = caller.id;
      }
    } else {
      loserId = counted >= b.qty ? caller.id : b.by;
    }
    if (loserId != null) _loseDie(loserId);
    Sfx.vibrate(heavy: true);
    setState(() => phase = _P.reveal);
  }

  void _loseDie(String pid) {
    final p = _byId(pid);
    count[pid] = count[pid]! - 1;
    outcome.add('${trg(_s, 'losesDie', {'name': playerName(p)})} · ${penalize(raw, pid, 1)}');
    Sfx.play('boom');
    if (count[pid] == 0) {
      award(raw, pid, eliminatedSoFar);
      eliminatedSoFar++;
      outcome.add(trg(_s, 'eliminated', {'name': playerName(p)}));
    }
    turnIdx = ps.indexOf(p);
    _skipDead();
  }

  void _afterReveal() {
    final left = alive;
    if (left.length <= 1) {
      winner = left.isEmpty ? null : left.first;
      if (winner != null) award(raw, winner!.id, ps.length);
      Sfx.play('win');
      setState(() => phase = _P.winner);
      return;
    }
    _newRound();
  }

  // ------------------------------------------------------- dados privados
  Future<void> _seeMyDice() async {
    final p = (await pickPlayers(context, players: alive, title: trg(_s, 'whoLooks')))?.firstOrNull;
    if (p == null || !mounted) return;
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => _PrivateDice(player: p, dice: dice[p.id]!),
    ));
  }

  // ------------------------------------------------------------------ UI
  Widget _config() => Column(children: [
        Expanded(
          child: ListView(padding: const EdgeInsets.all(20), children: [
            const Center(child: Text('🎲', style: TextStyle(fontSize: 64))),
            ChoiceRow<int>(
              label: trg(_s, 'dicePer'),
              options: const [3, 4, 5],
              value: dicePer,
              labelOf: (v) => '$v',
              onChanged: (v) => setState(() => dicePer = v),
            ),
            SwitchRow(
              label: trg(_s, 'onesWild'),
              desc: trg(_s, 'onesWildDesc'),
              value: onesWild,
              onChanged: (v) => setState(() => onesWild = v),
            ),
            SwitchRow(
              label: trg(_s, 'exactOn'),
              desc: trg(_s, 'exactOnDesc'),
              value: exactOn,
              onChanged: (v) => setState(() => exactOn = v),
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(width: double.infinity, child: FilledButton(onPressed: _start, child: Text(trg(_s, 'start')))),
        ),
      ]);

  Widget _diceRow(List<int> ds, {double size = 44, int? face}) => Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.center,
        children: [
          for (final d in ds)
            DieFace(d,
                size: size,
                highlight: face != null && _counts(d, face, onesWild),
                dim: face != null && !_counts(d, face, onesWild)),
        ],
      );

  Widget _review() {
    final list = alive;
    if (reviewIdx >= list.length) {
      // terminado el repaso
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && phase == _P.review) setState(() => phase = _P.table);
      });
      return const LoadingView();
    }
    final p = list[reviewIdx];
    if (!reviewShowing) {
      return Column(children: [
        Expanded(
          child: PassPhone(
            player: p,
            subtitle: '${trg(_s, 'round', {'n': round})} · ${trg(_s, 'reviewTitle')}',
            onReady: () => setState(() => reviewShowing = true),
          ),
        ),
        TextButton(
          onPressed: () => setState(() => phase = _P.table),
          child: Text(trg(_s, 'reviewSkip')),
        ),
        const SizedBox(height: 8),
      ]);
    }
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(children: [
        Text(tr('onlyYou', {'name': playerName(p)}), style: display(18, color: C.muted)),
        const SizedBox(height: 8),
        Text(trg(_s, 'yourDice'), style: display(28)),
        const Spacer(),
        _diceRow(dice[p.id]!, size: 64),
        const Spacer(),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () => setState(() {
              reviewShowing = false;
              reviewIdx++;
            }),
            child: Text(trg(_s, 'hideAndPass')),
          ),
        ),
      ]),
    );
  }

  Widget _playersStrip() => SizedBox(
        height: 78,
        child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
          for (final p in ps)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Opacity(
                opacity: (count[p.id] ?? 0) == 0 ? 0.3 : 1,
                child: Column(children: [
                  AvatarImg(p.avatar,
                      size: 42, ring: p.id == current.id && (count[p.id] ?? 0) > 0, ringColor: C.yellow),
                  const SizedBox(height: 2),
                  Text('🎲 ${count[p.id] ?? 0}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                ]),
              ),
            ),
        ]),
      );

  Widget _table() {
    final p = current;
    final b = bid;
    return Column(children: [
      const SizedBox(height: 6),
      _playersStrip(),
      Expanded(
        child: ListView(padding: const EdgeInsets.symmetric(horizontal: 16), children: [
          Center(child: Text(trg(_s, 'totalDice', {'n': totalDice}), style: const TextStyle(color: C.muted))),
          const SizedBox(height: 8),
          Card(
            color: C.surface2,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                Text(trg(_s, 'currentBid'), style: display(18, color: C.muted)),
                const SizedBox(height: 8),
                if (b == null)
                  Text(trg(_s, 'noBid'), style: display(22))
                else ...[
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text('${b.qty} ×', style: display(42, color: C.yellow)),
                    const SizedBox(width: 10),
                    DieFace(b.face, size: 48),
                  ]),
                  const SizedBox(height: 4),
                  Text(trg(_s, 'by', {'name': playerName(_byId(b.by))}), style: const TextStyle(color: C.muted)),
                ],
              ]),
            ),
          ),
          const SizedBox(height: 10),
          Text(trg(_s, 'turn'), style: display(16, color: C.muted), textAlign: TextAlign.center),
          Center(child: PlayerBadge(p, size: 48)),
          const SizedBox(height: 10),
          StepperRow(
            label: trg(_s, 'qty'),
            value: selQty.clamp(1, totalDice),
            min: 1,
            max: totalDice,
            onChanged: (v) => setState(() => selQty = v),
          ),
          Text(trg(_s, 'face'), style: display(18)),
          const SizedBox(height: 6),
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            for (var f = 1; f <= 6; f++)
              GestureDetector(
                onTap: () => setState(() => _suggestFor(f)),
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: f == selFace ? C.pink : Colors.transparent, width: 3),
                  ),
                  child: DieFace(f, size: 40),
                ),
              ),
          ]),
          if (onesWild) ...[
            const SizedBox(height: 6),
            Text(trg(_s, 'onesRule'), style: const TextStyle(color: C.muted, fontSize: 12), textAlign: TextAlign.center),
          ],
          if (log.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(trg(_s, 'log'), style: display(14, color: C.muted)),
            for (final l in log) Text(l, style: const TextStyle(color: C.muted)),
          ],
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: _seeMyDice,
            icon: const Icon(Icons.visibility_rounded),
            label: Text(trg(_s, 'seeMyDice')),
          ),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: Column(children: [
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _selValid ? _placeBid : null,
              icon: const Icon(Icons.trending_up_rounded),
              label: Text(_selValid ? '${trg(_s, 'bid')} $selQty × $selFace' : trg(_s, 'invalid')),
            ),
          ),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: C.red),
                onPressed: b == null ? null : () => _call(exact: false),
                child: Text(trg(_s, 'doubt')),
              ),
            ),
            if (exactOn) ...[
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: C.cyan, foregroundColor: Colors.black),
                  onPressed: b == null ? null : () => _call(exact: true),
                  child: Text(trg(_s, 'exact')),
                ),
              ),
            ],
          ]),
        ]),
      ),
    ]);
  }

  Widget _reveal() {
    final b = bid!;
    final caller = _byId(callerId!);
    return Column(children: [
      Expanded(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Text(trg(_s, 'reveal'), style: display(26), textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text(
            trg(_s, callWasExact ? 'calledExact' : 'calledDoubt', {'name': playerName(caller)}),
            style: const TextStyle(color: C.muted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(trg(_s, 'bidWas', {'q': b.qty}), style: display(22)),
            DieFace(b.face, size: 34),
          ]),
          const SizedBox(height: 6),
          Center(child: Text(trg(_s, 'counted', {'n': counted}), style: display(40, color: C.yellow))),
          const SizedBox(height: 10),
          for (final p in ps)
            if ((dice[p.id] ?? const []).isNotEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Row(children: [
                    AvatarImg(p.avatar, size: 36),
                    const SizedBox(width: 10),
                    Expanded(child: _diceRow(dice[p.id]!, size: 34, face: b.face)),
                  ]),
                ),
              ),
          const SizedBox(height: 8),
          for (final o in outcome)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Center(child: Pill(o, color: C.yellow)),
            ),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton(onPressed: _afterReveal, child: Text(trg(_s, 'nextRound'))),
        ),
      ),
    ]);
  }

  Widget _winner() => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(children: [
          const Spacer(),
          const Text('🏆', style: TextStyle(fontSize: 90)),
          if (winner != null) ...[
            PlayerBadge(winner!, size: 110, vertical: true),
            const SizedBox(height: 12),
            Text(trg(_s, 'winner', {'name': playerName(winner!)}), style: display(34, color: C.yellow)),
          ],
          const Spacer(),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => finishGame(context, id, raw),
              child: Text(trg(_s, 'results')),
            ),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    return GameShell(
      gameId: id,
      raw: raw,
      canFinish: phase != _P.reveal,
      body: switch (phase) {
        _P.config => _config(),
        _P.review => _review(),
        _P.table => _table(),
        _P.reveal => _reveal(),
        _P.winner => _winner(),
      },
    );
  }
}

/// Pantalla privada para mirar los dados propios.
class _PrivateDice extends StatefulWidget {
  final Player player;
  final List<int> dice;
  const _PrivateDice({required this.player, required this.dice});
  @override
  State<_PrivateDice> createState() => _PrivateDiceState();
}

class _PrivateDiceState extends State<_PrivateDice> {
  bool ready = false;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: !ready
            ? PassPhone(player: widget.player, onReady: () => setState(() => ready = true))
            : Padding(
                padding: const EdgeInsets.all(20),
                child: Column(children: [
                  Text(tr('onlyYou', {'name': playerName(widget.player)}), style: display(18, color: C.muted)),
                  const SizedBox(height: 8),
                  Text(trg(_s, 'yourDice'), style: display(28)),
                  const Spacer(),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    alignment: WrapAlignment.center,
                    children: [for (final d in widget.dice) DieFace(d, size: 64)],
                  ),
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(onPressed: () => Navigator.pop(context), child: Text(trg(_s, 'hide'))),
                  ),
                ]),
              ),
      ),
    );
  }
}
