import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'common.dart';

const Strings _s = {
  'es': {
    'handSize': 'Cartas en la mano',
    'start': 'Repartir cartas',
    'judge': 'Juez de la ronda',
    'judgeReads': 'El juez lee la carta en voz alta. Luego el móvil pasa por todos.',
    'play': 'Elegir cartas',
    'pickCard': 'Elige tu carta (toca para jugarla)',
    'confirm': 'Jugar esta',
    'judgeTurn': 'Juez: lee todas en voz alta y elige la ganadora',
    'judgeSub': 'Las cartas son anónimas',
    'winner': 'Gana la ronda',
    'otherBlack': 'Otra carta negra',
    'played': 'Jugadas',
    'needMore': 'Elige packs con más cartas',
    'judging': 'Quién decide',
    'judging_judge': 'Juez rotativo',
    'judging_vote': 'Votamos todos',
    'deal': 'Cartas',
    'deal_keep': 'Mantener la mano',
    'deal_fresh': 'Mano nueva cada ronda',
    'readerReads': 'Que alguien lea la carta en voz alta. Luego el móvil pasa por todos.',
    'voteTurn': 'Lean todas en voz alta y voten. Toquen la ganadora (o varias si hay empate)',
    'confirmWinners': 'Confirmar ganadora',
    'winners': 'Ganan la ronda',
  },
  'en': {
    'handSize': 'Cards in hand',
    'start': 'Deal cards',
    'judge': 'Round judge',
    'judgeReads': 'The judge reads the card out loud. Then the phone goes around.',
    'play': 'Pick cards',
    'pickCard': 'Pick your card (tap to play it)',
    'confirm': 'Play this one',
    'judgeTurn': 'Judge: read them all out loud and pick the winner',
    'judgeSub': 'Cards are anonymous',
    'winner': 'Round winner',
    'otherBlack': 'Another black card',
    'played': 'Played',
    'needMore': 'Pick packs with more cards',
    'judging': 'Who decides',
    'judging_judge': 'Rotating judge',
    'judging_vote': 'Everyone votes',
    'deal': 'Cards',
    'deal_keep': 'Keep your hand',
    'deal_fresh': 'New hand every round',
    'readerReads': 'Someone reads the card out loud. Then the phone goes around.',
    'voteTurn': 'Read them all out loud and vote. Tap the winner (or several on a tie)',
    'confirmWinners': 'Confirm winner',
    'winners': 'Round winners',
  },
};

const _blank = '____';

enum _P { config, show, pass, pick, passJudge, judge, result }

class FillBlankGame extends StatefulWidget {
  const FillBlankGame({super.key});
  @override
  State<FillBlankGame> createState() => _FillBlankGameState();
}

class _FillBlankGameState extends State<FillBlankGame> {
  static const id = 'fill_blank';
  final raw = <String, num>{};
  /// Todas las cartas de todos los packs, aplanadas; [packs] guarda dónde empieza cada pack.
  List<String>? black;
  List<String>? white;
  final packs = <({String id, String name, int bStart, int bLen, int wStart, int wLen})>[];
  Set<String> selectedPacks = {};
  int handSize = 7;
  String judging = 'judge'; // judge | vote
  String deal = 'keep'; // keep | fresh
  bool get voteMode => judging == 'vote';
  final voteSel = <String>{};
  List<Player> winners = [];
  _P phase = _P.config;
  final hands = <String, List<int>>{};
  int judgeIdx = 0;
  int blackIdx = 0;
  List<Player> pickers = [];
  int pickerIdx = 0;
  final submissions = <String, int>{};
  List<String> shuffledAuthors = [];
  int? selectedCard;
  Player? winner;

