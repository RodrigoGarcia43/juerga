import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'common.dart';

const Strings _s = {
  'es': {
    'answerAloud': 'Responde en voz alta con un nombre',
    'saidIt': 'Ya lo dije',
    'whoNamed': '¿A quién nombró?',
    'named': 'Te nombraron',
    'payToKnow': 'Pagar para saber',
    'rather': 'Prefiero no saber',
    'heads': '¡Cara! La pregunta era:',
    'tails': 'Cruz. Te quedas con la duda.',
    'reader': 'Lee',
  },
  'en': {
    'answerAloud': 'Answer out loud with a name',
    'saidIt': 'I said it',
    'whoNamed': 'Who did they name?',
    'named': 'You were named',
    'payToKnow': 'Pay to find out',
    'rather': 'I\'d rather not know',
    'heads': 'Heads! The question was:',
    'tails': 'Tails. You\'ll never know.',
    'reader': 'Reads',
  },
};

enum _Phase { pass, read, named, flipping, outcome }

class ParanoiaGame extends StatefulWidget {
  const ParanoiaGame({super.key});
  @override
  State<ParanoiaGame> createState() => _ParanoiaGameState();
}

class _ParanoiaGameState extends State<ParanoiaGame> with SingleTickerProviderStateMixin {
  static const id = 'paranoia';
  final raw = <String, num>{};
  List<String>? prompts;
  int reader = 0;
  int index = 0;
  _Phase phase = _Phase.pass;
  Player? named;
  String penaltyMsg = '';
  bool heads = false;
  late final AnimationController coin =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));

  @override
  void initState() {
    super.initState();
    Content.strings('paranoia', 'prompts').then((p) {
      if (!mounted) return;
      setState(() {
        prompts = p;
        reader = rng.nextInt(sessionPlayers(context).length);
      });
      _draw();
    });
  }

  @override
  void dispose() {
    coin.dispose();
    super.dispose();
  }

  void _draw() => index = context.read<AppState>().draw(id, prompts!.length);

  Future<void> _askNamed() async {
    final sel = await pickPlayers(context, players: sessionPlayers(context), title: trg(_s, 'whoNamed'));
    if (!mounted || sel == null || sel.isEmpty) return;
    setState(() {
      named = sel.first;
      phase = _Phase.named;
    });
  }

  void _pay() {
    penaltyMsg = penalize(raw, named!.id);
    heads = rng.nextBool();
    Sfx.play('coin');
    setState(() => phase = _Phase.flipping);
    coin.forward(from: 0).whenComplete(() {
      if (!mounted) return;
      Sfx.play(heads ? 'correct' : 'wrong');
      Sfx.vibrate();
      setState(() => phase = _Phase.outcome);
    });
  }

  void _next() {
    final n = sessionPlayers(context).length;
    _draw();
    setState(() {
      reader = (reader + 1) % n;
      named = null;
      penaltyMsg = '';
      phase = _Phase.pass;
    });
  }

  Widget _coin() {
    return AnimatedBuilder(
      animation: coin,
      builder: (c, _) {
        // Varias vueltas que terminan en la cara correcta.
        final turns = 6 + (heads ? 0 : 0.5);
        final angle = Curves.easeOutCubic.transform(coin.value) * turns * 2 * math.pi;
        final showingHeads = math.cos(angle) >= 0;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.002)
            ..rotateX(angle),
          child: Container(
            width: 160,
            height: 160,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: showingHeads ? C.yellow : C.orange,
              border: Border.all(color: Colors.white70, width: 6),
            ),
            child: Text(showingHeads ? '👀' : '🙈', style: const TextStyle(fontSize: 70)),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (prompts == null) return GameShell(gameId: id, raw: raw, body: const LoadingView());
    final players = sessionPlayers(context);
    reader = reader % players.length;
    final r = players[reader];
    final q = prompts![index];
    return GameShell(
      gameId: id,
      raw: raw,
      canFinish: phase != _Phase.flipping,
      body: switch (phase) {
        _Phase.pass => PassPhone(
            player: r,
            subtitle: tr('onlyYou', {'name': playerName(r)}),
            onReady: () => setState(() => phase = _Phase.read)),
        _Phase.read => Padding(
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              Text(tr('onlyYou', {'name': playerName(r)}), style: display(18, color: C.muted)),
              Expanded(child: Center(child: BigCard(q, color: C.surface2, fontSize: 28))),
              Text(trg(_s, 'answerAloud'), style: display(20, color: C.yellow), textAlign: TextAlign.center),
              const SizedBox(height: 16),
              SizedBox(width: double.infinity, child: FilledButton(onPressed: _askNamed, child: Text(trg(_s, 'saidIt')))),
            ]),
          ),
        _Phase.named => Padding(
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              const Spacer(),
              Text(trg(_s, 'named'), style: display(24, color: C.muted)),
              const SizedBox(height: 10),
              PlayerBadge(named!, size: 110, vertical: true),
              const SizedBox(height: 16),
              Pill('${trg(_s, 'payToKnow')}: ${penaltyText()}', color: C.yellow),
              const Spacer(),
              Row(children: [
                Expanded(child: OutlinedButton(onPressed: _next, child: Text(trg(_s, 'rather')))),
                const SizedBox(width: 12),
                Expanded(child: FilledButton(onPressed: _pay, child: Text(trg(_s, 'payToKnow')))),
              ]),
            ]),
          ),
        _Phase.flipping => Center(child: _coin()),
        _Phase.outcome => Padding(
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              const SizedBox(height: 10),
              Pill('${playerName(named!)}: $penaltyMsg', color: C.yellow),
              const Spacer(),
              _coin(),
              const SizedBox(height: 20),
              if (heads) ...[
                Text(trg(_s, 'heads'), style: display(24, color: C.green)),
                const SizedBox(height: 10),
                BigCard(q, color: C.surface2, fontSize: 28),
              ] else
                Text(trg(_s, 'tails'), style: display(28, color: C.orange), textAlign: TextAlign.center),
              const Spacer(),
              SizedBox(width: double.infinity, child: FilledButton(onPressed: _next, child: Text(tr('nextTurn')))),
            ]),
          ),
      },
    );
  }
}
