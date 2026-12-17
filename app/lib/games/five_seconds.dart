import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'common.dart';

const Strings _s = {
  'es': {
    'secondsLabel': 'Segundos',
    'hidden': 'La consigna sale al pulsar',
    'didIt': '¿Lo logró?',
    'say3': 'Di 3 en voz alta',
    'tapToStart': 'Léela y toca la pantalla para empezar',
    'answer': '¡Responde!',
  },
  'en': {
    'secondsLabel': 'Seconds',
    'hidden': 'The prompt shows when you press',
    'didIt': 'Did they make it?',
    'say3': 'Say 3 out loud',
    'tapToStart': 'Read it and tap the screen to start',
    'answer': 'Answer!',
  },
};

enum _Phase { ready, running, judging, result }

class FiveSecondsGame extends StatefulWidget {
  const FiveSecondsGame({super.key});
  @override
  State<FiveSecondsGame> createState() => _FiveSecondsGameState();
}

class _FiveSecondsGameState extends State<FiveSecondsGame> {
  static const id = 'five_seconds';
  final raw = <String, num>{};
  List<String>? prompts;
  int seconds = 5;
  int current = 0;
  int index = 0;
  _Phase phase = _Phase.ready;
  int left = 0;
  String resultText = '';
  bool success = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    final cfg = context.read<AppState>().configFor(id);
    seconds = cfg['seconds'] ?? 5;
    Content.strings('five_seconds', 'prompts').then((p) {
      if (!mounted) return;
      setState(() {
        prompts = p;
        current = rng.nextInt(sessionPlayers(context).length);
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  bool reading = false;

  /// Muestra la consigna sin límite de tiempo: la cuenta empieza al tocar la pantalla.
  void _go() {
    index = context.read<AppState>().draw(id, prompts!.length);
    reading = true;
    phase = _Phase.running;
    Sfx.play('flip');
    setState(() {});
  }

  void _startAnswer() {
    if (!reading) return;
    reading = false;
    left = seconds;
    Sfx.play('go');
    Sfx.vibrate();
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      left--;
      if (left <= 0) {
        t.cancel();
        Sfx.play('buzzer');
        Sfx.vibrate(heavy: true);
        setState(() => phase = _Phase.judging);
      } else {
        Sfx.play('tick');
        setState(() {});
      }
    });
    setState(() {});
  }

  void _judge(Player p, bool ok) {
    success = ok;
    if (ok) {
      award(raw, p.id);
      resultText = '+1';
      Sfx.play('correct');
    } else {
      resultText = penalize(raw, p.id);
      Sfx.play('wrong');
    }
    setState(() => phase = _Phase.result);
  }

  void _next() {
    final n = sessionPlayers(context).length;
    setState(() {
      current = (current + 1) % n;
      phase = _Phase.ready;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (prompts == null) return GameShell(gameId: id, raw: raw, body: const LoadingView());
    final players = sessionPlayers(context);
    current = current % players.length;
    final p = players[current];
    return GameShell(
      gameId: id,
      raw: raw,
      canFinish: phase != _Phase.running,
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: switch (phase) {
          _Phase.ready => Column(children: [
              ChoiceRow<int>(
                label: trg(_s, 'secondsLabel'),
                options: const [5, 7, 10],
                value: seconds,
                labelOf: (v) => tr('seconds', {'n': v}),
                onChanged: (v) {
                  setState(() => seconds = v);
                  context.read<AppState>().saveConfig(id, {'seconds': v});
                },
              ),
              const Spacer(),
              Text(tr('turnOf'), style: display(22, color: C.muted)),
              const SizedBox(height: 10),
              PlayerBadge(p, size: 110, vertical: true),
              const SizedBox(height: 16),
              Text(trg(_s, 'hidden'), style: const TextStyle(color: C.muted)),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: FilledButton(onPressed: _go, child: Text(tr('go'))),
              ),
            ]),
          _Phase.running => GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _startAnswer,
              child: Column(children: [
                PlayerBadge(p, size: 44),
                const SizedBox(height: 16),
                BigCard(prompts![index], header: trg(_s, 'say3'), color: C.surface2, fontSize: 30),
                const Spacer(),
                if (reading) ...[
                  const Icon(Icons.touch_app_rounded, size: 64, color: C.cyan),
                  const SizedBox(height: 8),
                  Text(trg(_s, 'tapToStart'), style: display(26, color: C.cyan), textAlign: TextAlign.center),
                ] else ...[
                  Text(trg(_s, 'answer'), style: display(30, color: C.pink)),
                  Text('$left', style: display(150, color: left <= 2 ? C.red : C.yellow)),
                ],
                const Spacer(),
              ]),
            ),
          _Phase.judging => Column(children: [
              BigCard(prompts![index], color: C.surface2, fontSize: 24),
              const Spacer(),
              Text(tr('timeUp'), style: display(48, color: C.orange)),
              const SizedBox(height: 10),
              PlayerBadge(p, size: 70, vertical: true),
              const SizedBox(height: 10),
              Text(trg(_s, 'didIt'), style: display(28)),
              const Spacer(),
              Row(children: [
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: C.red),
                    onPressed: () => _judge(p, false),
                    child: Text(tr('no')),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: C.green, foregroundColor: Colors.black),
                    onPressed: () => _judge(p, true),
                    child: Text(tr('yes')),
                  ),
                ),
              ]),
            ]),
          _Phase.result => Column(children: [
              const Spacer(),
              Text(success ? '🎉' : '🍺', style: const TextStyle(fontSize: 100)),
              PlayerBadge(p, size: 70, vertical: true),
              const SizedBox(height: 12),
              Pill(resultText, color: success ? C.green : C.yellow),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: FilledButton(onPressed: _next, child: Text(tr('nextTurn'))),
              ),
            ]),
        },
      ),
    );
  }
}
