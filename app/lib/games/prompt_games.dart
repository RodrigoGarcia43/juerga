import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'common.dart';

const Strings _s = {
  'es': {
    'mostLikelyPrefix': '¿Quién es más probable que',
    'neverPrefix': 'Yo nunca',
    'wouldRatherPrefix': '¿Qué prefieres?',
    'point': '3, 2, 1… ¡Señalen!',
    'vote': '3, 2, 1… ¡Voten!',
    'whoMostPointed': '¿Quién fue el más señalado?',
    'whoDidIt': '¿Quién lo ha hecho?',
    'whoMinority': '¿Quién quedó en minoría? (empate: todos)',
    'handUp': 'Mano arriba',
    'handDown': 'Mano abajo',
    'or': 'o',
    'cleanRound': 'Ronda limpia. Sospechoso.',
  },
  'en': {
    'mostLikelyPrefix': 'Who\'s most likely to',
    'neverPrefix': 'Never have I ever',
    'wouldRatherPrefix': 'Would you rather…',
    'point': '3, 2, 1… Point!',
    'vote': '3, 2, 1… Vote!',
    'whoMostPointed': 'Who got the most fingers?',
    'whoDidIt': 'Who has done it?',
    'whoMinority': 'Who was in the minority? (tie: everyone)',
    'handUp': 'Hand up',
    'handDown': 'Hand down',
    'or': 'or',
    'cleanRound': 'Clean round. Suspicious.',
  },
};

enum PromptKind { mostLikely, never, wouldRather }

class MostLikelyGame extends StatelessWidget {
  const MostLikelyGame({super.key});
  @override
  Widget build(BuildContext context) => const PromptDrinkGame(gameId: 'most_likely', kind: PromptKind.mostLikely);
}

class NeverGame extends StatelessWidget {
  const NeverGame({super.key});
  @override
  Widget build(BuildContext context) => const PromptDrinkGame(gameId: 'never', kind: PromptKind.never);
}

class WouldRatherGame extends StatelessWidget {
  const WouldRatherGame({super.key});
  @override
  Widget build(BuildContext context) => const PromptDrinkGame(gameId: 'would_rather', kind: PromptKind.wouldRather);
}

String stripDots(String s) => s.replaceFirst(RegExp(r'^\s*(\.\.\.|…)\s*'), '');

class PromptDrinkGame extends StatefulWidget {
  final String gameId;
  final PromptKind kind;
  const PromptDrinkGame({super.key, required this.gameId, required this.kind});
  @override
  State<PromptDrinkGame> createState() => _PromptDrinkGameState();
}

class _PromptDrinkGameState extends State<PromptDrinkGame> {
  final raw = <String, num>{};
  List<dynamic>? items;
  int index = 0;
  int? countdown;
  List<(Player, String)>? outcome;
  Timer? _cd;

  String get file => switch (widget.kind) {
        PromptKind.mostLikely => 'most_likely',
        PromptKind.never => 'never',
        PromptKind.wouldRather => 'would_rather',
      };

  @override
  void initState() {
    super.initState();
    Content.load(file).then((d) {
      if (!mounted) return;
      items = d['prompts'] as List;
      _next();
    });
  }

  @override
  void dispose() {
    _cd?.cancel();
    super.dispose();
  }

  void _next() {
    final i = context.read<AppState>().draw(widget.gameId, items!.length);
    setState(() {
      index = i;
      outcome = null;
      countdown = null;
    });
  }

  void _startCountdown() {
    setState(() => countdown = 3);
    Sfx.play('tick');
    _cd = Timer.periodic(const Duration(milliseconds: 800), (t) {
      if (!mounted) return;
      if (countdown! <= 1) {
        t.cancel();
        Sfx.play('go');
        Sfx.vibrate();
        setState(() => countdown = 0);
        _ask();
      } else {
        Sfx.play('tick');
        setState(() => countdown = countdown! - 1);
      }
    });
  }