  @override
  void initState() {
    super.initState();
    final cfg = context.read<AppState>().configFor(id);
    handSize = (cfg['hand'] as int?) ?? 7;
    this.cfg = cfg;
    judging = (cfg['judging'] as String?) ?? 'judge';
    deal = (cfg['deal'] as String?) ?? 'keep';
    Content.load('fill_blank').then((d) {
      if (!mounted) return;
      final b = <String>[], w = <String>[];
      for (final pk in (d['packs'] as List)) {
        final bl = (pk['black'] as List).map((e) => e.toString()).toList();
        final wl = (pk['white'] as List).map((e) => e.toString()).toList();
        packs.add((
          id: pk['id'].toString(),
          name: pk['name'].toString(),
          bStart: b.length,
          bLen: bl.length,
          wStart: w.length,
          wLen: wl.length,
        ));
        b.addAll(bl);
        w.addAll(wl);
      }
      final saved = (cfg['packs'] as List?)?.cast<String>().toSet();
      final ids = packs.map((x) => x.id).toSet();
      setState(() {
        black = b;
        white = w;
        selectedPacks = saved == null ? ids : saved.intersection(ids);
        if (selectedPacks.isEmpty) selectedPacks = ids;
      });
    });
  }

  AppState get _state => context.read<AppState>();

  void _ensureHands() {
    final players = sessionPlayers(context);
    hands.removeWhere((pid, _) => !players.any((p) => p.id == pid));
    for (final p in players) {
      final h = hands.putIfAbsent(p.id, () => []);
      while (h.length > handSize) {
        h.removeLast();
      }
      while (h.length < handSize) {
        h.add(_drawWhite());
      }
    }
  }

  Iterable<({String id, String name, int bStart, int bLen, int wStart, int wLen})> get _sel =>
      packs.where((x) => selectedPacks.contains(x.id));

  int _drawWhite() {
    final (pid, i) = _state.drawFromCategories('$id:w', {for (final x in _sel) x.id: x.wLen});
    return packs.firstWhere((x) => x.id == pid).wStart + i;
  }

  void _newBlack() {
    final (pid, i) = _state.drawFromCategories('$id:b', {for (final x in _sel) x.id: x.bLen});
    blackIdx = packs.firstWhere((x) => x.id == pid).bStart + i;
  }

  bool get _packsOk => _sel.any((x) => x.bLen > 0) && _sel.fold(0, (a, x) => a + x.wLen) >= 30;

  Map<String, dynamic> cfg = {};
  void _saveCfg() => _state.saveConfig(
      id, {'hand': handSize, 'judging': judging, 'deal': deal, 'packs': selectedPacks.toList()});

  void _startRound() {
    final players = sessionPlayers(context);
    if (deal == 'fresh') hands.clear();
    _ensureHands();
    judgeIdx = judgeIdx % players.length;
    _newBlack();
    submissions.clear();
    winner = null;
    winners = [];
    voteSel.clear();
    selectedCard = null;
    setState(() => phase = _P.show);
  }

  Player get judge => sessionPlayers(context)[judgeIdx % sessionPlayers(context).length];

  void _beginPicking() {
    final players = sessionPlayers(context);
    final j = judgeIdx % players.length;
    pickers = voteMode
        ? [for (var k = 0; k < players.length; k++) players[(j + k) % players.length]]
        : [for (var k = 1; k < players.length; k++) players[(j + k) % players.length]];
    pickerIdx = 0;
    selectedCard = null;
    setState(() => phase = _P.pass);
  }

  void _playCard() {
    final p = pickers[pickerIdx];
    final card = selectedCard!;
    submissions[p.id] = card;
    hands[p.id]!.remove(card);
    selectedCard = null;
    pickerIdx++;
    if (pickerIdx >= pickers.length) {
      shuffledAuthors = submissions.keys.toList()..shuffle(rng);
      setState(() => phase = voteMode ? _P.judge : _P.passJudge);
    } else {
      setState(() => phase = _P.pass);
    }
  }

  void _choose(String authorId) => _chooseMany({authorId});

