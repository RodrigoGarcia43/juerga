import 'dart:async';

import 'package:flutter/material.dart';

import 'cards.dart';
import 'common.dart';

const Strings _s = {
  'es': {
    'yourCards': 'Tus 4 cartas. Memorízalas',
    'memorized': 'Memorizado',
    'hidesIn': 'Se ocultan en {n} s',
    'flipNext': 'Girar carta',
    'sips': '{n} tragos',
    'anyone': '¿Alguien tiene un {r}? Fila de {n} tragos',
    'claim': 'Reclamar',
    'whoClaims': '¿Quién dice tenerla?',
    'sendTo': '¿A quién se los manda?',
    'believe': 'Me lo creo',
    'liar': '¡Mentira!',
    'believeQ': '{t}, {c} dice que tiene un {r}. ¿Te lo crees?',
    'hadIt': '¡La tenía!',
    'lied': '¡Mentía!',
    'replaced': 'Esa carta se cambia por otra. {c}, mira tu nueva carta a escondidas.',
    'seeNew': 'Ver mi carta nueva',
    'myHand': 'Ver mi mano',
    'whoLooks': '¿De quién son las cartas?',
    'remind': 'Recordar mis cartas',
    'prove': 'Enseñar una carta',
    'proveDesc': 'Para demostrar que la tienes: se enseña a todos y se cambia por otra',
    'whichCard': 'Toca la carta que vas a enseñar',
    'privateOnly': 'Que no mire nadie más',
    'hide': 'Ocultar',
    'toBus': 'Al autobús',
    'pyramidDone': 'Pirámide terminada',
    'busRider': 'Sube al autobús',
    'busWhy': 'Por ser quien más tragos se llevó ({n})',
    'busStart': 'Arrancar',
    'q0': '¿Rojo o negro?',
    'q1': '¿Mayor o menor que {c}?',
    'q2': '¿Dentro o fuera de {a} y {b}?',
    'q3': '¿Qué palo?',
    'red': 'Rojo',
    'black': 'Negro',
    'higher': 'Mayor',
    'lower': 'Menor',
    'inside': 'Dentro',
    'outside': 'Fuera',
    'aceLow': '(A vale 1; igual cuenta como fallo)',
    'miss': '¡Fallo! Vuelta a empezar',
    'again': 'Otra vez',
    'hit': '¡Bien!',
    'busDone': '¡Bajó del autobús!',
    'busDoneSub': 'Después de {n} intentos.',
    'drinksSoFar': 'Tragos en la pirámide',
    'dealOf': 'Reparto {i}/{n}',
  },
  'en': {
    'yourCards': 'Your 4 cards. Memorize them',
    'memorized': 'Got it',
    'hidesIn': 'Hiding in {n} s',
    'flipNext': 'Flip card',
    'sips': '{n} sips',
    'anyone': 'Anyone holding a {r}? Row worth {n} sips',
    'claim': 'Claim',
    'whoClaims': 'Who claims to have it?',
    'sendTo': 'Who do they send it to?',
    'believe': 'I believe it',
    'liar': 'Liar!',
    'believeQ': '{t}, {c} says they have a {r}. Do you believe it?',
    'hadIt': 'They had it!',
    'lied': 'They lied!',
    'replaced': 'That card gets replaced. {c}, check your new card in secret.',
    'seeNew': 'See my new card',
    'myHand': 'See my hand',
    'whoLooks': 'Whose cards?',
    'remind': 'Remind me my cards',
    'prove': 'Show a card',
    'proveDesc': 'To prove you have it: it is shown to everyone and replaced',
    'whichCard': 'Tap the card you will show',
    'privateOnly': 'Nobody else looks',
    'hide': 'Hide',
    'toBus': 'To the bus',
    'pyramidDone': 'Pyramid done',
    'busRider': 'Rides the bus',
    'busWhy': 'For drinking the most ({n})',
    'busStart': 'Start the engine',
    'q0': 'Red or black?',
    'q1': 'Higher or lower than {c}?',
    'q2': 'Inside or outside {a} and {b}?',
    'q3': 'Which suit?',
    'red': 'Red',
    'black': 'Black',
    'higher': 'Higher',
    'lower': 'Lower',
    'inside': 'Inside',
    'outside': 'Outside',
    'aceLow': '(Ace is 1; equal counts as a miss)',
    'miss': 'Miss! Back to the start',
    'again': 'Again',
    'hit': 'Nice!',
    'busDone': 'Off the bus!',
    'busDoneSub': 'After {n} attempts.',
    'drinksSoFar': 'Sips in the pyramid',
    'dealOf': 'Dealing {i}/{n}',
  },
};

