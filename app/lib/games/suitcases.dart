import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'common.dart';

const Strings _s = {
  'es': {
    'mission': 'Misión',
    'start': 'Abrir maletas',
    'roundN': 'Ronda {i} de {n}',
    'pickOne': 'Elige una maleta',
    'keep': 'Me la quedo',
    'swap': 'Cambiar',
    'swapped': 'Cambiada. Esta es la definitiva.',
    'nextRound': 'Siguiente ronda',
    'yourCombo': 'Tu combinación. Preséntala.',
    'groupAccepts': '¿El grupo lo acepta?',
    'accepted': 'Aceptado',
    'rejected': 'Rechazado',
    'nextPlayer': 'Siguiente jugador',
    'otherMission': 'Otra misión',
    'seeCombo': 'Ver combinación',
  },
  'en': {
    'mission': 'Mission',
    'start': 'Open suitcases',
    'roundN': 'Round {i} of {n}',
    'pickOne': 'Pick a suitcase',
    'keep': 'Keep it',
    'swap': 'Swap',
    'swapped': 'Swapped. This one is final.',
    'nextRound': 'Next round',
    'yourCombo': 'Your combo. Pitch it.',
    'groupAccepts': 'Does the group accept it?',
    'accepted': 'Accepted',
    'rejected': 'Rejected',
    'nextPlayer': 'Next player',
    'otherMission': 'Another mission',
    'seeCombo': 'See combo',
  },
};

enum _P { intro, round, combo, result }

class SuitcasesGame extends StatefulWidget {
  const SuitcasesGame({super.key});
  @override
  State<SuitcasesGame> createState() => _SuitcasesGameState();
}

class _SuitcasesGameState extends State<SuitcasesGame> {
  static const id = 'suitcases';
  final raw = <String, num>{};
  List<Map<String, dynamic>>? scenarios;
  Map<String, dynamic>? scenario;
  _P phase = _P.intro;
  int turn = 0;
  int roundIdx = 0;
  List<Map<String, dynamic>> cases = [];
  int? opened; // primera maleta abierta
  int? finalIdx; // la definitiva
  bool didSwap = false;
  final picks = <(String, Map<String, dynamic>)>[];
  bool accepted = false;
  String outcome = '';

  @override
  void initState() {
    super.initState();
    Content.load(id).then((d) {
      if (!mounted) return;
      scenarios = (d['scenarios'] as List).map((e) => Map<String, dynamic>.from(e)).toList();
      _newScenario();
    });
  }

  Player get _player {
    final ps = sessionPlayers(context);
    return ps[turn % ps.length];
  }

  List<Map<String, dynamic>> get _rounds =>
      (scenario!['rounds'] as List).map((e) => Map<String, dynamic>.from(e)).toList();

  void _newScenario() {
    final i = context.read<AppState>().draw(id, scenarios!.length);
    setState(() => scenario = scenarios![i]);
  }

  void _startRounds() {
    picks.clear();
    roundIdx = 0;
    _prepareRound();
    setState(() => phase = _P.round);
  }

  void _prepareRound() {
    final opts = (_rounds[roundIdx]['options'] as List).map((e) => Map<String, dynamic>.from(e)).toList()..shuffle(rng);
    cases = opts.take(6).toList();
    opened = null;
    finalIdx = null;
    didSwap = false;
  }

  void _open(int i) {
    if (opened != null) return;
    setState(() => opened = i);
    Sfx.play('flip');
    Sfx.vibrate();
  }

  void _keep() {
    setState(() => finalIdx = opened);
    Sfx.play('correct');
  }

  void _swap() {
    final closed = [for (var k = 0; k < cases.length; k++) if (k != opened) k];
    if (closed.isEmpty) return _keep();
    setState(() {
      finalIdx = closed[rng.nextInt(closed.length)];
      didSwap = true;
    });
    Sfx.play('flip');
    Sfx.vibrate();
  }

  void _confirmRound() {
    picks.add((_rounds[roundIdx]['name'].toString(), cases[finalIdx!]));
    if (roundIdx + 1 >= _rounds.length) {
      Sfx.play('win');
      setState(() => phase = _P.combo);
    } else {
      roundIdx++;
      _prepareRound();
      setState(() {});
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
    _newScenario();
    setState(() => phase = _P.intro);
  }

  Widget _goal({double size = 24}) => Text('${scenario!['icon'] ?? '🧳'} ${scenario!['goal']}',
      style: display(size), textAlign: TextAlign.center);

  Widget _optionCard(Map<String, dynamic> o, {Color color = C.surface2, bool big = true}) => Card(
        color: color,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(children: [
            Text(o['name'].toString(), style: display(big ? 26 : 20), textAlign: TextAlign.center),
            if ((o['desc'] ?? '').toString().isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(o['desc'].toString(), style: const TextStyle(color: C.muted, fontSize: 15), textAlign: TextAlign.center),
            ],
          ]),
        ),
      );

