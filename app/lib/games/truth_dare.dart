import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'common.dart';

const Strings _s = {
  'es': {
    'order': 'Orden de turnos',
    'rotating': 'En ronda',
    'random': 'Al azar',
    'truth': 'Verdad',
    'dare': 'Reto',
    'choose': '¿Verdad o reto?',
    'did': 'Cumplió',
    'refused': 'Se negó',
    'another': 'Otra carta',
  },
  'en': {
    'order': 'Turn order',
    'rotating': 'In a circle',
    'random': 'Random',
    'truth': 'Truth',
    'dare': 'Dare',
    'choose': 'Truth or dare?',
    'did': 'Did it',
    'refused': 'Refused',
    'another': 'Another card',
  },
};

enum _Phase { choose, card, refused }

class TruthDareGame extends StatefulWidget {
  const TruthDareGame({super.key});
  @override
  State<TruthDareGame> createState() => _TruthDareGameState();
}

class _TruthDareGameState extends State<TruthDareGame> {
  static const id = 'truth_dare';
  final raw = <String, num>{};
  List<String>? truths;
  List<String>? dares;
  String order = 'rotating';
  int current = 0;
  _Phase phase = _Phase.choose;
  bool isTruth = true;
  int index = 0;
  bool usedAnother = false;
  String penaltyMsg = '';

  @override
  void initState() {
    super.initState();
    final cfg = context.read<AppState>().configFor(id);
    order = cfg['order'] ?? 'rotating';
    Content.load('truth_dare').then((d) {
      if (!mounted) return;
      setState(() {
        truths = (d['truths'] as List).map((e) => e.toString()).toList();
        dares = (d['dares'] as List).map((e) => e.toString()).toList();
        current = rng.nextInt(sessionPlayers(context).length);
      });
    });
  }

  void _draw() {
    final st = context.read<AppState>();
    index = isTruth ? st.draw('truth_dare:t', truths!.length) : st.draw('truth_dare:d', dares!.length);
  }

  void _pick(bool truth) {
    isTruth = truth;
    usedAnother = false;
    _draw();
    Sfx.play('flip');
    setState(() => phase = _Phase.card);
  }

  void _another() {
    _draw();
    Sfx.play('flip');
    setState(() => usedAnother = true);
  }

  void _refuse(Player p) {
    penaltyMsg = penalize(raw, p.id, 2);
    Sfx.play('wrong');
    setState(() => phase = _Phase.refused);
  }

  void _next() {
    final n = sessionPlayers(context).length;
    setState(() {
      if (order == 'random' && n > 1) {
        var r = rng.nextInt(n);
        while (r == current % n) {
          r = rng.nextInt(n);
        }
        current = r;
      } else {
        current = (current + 1) % n;
      }
      phase = _Phase.choose;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (truths == null) return GameShell(gameId: id, raw: raw, body: const LoadingView());
    final players = sessionPlayers(context);
    current = current % players.length;
    final p = players[current];
    final text = isTruth ? truths![index] : dares![index];
    return GameShell(
      gameId: id,
      raw: raw,
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: switch (phase) {
          _Phase.choose => Column(children: [
              ChoiceRow<String>(
                label: trg(_s, 'order'),
                options: const ['rotating', 'random'],
                value: order,
                labelOf: (o) => trg(_s, o),
                onChanged: (v) {
                  setState(() => order = v);
                  context.read<AppState>().saveConfig(id, {'order': v});
                },
              ),
              const Spacer(),
              PlayerBadge(p, size: 110, vertical: true),
              const SizedBox(height: 16),
              Text(trg(_s, 'choose'), style: display(30)),
              const Spacer(),
              Row(children: [
                Expanded(
                  child: SizedBox(
                    height: 90,
                    child: FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: C.cyan, foregroundColor: Colors.black),
                      onPressed: () => _pick(true),
                      child: Text('🤫 ${trg(_s, 'truth')}'),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 90,
                    child: FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: C.pink),
                      onPressed: () => _pick(false),
                      child: Text('😈 ${trg(_s, 'dare')}'),
                    ),
                  ),
                ),
              ]),
            ]),
          _Phase.card => Column(children: [
              PlayerBadge(p, size: 44),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: BigCard(text,
                        header: isTruth ? '🤫 ${trg(_s, 'truth')}' : '😈 ${trg(_s, 'dare')}',
                        color: isTruth ? C.cyan.withValues(alpha: 0.18) : C.pink.withValues(alpha: 0.18),
                        fontSize: 28),
                  ),
                ),
              ),
              if (!usedAnother)
                TextButton.icon(
                    onPressed: _another, icon: const Icon(Icons.refresh), label: Text(trg(_s, 'another'))),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: C.red),
                    onPressed: () => _refuse(p),
                    child: Text(trg(_s, 'refused')),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: C.green, foregroundColor: Colors.black),
                    onPressed: () {
                      Sfx.play('correct');
                      _next();
                    },
                    child: Text(trg(_s, 'did')),
                  ),
                ),
              ]),
            ]),
          _Phase.refused => Column(children: [
              const Spacer(),
              const Text('🐔', style: TextStyle(fontSize: 100)),
              PlayerBadge(p, size: 70, vertical: true),
              const SizedBox(height: 12),
              Pill(penaltyMsg, color: C.yellow),
              const Spacer(),
              SizedBox(width: double.infinity, child: FilledButton(onPressed: _next, child: Text(tr('nextTurn')))),
            ]),
        },
      ),
    );
  }
}