enum _Phase { deal, pyramid, busIntro, bus, done }

/// Fila (0 = base, 4 = cima) de cada posición de la pirámide.
const List<int> _rowOf = [0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 3, 3, 4];

class PyramidGame extends StatefulWidget {
  const PyramidGame({super.key});
  @override
  State<PyramidGame> createState() => _PyramidGameState();
}

class _PyramidGameState extends State<PyramidGame> {
  static const id = 'pyramid';
  final raw = <String, num>{};
  _Phase phase = _Phase.deal;
  late List<Player> ps;
  late List<PlayingCardData> deck;
  final hands = <String, List<PlayingCardData>>{};
  final pyramid = <PlayingCardData>[];
  int flipped = 0;
  final drinkCount = <String, int>{};
  final log = <String>[];

  // reparto
  int dealIdx = 0;
  bool showingHand = false;
  int handSeconds = 8;
  Timer? _handTimer;

  // autobús
  Player? rider;
  int busStep = 0;
  int attempts = 1;
  final busCards = <PlayingCardData>[];
  List<PlayingCardData> busDeck = [];
  bool? lastHit;

  @override
  void initState() {
    super.initState();
    ps = [...sessionPlayers(context)]..shuffle(rng);
    final decks = ((ps.length * 4 + 15) / 52).ceil();
    deck = buildDeck(decks: decks);
    for (final p in ps) {
      hands[p.id] = [for (var i = 0; i < 4; i++) deck.removeLast()];
      drinkCount[p.id] = 0;
    }
    for (var i = 0; i < 15; i++) {
      pyramid.add(deck.removeLast());
    }
  }

  @override
  void dispose() {
    _handTimer?.cancel();
    super.dispose();
  }

  PlayingCardData _drawFromDeck() {
    if (deck.isEmpty) deck = buildDeck();
    return deck.removeLast();
  }

