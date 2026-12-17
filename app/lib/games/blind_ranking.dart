import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'common.dart';

const Strings _s = {
  'es': {
    'start': 'Empezar',
    'placeIt': 'Toca un puesto libre para colocarlo',
    'next': 'Siguiente: {i} de 5',
    'groupAccepts': '¿El grupo lo acepta?',
    'accepted': 'Aceptado',
    'rejected': 'Una vergüenza',
    'nextPlayer': 'Siguiente jugador',
    'otherTopic': 'Otro tema',
    'yourTurn': 'Tu ranking',
    'done': 'Ranking terminado. Defiéndelo.',
  },
  'en': {
    'start': 'Start',
    'placeIt': 'Tap a free slot to place it',
    'next': 'Next: {i} of 5',
    'groupAccepts': 'Does the group accept it?',
    'accepted': 'Accepted',
    'rejected': 'A disgrace',
    'nextPlayer': 'Next player',
    'otherTopic': 'Another topic',
    'yourTurn': 'Your ranking',
    'done': 'Ranking done. Defend it.',
  },
};

enum _P { intro, placing, verdict, result }

class BlindRankingGame extends StatefulWidget {
  const BlindRankingGame({super.key});
  @override
  State<BlindRankingGame> createState() => _BlindRankingGameState();
}

class _BlindRankingGameState extends State<BlindRankingGame> {
  static const id = 'blind_ranking';
  final raw = <String, num>{};
  List<Map<String, dynamic>>? topics;
  _P phase = _P.intro;
  int turn = 0;
  Map<String, dynamic>? topic;
  List<String> queue = [];
  int placedCount = 0;
  List<String?> slots = List.filled(5, null);
  int? lastSlot;
  String outcome = '';
  bool accepted = false;

  @override
  void initState() {
    super.initState();
    Content.load(id).then((d) {
      if (!mounted) return;
      setState(() => topics = (d['topics'] as List).map((e) => Map<String, dynamic>.from(e)).toList());
      _newTopic();
    });
  }

  Player get _player {
    final ps = sessionPlayers(context);
    return ps[turn % ps.length];
  }

  void _newTopic() {
    final i = context.read<AppState>().draw(id, topics!.length);
    topic = topics![i];
    final items = (topic!['items'] as List).map((e) => e.toString()).toList()..shuffle(rng);
    queue = items.take(5).toList();
    slots = List.filled(5, null);
    placedCount = 0;
    lastSlot = null;
    setState(() {});
  }

  void _place(int slot) {
    if (slots[slot] != null || placedCount >= queue.length) return;
    setState(() {
      slots[slot] = queue[placedCount];
      lastSlot = slot;
      placedCount++;
    });
    Sfx.play('flip');
    Sfx.vibrate();
    if (placedCount >= 5) {
      Future.delayed(const Duration(milliseconds: 600), () {
        if (mounted) setState(() => phase = _P.verdict);
      });
    }
  }

  void _verdict(bool ok) {
    final p = _player;
    accepted = ok;
    if (ok) {
      award(raw, p.id, 1);
      outcome = '+1';
      Sfx.play('win');
    } else {
      outcome = penalize(raw, p.id);
      Sfx.play('wrong');
    }
    setState(() => phase = _P.result);
  }

  void _nextPlayer() {
    turn++;
    _newTopic();
    setState(() => phase = _P.intro);
  }

  Widget _header() => Column(children: [
        Text(topic!['title'].toString(), style: display(26), textAlign: TextAlign.center),
        if ((topic!['hint'] ?? '').toString().isNotEmpty)
          Text(topic!['hint'].toString(), style: const TextStyle(color: C.muted), textAlign: TextAlign.center),
      ]);