  Future<void> _ask() async {
    final title = switch (widget.kind) {
      PromptKind.mostLikely => trg(_s, 'whoMostPointed'),
      PromptKind.never => trg(_s, 'whoDidIt'),
      PromptKind.wouldRather => trg(_s, 'whoMinority'),
    };
    final sel = await pickPlayers(context,
        players: sessionPlayers(context), title: title, multi: true, allowNone: true);
    if (!mounted || sel == null) {
      setState(() => countdown = null);
      return;
    }
    setState(() {
      outcome = [for (final p in sel) (p, penalize(raw, p.id))];
      countdown = null;
    });
    if (sel.isNotEmpty) Sfx.play('wrong');
  }

  Widget _card() {
    final item = items![index];
    switch (widget.kind) {
      case PromptKind.mostLikely:
        return BigCard(stripDots(item.toString()),
            header: '${trg(_s, 'mostLikelyPrefix')}…', color: C.surface2, fontSize: 30);
      case PromptKind.never:
        return BigCard('${trg(_s, 'neverPrefix')} ${stripDots(item.toString())}',
            header: '🙊', color: C.surface2, fontSize: 30);
      case PromptKind.wouldRather:
        final m = Map<String, dynamic>.from(item as Map);
        return Column(children: [
          Text(trg(_s, 'wouldRatherPrefix'), style: display(26, color: C.yellow)),
          const SizedBox(height: 10),
          _option(m['a'], C.pink, '🙋 ${trg(_s, 'handUp')}'),
          Padding(padding: const EdgeInsets.all(6), child: Text(trg(_s, 'or'), style: display(22, color: C.muted))),
          _option(m['b'], C.cyan, '🫳 ${trg(_s, 'handDown')}'),
        ]);
    }
  }

  Widget _option(String text, Color color, String hint) => Card(
        color: color.withValues(alpha: 0.18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: color, width: 2)),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(children: [
            Text(text, style: display(24), textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(hint, style: TextStyle(color: color)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    if (items == null) return GameShell(gameId: widget.gameId, raw: raw, body: const LoadingView());
    final needsCountdown = widget.kind != PromptKind.never;
    return GameShell(
      gameId: widget.gameId,
      raw: raw,
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(children: [
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: Column(children: [
                  _card(),
                  if (countdown != null && countdown! > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 20),
                      child: Text('$countdown', style: display(90, color: C.yellow)),
                    ),
                  if (outcome != null) ...[
                    const SizedBox(height: 20),
                    if (outcome!.isEmpty) Pill(trg(_s, 'cleanRound'), color: C.green),
                    Wrap(spacing: 12, runSpacing: 12, alignment: WrapAlignment.center, children: [
                      for (final (p, txt) in outcome!)
                        Column(mainAxisSize: MainAxisSize.min, children: [
                          AvatarImg(p.avatar, size: 54),
                          Text(playerName(p), style: const TextStyle(fontWeight: FontWeight.bold)),
                          Text(txt, style: const TextStyle(color: C.yellow, fontSize: 12)),
                        ]),
                    ]),
                  ],
                ]),
              ),
            ),
          ),
          if (outcome == null && countdown == null)
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: needsCountdown ? _startCountdown : _ask,
                child: Text(switch (widget.kind) {
                  PromptKind.mostLikely => trg(_s, 'point'),
                  PromptKind.never => trg(_s, 'whoDidIt'),
                  PromptKind.wouldRather => trg(_s, 'vote'),
                }),
              ),
            ),
          if (outcome != null)
            Row(children: [
              Expanded(
                child: OutlinedButton(onPressed: _ask, child: Text(tr('edit'))),
              ),
              const SizedBox(width: 12),
              Expanded(flex: 2, child: FilledButton(onPressed: _next, child: Text(tr('next')))),
            ]),
        ]),
      ),
    );
  }
}