  // ------------------------------------------------------------------ reparto
  void _showHand() {
    setState(() {
      showingHand = true;
      handSeconds = 8;
    });
    _handTimer?.cancel();
    _handTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (handSeconds <= 1) {
        _hideHand();
      } else {
        setState(() => handSeconds--);
      }
    });
  }

  void _hideHand() {
    _handTimer?.cancel();
    setState(() {
      showingHand = false;
      dealIdx++;
      if (dealIdx >= ps.length) phase = _Phase.pyramid;
    });
  }

  Widget _handRow(List<PlayingCardData> hand, double width, {int? highlight}) => Wrap(
        spacing: 10,
        runSpacing: 10,
        alignment: WrapAlignment.center,
        children: [
          for (var i = 0; i < hand.length; i++)
            PlayingCard(card: hand[i], width: width, highlight: i == highlight),
        ],
      );

  Widget _dealView() {
    final p = ps[dealIdx];
    if (!showingHand) {
      return PassPhone(
        player: p,
        onReady: _showHand,
        subtitle: trg(_s, 'dealOf', {'i': dealIdx + 1, 'n': ps.length}),
      );
    }
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(children: [
        Text(tr('onlyYou', {'name': playerName(p)}), style: display(20, color: C.muted)),
        const SizedBox(height: 10),
        Text(trg(_s, 'yourCards'), style: display(26), textAlign: TextAlign.center),
        const Spacer(),
        _handRow(hands[p.id]!, 120),
        const Spacer(),
        Text(trg(_s, 'hidesIn', {'n': handSeconds}), style: const TextStyle(color: C.muted)),
        const SizedBox(height: 10),
        SizedBox(
            width: double.infinity,
            child: FilledButton(onPressed: _hideHand, child: Text(trg(_s, 'memorized')))),
      ]),
    );
  }

  // ----------------------------------------------------------------- pirámide
  int get _currentIdx => flipped - 1;
  int get _currentSips => flipped == 0 ? 0 : _rowOf[_currentIdx] + 1;

  void _flip() {
    if (flipped >= 15) return;
    setState(() => flipped++);
    Sfx.play('flip');
  }

  void _addDrinks(Player p, int n) {
    drinkCount[p.id] = (drinkCount[p.id] ?? 0) + n;
    final txt = penalize(raw, p.id, n);
    log.insert(0, '${playerName(p)}: $txt');
  }

  Future<void> _claim() async {
    final card = pyramid[_currentIdx];
    final n = _currentSips;
    final claimant = (await pickPlayers(context, players: ps, title: trg(_s, 'whoClaims')))?.firstOrNull;
    if (claimant == null || !mounted) return;
    final target = (await pickPlayers(context,
            players: ps.where((p) => p.id != claimant.id).toList(), title: trg(_s, 'sendTo')))
        ?.firstOrNull;
    if (target == null || !mounted) return;
    final believe = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (c) => AlertDialog(
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            AvatarImg(claimant.avatar, size: 56),
            const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Icon(Icons.arrow_forward)),
            AvatarImg(target.avatar, size: 56),
          ]),
          const SizedBox(height: 12),
          Text(
              trg(_s, 'believeQ',
                  {'t': playerName(target), 'c': playerName(claimant), 'r': card.rankLabel}),
              style: const TextStyle(fontSize: 18),
              textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Pill(trg(_s, 'sips', {'n': n}), color: C.yellow),
        ]),
        actions: [
          OutlinedButton(onPressed: () => Navigator.pop(c, false), child: Text(trg(_s, 'liar'))),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(trg(_s, 'believe'))),
        ],
      ),
    );
    if (believe == null || !mounted) return;
    if (believe) {
      setState(() => _addDrinks(target, n));
      Sfx.play('wrong');
      return;
    }
    final hand = hands[claimant.id]!;
    final idx = hand.indexWhere((h) => h.rank == card.rank);
    if (idx >= 0) {
      final shown = hand[idx];
      setState(() {
        _addDrinks(target, n * 2);
        hand[idx] = _drawFromDeck();
      });
      Sfx.play('correct');
      await showDialog(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(trg(_s, 'hadIt'), style: display(30, color: C.green), textAlign: TextAlign.center),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            PlayingCard(card: shown, width: 120),
            const SizedBox(height: 12),
            Text('${playerName(target)}: ${penaltyText(n * 2)}',
                style: const TextStyle(color: C.yellow, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Text(trg(_s, 'replaced', {'c': playerName(claimant)}), textAlign: TextAlign.center),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('close'))),
            FilledButton(
              onPressed: () {
                Navigator.pop(c);
                _openPrivateHand(claimant, highlight: idx);
              },
              child: Text(trg(_s, 'seeNew')),
            ),
          ],
        ),
      );
    } else {
      setState(() => _addDrinks(claimant, n * 2));
      Sfx.play('buzzer');
      Sfx.vibrate(heavy: true);
      await showDialog(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(trg(_s, 'lied'), style: display(30, color: C.red), textAlign: TextAlign.center),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            AvatarImg(claimant.avatar, size: 80),
            const SizedBox(height: 10),
            Text('${playerName(claimant)}: ${penaltyText(n * 2)}',
                style: const TextStyle(color: C.yellow, fontWeight: FontWeight.bold)),
          ]),
          actions: [FilledButton(onPressed: () => Navigator.pop(c), child: Text(tr('ok')))],
        ),
      );
    }
  }

  Future<void> _seeMyHand() async {
    final p = (await pickPlayers(context, players: ps, title: trg(_s, 'whoLooks')))?.firstOrNull;
    if (p == null || !mounted) return;
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: C.surface,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            PlayerBadge(p, size: 48),
            const SizedBox(height: 14),
            FilledButton.icon(
                onPressed: () => Navigator.pop(c, 'remind'),
                icon: const Icon(Icons.visibility_rounded),
                label: Text(trg(_s, 'remind'))),
            const SizedBox(height: 10),
            OutlinedButton.icon(
                onPressed: () => Navigator.pop(c, 'prove'),
                icon: const Icon(Icons.campaign_rounded),
                label: Text(trg(_s, 'prove'))),
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(trg(_s, 'proveDesc'), style: const TextStyle(color: C.muted), textAlign: TextAlign.center),
            ),
          ]),
        ),
      ),
    );
    if (!mounted || choice == null) return;
    if (choice == 'remind') {
      _openPrivateHand(p);
      return;
    }
    // Demostrar: elige en privado qué carta enseña, se muestra a todos y se cambia.
    final idx = await Navigator.of(context).push<int>(MaterialPageRoute(
      builder: (_) => _PickCardScreen(player: p, cards: hands[p.id]!, title: trg(_s, 'whichCard')),
    ));
    if (idx == null || !mounted) return;
    final shown = hands[p.id]![idx];
    setState(() => hands[p.id]![idx] = _drawFromDeck());
    Sfx.play('flip');
    await showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(playerName(p), style: display(26), textAlign: TextAlign.center),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          PlayingCard(card: shown, width: 140),
          const SizedBox(height: 12),
          Text(trg(_s, 'replaced', {'c': playerName(p)}), textAlign: TextAlign.center),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('close'))),
          FilledButton(
            onPressed: () {
              Navigator.pop(c);
              _openPrivateHand(p, highlight: idx);
            },
            child: Text(trg(_s, 'seeNew')),
          ),
        ],
      ),
    );
  }

  void _openPrivateHand(Player p, {int? highlight}) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => _PrivateHand(
        player: p,
        cards: hands[p.id]!,
        highlight: highlight,
        hideLabel: trg(_s, 'hide'),
        title: trg(_s, 'yourCards'),
      ),
    ));
  }

  Widget _pyramidView() {
    return LayoutBuilder(builder: (context, box) {
      final w = ((box.maxWidth - 24 - 60) / 5 - 6).clamp(30.0, 90.0);
      Widget row(int r) {
        final start = [0, 5, 9, 12, 14][r];
        final count = 5 - r;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            SizedBox(width: 30, child: Text('×${r + 1}', style: display(16, color: C.muted))),
            for (var i = start; i < start + count; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: PlayingCard(
                  card: pyramid[i],
                  faceUp: i < flipped,
                  width: w,
                  highlight: i == _currentIdx,
                ),
              ),
            const SizedBox(width: 30),
          ]),
        );
      }

      final current = flipped == 0 ? null : pyramid[_currentIdx];
      final done = flipped >= 15;
      return Column(children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: Column(children: [
              for (var r = 4; r >= 0; r--) row(r),
              const SizedBox(height: 12),
              if (current != null)
                Text(trg(_s, 'anyone', {'r': current.rankLabel, 'n': _currentSips}),
                    style: display(20), textAlign: TextAlign.center),
              if (log.isNotEmpty) ...[
                const SizedBox(height: 10),
                for (final l in log.take(4))
                  Text(l, style: const TextStyle(color: C.muted), textAlign: TextAlign.center),
              ],
            ]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(children: [
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                    onPressed: _seeMyHand,
                    icon: const Icon(Icons.visibility_rounded),
                    label: Text(trg(_s, 'myHand'))),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                    onPressed: current == null ? null : _claim,
                    icon: const Icon(Icons.pan_tool_rounded),
                    label: Text(trg(_s, 'claim'))),
              ),
            ]),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: done
                  ? FilledButton.icon(
                      onPressed: _goBus, icon: const Text('🚌'), label: Text(trg(_s, 'toBus')))
                  : FilledButton.icon(
                      onPressed: _flip, icon: const Icon(Icons.flip_rounded), label: Text(trg(_s, 'flipNext'))),
            ),
          ]),
        ),
      ]);
    });
  }

  // ------------------------------------------------------------------ autobús
  void _goBus() {
    var maxN = -1;
    final tied = <Player>[];
    for (final p in ps) {
      final n = drinkCount[p.id] ?? 0;
      if (n > maxN) {
        maxN = n;
        tied
          ..clear()
          ..add(p);
      } else if (n == maxN) {
        tied.add(p);
      }
    }
    rider = tied[rng.nextInt(tied.length)];
    busDeck = buildDeck();
    setState(() => phase = _Phase.busIntro);
  }

  PlayingCardData _busDraw() {
    if (busDeck.isEmpty) busDeck = buildDeck();
    return busDeck.removeLast();
  }

  void _answer(bool Function(PlayingCardData c) check) {
    final c = _busDraw();
    final ok = check(c);
    setState(() {
      busCards.add(c);
      lastHit = ok;
    });
    if (ok) {
      Sfx.play('correct');
      if (busCards.length == 4) {
        Sfx.play('win');
        setState(() => phase = _Phase.done);
      }
    } else {
      Sfx.play('wrong');
      Sfx.vibrate();
      penalize(raw, rider!.id, 1);
    }
  }

  void _restartBus() {
    setState(() {
      busCards.clear();
      lastHit = null;
      attempts++;
    });
  }

  Widget _busQuestion() {
    final step = busCards.length;
    if (lastHit == false) {
      return Column(children: [
        Text(trg(_s, 'miss'), style: display(28, color: C.red), textAlign: TextAlign.center),
        const SizedBox(height: 6),
        Pill(penaltyText(1), color: C.yellow),
        const SizedBox(height: 16),
        SizedBox(width: double.infinity, child: FilledButton(onPressed: _restartBus, child: Text(trg(_s, 'again')))),
      ]);
    }
    Widget two(String a, String b, bool Function(PlayingCardData) ca, bool Function(PlayingCardData) cb,
            {Color colA = C.red, Color colB = C.surface2}) =>
        Row(children: [
          Expanded(
              child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: colA), onPressed: () => _answer(ca), child: Text(a))),
          const SizedBox(width: 12),
          Expanded(
              child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: colB), onPressed: () => _answer(cb), child: Text(b))),
        ]);
    switch (step) {
      case 0:
        return Column(children: [
          Text(trg(_s, 'q0'), style: display(28)),
          const SizedBox(height: 12),
          two(trg(_s, 'red'), trg(_s, 'black'), (c) => c.isRed, (c) => !c.isRed,
              colA: const Color(0xFFD62839), colB: const Color(0xFF333333)),
        ]);
      case 1:
        final a = busCards[0];
        return Column(children: [
          Text(trg(_s, 'q1', {'c': a.label}), style: display(28), textAlign: TextAlign.center),
          Text(trg(_s, 'aceLow'), style: const TextStyle(color: C.muted)),
          const SizedBox(height: 12),
          two(trg(_s, 'higher'), trg(_s, 'lower'), (c) => c.rank > a.rank, (c) => c.rank < a.rank,
              colA: C.pink, colB: C.purple),
        ]);
      case 2:
        final lo = busCards[0].rank < busCards[1].rank ? busCards[0] : busCards[1];
        final hi = busCards[0].rank < busCards[1].rank ? busCards[1] : busCards[0];
        return Column(children: [
          Text(trg(_s, 'q2', {'a': lo.label, 'b': hi.label}), style: display(28), textAlign: TextAlign.center),
          Text(trg(_s, 'aceLow'), style: const TextStyle(color: C.muted)),
          const SizedBox(height: 12),
          two(trg(_s, 'inside'), trg(_s, 'outside'), (c) => c.rank > lo.rank && c.rank < hi.rank,
              (c) => c.rank < lo.rank || c.rank > hi.rank,
              colA: C.pink, colB: C.purple),
        ]);
      default:
        return Column(children: [
          Text(trg(_s, 'q3'), style: display(28)),
          const SizedBox(height: 12),
          Row(children: [
            for (final s in Suit.values)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: s.isRed ? const Color(0xFFD62839) : Colors.black),
                    onPressed: () => _answer((c) => c.suit == s),
                    child: Text(s.symbol, style: const TextStyle(fontSize: 28)),
                  ),
                ),
              ),
          ]),
        ]);
    }
  }

  Widget _busView() {
    final r = rider!;
    if (phase == _Phase.busIntro) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(children: [
          const Spacer(),
          Text(trg(_s, 'pyramidDone'), style: display(22, color: C.muted)),
          const SizedBox(height: 10),
          const Text('🚌', style: TextStyle(fontSize: 100)),
          Text(trg(_s, 'busRider'), style: display(26)),
          const SizedBox(height: 10),
          PlayerBadge(r, size: 80, vertical: true),
          const SizedBox(height: 8),
          Text(trg(_s, 'busWhy', {'n': drinkCount[r.id] ?? 0}), style: const TextStyle(color: C.muted)),
          const Spacer(),
          SizedBox(
              width: double.infinity,
              child: FilledButton(
                  onPressed: () => setState(() => phase = _Phase.bus), child: Text(trg(_s, 'busStart')))),
        ]),
      );
    }
    if (phase == _Phase.done) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(children: [
          const Spacer(),
          const Text('🎉', style: TextStyle(fontSize: 100)),
          Text(trg(_s, 'busDone'), style: display(36, color: C.green)),
          const SizedBox(height: 10),
          PlayerBadge(r, size: 70, vertical: true),
          Text(trg(_s, 'busDoneSub', {'n': attempts}), style: const TextStyle(color: C.muted, fontSize: 16)),
          const SizedBox(height: 16),
          Wrap(spacing: 8, children: [for (final c in busCards) PlayingCard(card: c, width: 64)]),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
                onPressed: () => finishGame(context, id, raw),
                icon: const Icon(Icons.emoji_events),
                label: Text(tr('finishGame'))),
          ),
        ]),
      );
    }
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(children: [
        Row(children: [
          Expanded(child: PlayerBadge(r, size: 44)),
          Pill('🚌 ${busCards.length}/4 · #$attempts', color: C.cyan),
        ]),
        const SizedBox(height: 16),
        Expanded(
          child: Center(
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 0; i < 4; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: PlayingCard(
                    key: ValueKey('bus$attempts-$i-${i < busCards.length}'),
                    card: i < busCards.length ? busCards[i] : null,
                    faceUp: i < busCards.length,
                    width: 66,
                    highlight: i == busCards.length - 1,
                  ),
                ),
            ]),
          ),
        ),
        _busQuestion(),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GameShell(
      gameId: id,
      raw: raw,
      showScore: phase != _Phase.deal,
      body: switch (phase) {
        _Phase.deal => _dealView(),
        _Phase.pyramid => _pyramidView(),
        _ => _busView(),
      },
    );
  }
}