  void _chooseMany(Set<String> authorIds) {
    final players = sessionPlayers(context);
    winners = players.where((p) => authorIds.contains(p.id)).toList();
    winner = winners.firstOrNull;
    for (final w in winners) {
      award(raw, w.id, 1);
    }
    Sfx.play('win');
    setState(() => phase = _P.result);
  }

  void _nextRound() {
    judgeIdx++;
    _startRound();
  }

  /// La frase negra con el hueco relleno (o resaltado si [fill] es null).
  Widget _filled(String fill, {double size = 24, Color fillColor = C.yellow}) {
    final b = black![blackIdx];
    final parts = b.split(_blank);
    final base = display(size);
    final hl = display(size, color: fillColor).copyWith(decoration: TextDecoration.underline);
    final spans = <TextSpan>[];
    if (parts.length == 1) {
      spans.add(TextSpan(text: '$b ', style: base));
      spans.add(TextSpan(text: fill, style: hl));
    } else {
      for (var i = 0; i < parts.length; i++) {
        spans.add(TextSpan(text: parts[i], style: base));
        if (i < parts.length - 1) spans.add(TextSpan(text: fill, style: hl));
      }
    }
    return RichText(textAlign: TextAlign.center, text: TextSpan(children: spans));
  }

  Widget _blackCard({double size = 26}) => Card(
        color: Colors.black,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20), side: const BorderSide(color: C.surface2, width: 2)),
        child: Padding(padding: const EdgeInsets.all(22), child: _filled('______', size: size, fillColor: C.pink)),
      );

  Widget _config() => ListView(padding: const EdgeInsets.all(20), children: [
        CategoryPicker(
          categories: [
            for (final x in packs) (id: x.id, name: '${x.name} (${x.bLen}/${x.wLen})', icon: x.id == 'juerga' ? '🍻' : '🃏')
          ],
          selected: selectedPacks,
          onChanged: (v) {
            setState(() => selectedPacks = v);
            _saveCfg();
          },
        ),
        const SizedBox(height: 8),
        ChoiceRow<int>(
          label: trg(_s, 'handSize'),
          options: const [5, 7, 10],
          value: handSize,
          labelOf: (v) => '$v',
          onChanged: (v) {
            setState(() => handSize = v);
            _saveCfg();
          },
        ),
        ChoiceRow<String>(
          label: trg(_s, 'judging'),
          options: const ['judge', 'vote'],
          value: judging,
          labelOf: (v) => trg(_s, 'judging_$v'),
          onChanged: (v) {
            setState(() => judging = v);
            _saveCfg();
          },
        ),
        ChoiceRow<String>(
          label: trg(_s, 'deal'),
          options: const ['keep', 'fresh'],
          value: deal,
          labelOf: (v) => trg(_s, 'deal_$v'),
          onChanged: (v) {
            setState(() => deal = v);
            _saveCfg();
          },
        ),
        const SizedBox(height: 24),
        FilledButton(
            onPressed: _packsOk ? _startRound : null,
            child: Text(_packsOk ? trg(_s, 'start') : trg(_s, 'needMore'))),
      ]);

  Widget _show() => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(children: [
          if (!voteMode) ...[
            Text(trg(_s, 'judge'), style: display(20, color: C.muted)),
            const SizedBox(height: 8),
            PlayerBadge(judge, size: 64, vertical: true),
            const SizedBox(height: 20),
          ],
          _blackCard(),
          TextButton.icon(
              onPressed: () => setState(_newBlack), icon: const Icon(Icons.refresh), label: Text(trg(_s, 'otherBlack'))),
          const SizedBox(height: 8),
          Text(trg(_s, voteMode ? 'readerReads' : 'judgeReads'), style: const TextStyle(color: C.muted), textAlign: TextAlign.center),
          const Spacer(),
          SizedBox(width: double.infinity, child: FilledButton(onPressed: _beginPicking, child: Text(trg(_s, 'play')))),
        ]),
      );

  Widget _pick() {
    final p = pickers[pickerIdx];
    final hand = hands[p.id] ?? [];
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Column(children: [
          PlayerBadge(p, size: 36),
          const SizedBox(height: 8),
          _blackCard(size: 20),
          const SizedBox(height: 4),
          Text(trg(_s, 'pickCard'), style: const TextStyle(color: C.muted)),
        ]),
      ),
      Expanded(
        child: ListView(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), children: [
          for (final c in hand)
            Card(
              color: selectedCard == c ? C.yellow : const Color(0xFFF5F0FF),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => setState(() => selectedCard = c),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(white![c], style: display(20, color: Colors.black)),
                ),
              ),
            ),
        ]),
      ),
      if (selectedCard != null)
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            _filled(white![selectedCard!], size: 18),
            const SizedBox(height: 10),
            SizedBox(width: double.infinity, child: FilledButton(onPressed: _playCard, child: Text(trg(_s, 'confirm')))),
          ]),
        ),
    ]);
  }

  Widget _judge() => Column(children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            Text(trg(_s, voteMode ? 'voteTurn' : 'judgeTurn'), style: display(20), textAlign: TextAlign.center),
            Text(trg(_s, 'judgeSub'), style: const TextStyle(color: C.muted)),
          ]),
        ),
        Expanded(
          child: ListView(padding: const EdgeInsets.symmetric(horizontal: 16), children: [
            for (final author in shuffledAuthors)
              Card(
                color: voteSel.contains(author) ? const Color(0xFF3A1030) : Colors.black,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(color: voteSel.contains(author) ? C.pink : C.surface2, width: 2)),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => voteMode
                      ? setState(() => voteSel.contains(author) ? voteSel.remove(author) : voteSel.add(author))
                      : _choose(author),
                  child: Padding(padding: const EdgeInsets.all(18), child: _filled(white![submissions[author]!], size: 20)),
                ),
              ),
          ]),
        ),
        if (voteMode)
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                  onPressed: voteSel.isEmpty ? null : () => _chooseMany({...voteSel}),
                  child: Text(trg(_s, 'confirmWinners'))),
            ),
          ),
      ]);

  Widget _result() {
    final players = sessionPlayers(context);
    return Column(children: [
      Expanded(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          if (winners.isNotEmpty)
            Text(trg(_s, winners.length > 1 ? 'winners' : 'winner'),
                style: display(22, color: C.muted), textAlign: TextAlign.center),
          for (final w in winners) ...[
            const SizedBox(height: 8),
            Center(child: PlayerBadge(w, size: winners.length > 1 ? 64 : 90, vertical: true, trailing: const Pill('+1', color: C.green))),
            const SizedBox(height: 12),
            Card(
              color: Colors.black,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: _filled(white![submissions[w.id]!], size: 24),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Text(trg(_s, 'played'), style: display(18, color: C.muted)),
          for (final author in shuffledAuthors)
            if (!winners.any((w) => w.id == author) && players.any((p) => p.id == author))
              ListTile(
                dense: true,
                leading: AvatarImg(players.firstWhere((p) => p.id == author).avatar, size: 34),
                title: Text(white![submissions[author]!]),
              ),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(width: double.infinity, child: FilledButton(onPressed: _nextRound, child: Text(tr('nextRound')))),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    if (black == null) return GameShell(gameId: id, raw: raw, body: const LoadingView());
    return GameShell(
      gameId: id,
      raw: raw,
      canFinish: phase == _P.config || phase == _P.show || phase == _P.result,
      body: switch (phase) {
        _P.config => _config(),
        _P.show => _show(),
        _P.pass => PassPhone(player: pickers[pickerIdx], onReady: () => setState(() => phase = _P.pick)),
        _P.pick => _pick(),
        _P.passJudge => PassPhone(player: judge, onReady: () => setState(() => phase = _P.judge)),
        _P.judge => _judge(),
        _P.result => _result(),
      },
    );
  }
}