  Widget _suitcase(int i) {
    final isOpen = i == opened || i == finalIdx;
    final isFinal = i == finalIdx;
    return GestureDetector(
      onTap: opened == null ? () => _open(i) : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        decoration: BoxDecoration(
          color: isFinal ? C.green.withValues(alpha: 0.25) : (isOpen ? C.pink.withValues(alpha: 0.25) : C.surface),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: isFinal ? C.green : (isOpen ? C.pink : C.surface2), width: 2),
        ),
        child: Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            transitionBuilder: (c, a) => RotationTransition(
                turns: Tween(begin: 0.5, end: 1.0).animate(a), child: ScaleTransition(scale: a, child: c)),
            child: isOpen
                ? Padding(
                    key: const ValueKey('open'),
                    padding: const EdgeInsets.all(6),
                    child: Text(cases[i]['name'].toString(),
                        style: display(14), textAlign: TextAlign.center, maxLines: 4, overflow: TextOverflow.ellipsis),
                  )
                : Column(key: const ValueKey('closed'), mainAxisSize: MainAxisSize.min, children: [
                    const Text('🧳', style: TextStyle(fontSize: 46)),
                    Text('${i + 1}', style: display(16, color: C.muted)),
                  ]),
          ),
        ),
      ),
    );
  }

  Widget _intro() => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(children: [
          const Spacer(),
          Text(tr('turnOf'), style: display(20, color: C.muted)),
          const SizedBox(height: 8),
          PlayerBadge(_player, size: 90, vertical: true),
          const SizedBox(height: 24),
          Text(trg(_s, 'mission'), style: display(18, color: C.muted)),
          _goal(size: 30),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 6, alignment: WrapAlignment.center, children: [
            for (final r in _rounds) Pill(r['name'].toString(), color: C.cyan),
          ]),
          TextButton.icon(onPressed: _newScenario, icon: const Icon(Icons.refresh), label: Text(trg(_s, 'otherMission'))),
          const Spacer(),
          SizedBox(width: double.infinity, child: FilledButton(onPressed: _startRounds, child: Text(trg(_s, 'start')))),
        ]),
      );

  Widget _round() {
    final r = _rounds[roundIdx];
    return Column(children: [
      Expanded(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          _goal(size: 18),
          const SizedBox(height: 6),
          Text(trg(_s, 'roundN', {'i': roundIdx + 1, 'n': _rounds.length}),
              style: const TextStyle(color: C.muted), textAlign: TextAlign.center),
          Text(r['name'].toString(), style: display(34, color: C.yellow), textAlign: TextAlign.center),
          const SizedBox(height: 10),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 3,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 0.95,
            children: [for (var i = 0; i < cases.length; i++) _suitcase(i)],
          ),
          const SizedBox(height: 12),
          if (opened == null)
            Text(trg(_s, 'pickOne'), style: display(20, color: C.muted), textAlign: TextAlign.center)
          else if (finalIdx == null)
            _optionCard(cases[opened!], color: C.pink.withValues(alpha: 0.2))
          else ...[
            if (didSwap) Center(child: Pill(trg(_s, 'swapped'), color: C.yellow)),
            const SizedBox(height: 6),
            _optionCard(cases[finalIdx!], color: C.green.withValues(alpha: 0.2)),
          ],
        ]),
      ),
      if (opened != null)
        Padding(
          padding: const EdgeInsets.all(16),
          child: finalIdx == null
              ? Row(children: [
                  Expanded(
                      child: OutlinedButton.icon(
                          onPressed: _swap, icon: const Icon(Icons.swap_horiz), label: Text(trg(_s, 'swap')))),
                  const SizedBox(width: 12),
                  Expanded(
                      child: FilledButton.icon(
                          onPressed: _keep, icon: const Icon(Icons.check), label: Text(trg(_s, 'keep')))),
                ])
              : SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _confirmRound,
                    child: Text(trg(_s, roundIdx + 1 >= _rounds.length ? 'seeCombo' : 'nextRound')),
                  ),
                ),
        ),
    ]);
  }

  Widget _combo() => Column(children: [
        Expanded(
          child: ListView(padding: const EdgeInsets.all(16), children: [
            Center(child: PlayerBadge(_player, size: 48)),
            const SizedBox(height: 8),
            _goal(),
            const SizedBox(height: 4),
            Text(trg(_s, 'yourCombo'), style: const TextStyle(color: C.muted), textAlign: TextAlign.center),
            const SizedBox(height: 10),
            for (final (round, o) in picks) ...[
              Text(round, style: display(16, color: C.cyan)),
              _optionCard(o, big: false),
              const SizedBox(height: 4),
            ],
            const SizedBox(height: 8),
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
    if (scenario == null) return GameShell(gameId: id, raw: raw, body: const LoadingView());
    return GameShell(
      gameId: id,
      raw: raw,
      canFinish: phase != _P.round,
      body: switch (phase) {
        _P.intro => _intro(),
        _P.round => _round(),
        _P.combo => _combo(),
        _P.result => _result(),
      },
    );
  }
}