class _PrivateHand extends StatefulWidget {
  final Player player;
  final List<PlayingCardData> cards;
  final int? highlight;
  final String hideLabel;
  final String title;
  const _PrivateHand(
      {required this.player, required this.cards, this.highlight, required this.hideLabel, required this.title});
  @override
  State<_PrivateHand> createState() => _PrivateHandState();
}

class _PrivateHandState extends State<_PrivateHand> {
  bool shown = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: !shown
            ? PassPhone(player: widget.player, onReady: () => setState(() => shown = true))
            : Padding(
                padding: const EdgeInsets.all(20),
                child: Column(children: [
                  Text(tr('onlyYou', {'name': playerName(widget.player)}), style: display(20, color: C.muted)),
                  const SizedBox(height: 10),
                  Text(widget.title, style: display(26), textAlign: TextAlign.center),
                  const Spacer(),
                  Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.center, children: [
                    for (var i = 0; i < widget.cards.length; i++)
                      PlayingCard(card: widget.cards[i], width: 120, highlight: i == widget.highlight),
                  ]),
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(onPressed: () => Navigator.pop(context), child: Text(widget.hideLabel)),
                  ),
                ]),
              ),
      ),
    );
  }
}


/// Pantalla privada para elegir qué carta de la mano se enseña.
class _PickCardScreen extends StatefulWidget {
  final Player player;
  final List<PlayingCardData> cards;
  final String title;
  const _PickCardScreen({required this.player, required this.cards, required this.title});
  @override
  State<_PickCardScreen> createState() => _PickCardScreenState();
}

class _PickCardScreenState extends State<_PickCardScreen> {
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
                  Text(widget.title, style: display(24), textAlign: TextAlign.center),
                  const SizedBox(height: 6),
                  Text(trg(_s, 'privateOnly'), style: const TextStyle(color: C.muted)),
                  const Spacer(),
                  Wrap(spacing: 12, runSpacing: 12, alignment: WrapAlignment.center, children: [
                    for (var i = 0; i < widget.cards.length; i++)
                      GestureDetector(
                        onTap: () => Navigator.pop(context, i),
                        child: PlayingCard(card: widget.cards[i], width: 120),
                      ),
                  ]),
                  const Spacer(),
                ]),
              ),
      ),
    );
  }
}