  Widget _slotsView({bool interactive = false}) => Column(children: [
        for (var i = 0; i < 5; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: interactive && slots[i] == null ? () => _place(i) : null,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: slots[i] == null
                      ? (interactive ? C.surface2 : C.surface)
                      : (i == lastSlot ? C.pink.withValues(alpha: 0.35) : C.surface),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: slots[i] == null && interactive ? C.cyan : C.surface2, width: 2),
                ),
                child: Row(children: [
                  SizedBox(width: 34, child: Text('${i + 1}', style: display(26, color: C.yellow))),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 350),
                      transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                      child: Text(slots[i] ?? '—',
                          key: ValueKey(slots[i]),
                          style: display(19, color: slots[i] == null ? C.muted : C.text)),
                    ),
                  ),
                ]),
              ),
            ),
          ),
      ]);

  Widget _intro() {
    final p = _player;
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(children: [
        const Spacer(),
        Text(tr('turnOf'), style: display(20, color: C.muted)),
        const SizedBox(height: 8),
        PlayerBadge(p, size: 90, vertical: true),
        const SizedBox(height: 24),
        BigCard(topic!['title'].toString(), header: (topic!['hint'] ?? '').toString(), fontSize: 26),
        TextButton.icon(onPressed: _newTopic, icon: const Icon(Icons.refresh), label: Text(trg(_s, 'otherTopic'))),
        const Spacer(),
        SizedBox(
            width: double.infinity,
            child: FilledButton(onPressed: () => setState(() => phase = _P.placing), child: Text(trg(_s, 'start')))),
      ]),
    );
  }

  Widget _placing() {
    final current = placedCount < queue.length ? queue[placedCount] : null;
    return ListView(padding: const EdgeInsets.all(16), children: [
      _header(),
      const SizedBox(height: 12),
      if (current != null) ...[
        Text(trg(_s, 'next', {'i': placedCount + 1}), style: const TextStyle(color: C.muted), textAlign: TextAlign.center),
        const SizedBox(height: 4),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          transitionBuilder: (c, a) => SlideTransition(
              position: Tween(begin: const Offset(0, -0.3), end: Offset.zero).animate(a),
              child: FadeTransition(opacity: a, child: c)),
          child: Card(
            key: ValueKey(current),
            color: C.pink,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(current, style: display(26, color: Colors.white), textAlign: TextAlign.center),
            ),
          ),
        ),
        Text(trg(_s, 'placeIt'), style: const TextStyle(color: C.muted), textAlign: TextAlign.center),
      ] else
        Pill(trg(_s, 'done'), color: C.yellow),
      const SizedBox(height: 12),
      _slotsView(interactive: current != null),
    ]);
  }

  Widget _verdictView() => Column(children: [
        Expanded(
          child: ListView(padding: const EdgeInsets.all(16), children: [
            Center(child: PlayerBadge(_player, size: 48)),
            const SizedBox(height: 10),
            _header(),
            const SizedBox(height: 12),
            _slotsView(),
            const SizedBox(height: 12),
            Text(trg(_s, 'groupAccepts'), style: display(24), textAlign: TextAlign.center),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Expanded(
                child: OutlinedButton.icon(
                    onPressed: () => _verdict(false),
                    icon: const Icon(Icons.thumb_down),
                    label: Text(trg(_s, 'rejected')))),
            const SizedBox(width: 12),
            Expanded(
                child: FilledButton.icon(
                    onPressed: () => _verdict(true), icon: const Icon(Icons.thumb_up), label: Text(trg(_s, 'accepted')))),
          ]),
        ),
      ]);

  Widget _result() => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(children: [
          const Spacer(),
          PlayerBadge(_player, size: 90, vertical: true),
          const SizedBox(height: 16),
          Text(trg(_s, accepted ? 'accepted' : 'rejected'), style: display(36, color: accepted ? C.green : C.red)),
          const SizedBox(height: 10),
          Pill(outcome, color: accepted ? C.green : C.yellow),
          const Spacer(),
          SizedBox(width: double.infinity, child: FilledButton(onPressed: _nextPlayer, child: Text(trg(_s, 'nextPlayer')))),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    if (topics == null || topic == null) return GameShell(gameId: id, raw: raw, body: const LoadingView());
    return GameShell(
      gameId: id,
      raw: raw,
      body: switch (phase) {
        _P.intro => _intro(),
        _P.placing => _placing(),
        _P.verdict => _verdictView(),
        _P.result => _result(),
      },
    );
  }
}
