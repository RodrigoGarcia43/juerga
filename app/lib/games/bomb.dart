import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'common.dart';

const Strings _s = {
  'es': {
    'fuse': 'Mecha',
    'short': 'Corta (8-20 s)',
    'medium': 'Media (15-40 s)',
    'long': 'Larga (30-75 s)',
    'tapToPass': 'Di algo y TOCA para pasar',
    'boom': '¡BUM!',
    'exploded': 'Le explotó a',
    'startRound': 'Encender la mecha',
    'category': 'Categoría',
    'newCategory': 'Otra categoría',
  },
  'en': {
    'fuse': 'Fuse',
    'short': 'Short (8-20 s)',
    'medium': 'Medium (15-40 s)',
    'long': 'Long (30-75 s)',
    'tapToPass': 'Say one and TAP to pass',
    'boom': 'BOOM!',
    'exploded': 'It blew up on',
    'startRound': 'Light the fuse',
    'category': 'Category',
    'newCategory': 'Another category',
  },
};

enum _Phase { ready, ticking, exploded }

class BombGame extends StatefulWidget {
  const BombGame({super.key});
  @override
  State<BombGame> createState() => _BombGameState();
}

class _BombGameState extends State<BombGame> with SingleTickerProviderStateMixin {
  static const id = 'bomb';
  final raw = <String, num>{};
  List<String>? cats;
  String fuse = 'medium';
  _Phase phase = _Phase.ready;
  String category = '';
  int current = 0;
  Player? loser;
  String penalty = '';
  Timer? _timer;
  Timer? _tick;
  DateTime? _start;
  Duration _total = Duration.zero;
  late final AnimationController shake =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 120))..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    final cfg = context.read<AppState>().configFor(id);
    fuse = cfg['fuse'] ?? 'medium';
    Content.strings('bomb', 'categories').then((c) {
      if (!mounted) return;
      setState(() => cats = c);
      _newCategory();
      current = rng.nextInt(sessionPlayers(context).length);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _tick?.cancel();
    shake.dispose();
    super.dispose();
  }

  void _newCategory() {
    final i = context.read<AppState>().draw('bomb', cats!.length);
    setState(() => category = cats![i]);
  }

  (int, int) get _range => switch (fuse) { 'short' => (8, 20), 'long' => (30, 75), _ => (15, 40) };

  void _light() {
    final (a, b) = _range;
    _total = Duration(milliseconds: (a + rng.nextDouble() * (b - a)) * 1000 ~/ 1);
    _start = DateTime.now();
    phase = _Phase.ticking;
    _timer = Timer(_total, _explode);
    _scheduleTick();
    Sfx.play('go');
    setState(() {});
  }

  void _scheduleTick() {
    if (phase != _Phase.ticking) return;
    final elapsed = DateTime.now().difference(_start!);
    final frac = (elapsed.inMilliseconds / _total.inMilliseconds).clamp(0.0, 1.0);
    // El tic-tac se acelera (sin delatar cuánto falta exactamente).
    final ms = (900 - 650 * frac + rng.nextInt(120)).toInt();
    _tick = Timer(Duration(milliseconds: ms), () {
      Sfx.play('tick');
      _scheduleTick();
    });
  }

  void _pass() {
    if (phase != _Phase.ticking) return;
    final players = sessionPlayers(context);
    setState(() => current = (current + 1) % players.length);
    Sfx.vibrate();
  }

  void _explode() {
    _tick?.cancel();
    final players = sessionPlayers(context);
    current = current % players.length;
    loser = players[current];
    penalty = penalize(raw, loser!.id);
    phase = _Phase.exploded;
    Sfx.play('boom');
    Sfx.vibrate(heavy: true);
    Future.delayed(const Duration(milliseconds: 200), () => Sfx.vibrate(heavy: true));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final players = sessionPlayers(context);
    if (cats == null) return GameShell(gameId: id, raw: raw, body: const LoadingView());
    current = current % players.length;
    final p = players[current];
    return GameShell(
      gameId: id,
      raw: raw,
      canFinish: phase != _Phase.ticking,
      background: phase == _Phase.exploded ? const Color(0xFF3A0D12) : null,
      body: switch (phase) {
        _Phase.ready => ListView(padding: const EdgeInsets.all(20), children: [
            BigCard(category, header: trg(_s, 'category'), fontSize: 28),
            TextButton.icon(
                onPressed: _newCategory, icon: const Icon(Icons.refresh), label: Text(trg(_s, 'newCategory'))),
            const SizedBox(height: 12),
            ChoiceRow<String>(
              label: trg(_s, 'fuse'),
              options: const ['short', 'medium', 'long'],
              value: fuse,
              labelOf: (o) => trg(_s, o),
              onChanged: (v) {
                setState(() => fuse = v);
                context.read<AppState>().saveConfig(id, {'fuse': v});
              },
            ),
            const SizedBox(height: 20),
            Center(child: PlayerBadge(p, size: 56)),
            const SizedBox(height: 20),
            FilledButton.icon(
                onPressed: _light, icon: const Text('💣', style: TextStyle(fontSize: 22)), label: Text(trg(_s, 'startRound'))),
          ]),
        _Phase.ticking => GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => _pass(),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(children: [
                BigCard(category, header: trg(_s, 'category'), fontSize: 24),
                const Spacer(),
                AnimatedBuilder(
                  animation: shake,
                  builder: (c, child) => Transform.rotate(angle: (shake.value - 0.5) * 0.12, child: child),
                  child: const Text('💣', style: TextStyle(fontSize: 110)),
                ),
                const SizedBox(height: 10),
                AvatarImg(p.avatar, size: 110, ring: true, ringColor: C.orange),
                const SizedBox(height: 8),
                Text(playerName(p), style: display(38)),
                const Spacer(),
                Text(trg(_s, 'tapToPass'), style: display(20, color: C.muted)),
              ]),
            ),
          ),
        _Phase.exploded => Padding(
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              const Spacer(),
              Text('💥', style: const TextStyle(fontSize: 120)),
              Text(trg(_s, 'boom'), style: display(64, color: C.orange)),
              const SizedBox(height: 16),
              Text(trg(_s, 'exploded'), style: display(22, color: C.muted)),
              const SizedBox(height: 8),
              PlayerBadge(loser!, size: 64, vertical: true),
              const SizedBox(height: 14),
              Pill(penalty, color: C.yellow),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    _newCategory();
                    setState(() => phase = _Phase.ready);
                  },
                  child: Text(tr('nextRound')),
                ),
              ),
            ]),
          ),
      },
    );
  }
}
