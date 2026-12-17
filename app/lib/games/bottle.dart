import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'common.dart';

const Strings _s = {
  'es': {
    'spinA': 'Girar (¿quién hace?)',
    'spinB': 'Girar (¿a quién le toca?)',
    'does': 'Hace',
    'receives': 'Le toca',
    'dare': 'Reto',
    'question': 'Pregunta',
    'random': 'Al azar',
    'choose': '¿Qué les toca?',
    'done': 'Cumplido',
    'refused': 'Se negó',
    'whoRefused': '¿Quién se negó?',
    'spinAgain': 'Girar otra vez',
  },
  'en': {
    'spinA': 'Spin (who does it?)',
    'spinB': 'Spin (to whom?)',
    'does': 'Does it',
    'receives': 'To',
    'dare': 'Dare',
    'question': 'Question',
    'random': 'Random',
    'choose': 'What will it be?',
    'done': 'Done',
    'refused': 'Refused',
    'whoRefused': 'Who refused?',
    'spinAgain': 'Spin again',
  },
};

enum _Phase { spinA, spinB, choose, card, outcome }

class BottleGame extends StatefulWidget {
  const BottleGame({super.key});
  @override
  State<BottleGame> createState() => _BottleGameState();
}

class _BottleGameState extends State<BottleGame> with SingleTickerProviderStateMixin {
  static const id = 'bottle';
  final raw = <String, num>{};
  List<String>? dares;
  List<String>? questions;
  _Phase phase = _Phase.spinA;
  bool spinning = false;
  Player? a;
  Player? b;
  String? card;
  bool isDare = true;
  String outcomeText = '';
  Player? refuser;

  /// Ángulo actual de la botella (0 = apunta arriba, sentido horario).
  double angle = 0;
  double _from = 0;
  double _to = 0;
  int _lastSector = -1;
  late final AnimationController spin = AnimationController(vsync: this, duration: const Duration(milliseconds: 3500))
    ..addListener(_onTick);

  @override
  void initState() {
    super.initState();
    Content.load('bottle').then((d) {
      if (!mounted) return;
      setState(() {
        dares = (d['dares'] as List).map((e) => e.toString()).toList();
        questions = (d['questions'] as List).map((e) => e.toString()).toList();
      });
    });
  }

  @override
  void dispose() {
    spin.dispose();
    super.dispose();
  }

  List<Player> get players => sessionPlayers(context);

  double _sectorAngle(int n) => 2 * math.pi / n;

  void _onTick() {
    final t = Curves.decelerate.transform(spin.value);
    final n = players.length;
    setState(() => angle = _from + (_to - _from) * t);
    final sector = ((angle % (2 * math.pi)) / _sectorAngle(n) + 0.5).floor() % n;
    if (sector != _lastSector) {
      _lastSector = sector;
      Sfx.play('tick');
    }
  }

  Future<void> _spin() async {
    if (spinning) return;
    final ps = players;
    final n = ps.length;
    final exclude = phase == _Phase.spinB ? a : null;
    final candidates = [
      for (var i = 0; i < n; i++)
        if (ps[i].id != exclude?.id) i,
    ];
    final target = candidates[rng.nextInt(candidates.length)];
    final targetAngle = target * _sectorAngle(n);
    final current = angle % (2 * math.pi);
    var delta = targetAngle - current;
    if (delta < 0) delta += 2 * math.pi;
    final turns = 3 + rng.nextInt(3);
    _from = angle;
    _to = angle + turns * 2 * math.pi + delta;
    _lastSector = -1;
    spinning = true;
    setState(() {});
    await spin.forward(from: 0);
    if (!mounted) return;
    spinning = false;
    Sfx.vibrate();
    Sfx.play('go');
    setState(() {
      if (phase == _Phase.spinA) {
        a = ps[target];
        phase = _Phase.spinB;
      } else {
        b = ps[target];
        phase = _Phase.choose;
      }
    });
  }

  void _pick(String kind) {
    final dare = kind == 'random' ? rng.nextBool() : kind == 'dare';
    final list = dare ? dares! : questions!;
    final i = context.read<AppState>().draw(dare ? 'bottle:d' : 'bottle:q', list.length);
    Sfx.play('flip');
    setState(() {
      isDare = dare;
      card = list[i];
      phase = _Phase.card;
    });
  }

  Future<void> _refused() async {
    final options = [a!, b!];
    final sel = await pickPlayers(context, players: options, title: trg(_s, 'whoRefused'));
    if (sel == null || sel.isEmpty || !mounted) return;
    refuser = sel.first;
    outcomeText = penalize(raw, refuser!.id, 2);
    Sfx.play('wrong');
    setState(() => phase = _Phase.outcome);
  }

  void _nextRound() {
    setState(() {
      a = null;
      b = null;
      card = null;
      refuser = null;
      phase = _Phase.spinA;
    });
  }

  /// Texto de la carta con {A} y {B} resaltados.
  Widget _cardText() {
    final base = display(26);
    final spans = <TextSpan>[];
    final re = RegExp(r'\{A\}|\{B\}');
    var last = 0;
    for (final m in re.allMatches(card!)) {
      if (m.start > last) spans.add(TextSpan(text: card!.substring(last, m.start), style: base));
      final isA = m.group(0) == '{A}';
      spans.add(
        TextSpan(
          text: playerName(isA ? a! : b!),
          style: display(26, color: isA ? C.pink : C.cyan),
        ),
      );
      last = m.end;
    }
    if (last < card!.length) spans.add(TextSpan(text: card!.substring(last), style: base));
    return RichText(
      textAlign: TextAlign.center,
      text: TextSpan(children: spans),
    );
  }

  Widget _circle() {
    final ps = players;
    final n = ps.length;
    return LayoutBuilder(
      builder: (context, box) {
        final size = math.min(box.maxWidth, box.maxHeight);
        final avatar = (size / (n > 12 ? 8 : 6.5)).clamp(30.0, 70.0);
        final radius = size / 2 - avatar / 2 - 6;
        final center = Offset(box.maxWidth / 2, box.maxHeight / 2);
        return Stack(
          children: [
            for (var i = 0; i < n; i++)
              Builder(
                builder: (_) {
                  final th = i * _sectorAngle(n) - math.pi / 2;
                  final pos = center + Offset(math.cos(th), math.sin(th)) * radius;
                  final highlight = ps[i].id == a?.id
                      ? C.pink
                      : ps[i].id == b?.id
                      ? C.cyan
                      : null;
                  return Positioned(
                    left: pos.dx - avatar / 2,
                    top: pos.dy - avatar / 2,
                    child: AvatarImg(
                      ps[i].avatar,
                      size: avatar,
                      ring: highlight != null,
                      ringColor: highlight ?? C.yellow,
                    ),
                  );
                },
              ),
            Positioned(
              left: center.dx - size * 0.16,
              top: center.dy - size * 0.32,
              child: Transform.rotate(
                angle: angle,
                child: SizedBox(
                  width: size * 0.32,
                  height: size * 0.64,
                  child: const CustomPaint(painter: _BottlePainter()),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _pair() => Row(
    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
    children: [
      if (a != null)
        Column(
          children: [
            Text(
              trg(_s, 'does'),
              style: const TextStyle(color: C.pink, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            PlayerBadge(a!, size: 52, vertical: true),
          ],
        ),
      if (b != null) const Icon(Icons.arrow_forward_rounded, size: 32, color: C.muted),
      if (b != null)
        Column(
          children: [
            Text(
              trg(_s, 'receives'),
              style: const TextStyle(color: C.cyan, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            PlayerBadge(b!, size: 52, vertical: true),
          ],
        ),
    ],
  );

  Widget _bottomButtons() {
    switch (phase) {
      case _Phase.spinA:
      case _Phase.spinB:
        return SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: spinning ? null : _spin,
            icon: const Icon(Icons.refresh_rounded),
            label: Text(trg(_s, phase == _Phase.spinA ? 'spinA' : 'spinB')),
          ),
        );
      case _Phase.choose:
        return Column(
          children: [
            Text(trg(_s, 'choose'), style: display(20)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: FilledButton(onPressed: () => _pick('dare'), child: Text(trg(_s, 'dare'))),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: C.cyan, foregroundColor: Colors.black),
                    onPressed: () => _pick('question'),
                    child: Text(trg(_s, 'question')),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(onPressed: () => _pick('random'), child: Text(trg(_s, 'random'))),
                ),
              ],
            ),
          ],
        );
      case _Phase.card:
        return Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _refused,
                icon: const Icon(Icons.block_rounded),
                label: Text(trg(_s, 'refused')),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: C.green, foregroundColor: Colors.black),
                onPressed: _nextRound,
                icon: const Icon(Icons.check_rounded),
                label: Text(trg(_s, 'done')),
              ),
            ),
          ],
        );
      case _Phase.outcome:
        return SizedBox(
          width: double.infinity,
          child: FilledButton(onPressed: _nextRound, child: Text(trg(_s, 'spinAgain'))),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (dares == null) return GameShell(gameId: id, raw: raw, body: const LoadingView());
    final showCard = phase == _Phase.card || phase == _Phase.outcome;
    return GameShell(
      gameId: id,
      raw: raw,
      canFinish: !spinning,
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            if (!showCard) Expanded(child: _circle()),
            if (showCard)
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        _pair(),
                        const SizedBox(height: 16),
                        Card(
                          color: isDare ? C.pink.withValues(alpha: 0.15) : C.cyan.withValues(alpha: 0.15),
                          child: Padding(
                            padding: const EdgeInsets.all(22),
                            child: Column(
                              children: [
                                Text(
                                  trg(_s, isDare ? 'dare' : 'question'),
                                  style: display(18, color: isDare ? C.pink : C.cyan),
                                ),
                                const SizedBox(height: 10),
                                _cardText(),
                              ],
                            ),
                          ),
                        ),
                        if (phase == _Phase.outcome && refuser != null) ...[
                          const SizedBox(height: 14),
                          PlayerBadge(refuser!, size: 44),
                          const SizedBox(height: 8),
                          Pill(outcomeText, color: C.yellow),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            if (!showCard && (a != null || b != null)) ...[const SizedBox(height: 8), _pair()],
            const SizedBox(height: 12),
            _bottomButtons(),
          ],
        ),
      ),
    );
  }
}

/// Botella verde dibujada a mano, con el cuello hacia arriba (hacia donde apunta).
class _BottlePainter extends CustomPainter {
  const _BottlePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final glass = Paint()..color = const Color(0xFF2E9E5B);
    final dark = Paint()..color = const Color(0xFF1E6B3D);
    final shine = Paint()..color = Colors.white.withValues(alpha: 0.35);
    final cap = Paint()..color = C.yellow;

    // Cuerpo
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.12, h * 0.42, w * 0.76, h * 0.56),
      Radius.circular(w * 0.22),
    );
    // Hombros
    final shoulders = Path()
      ..moveTo(w * 0.12, h * 0.52)
      ..quadraticBezierTo(w * 0.14, h * 0.32, w * 0.38, h * 0.26)
      ..lineTo(w * 0.62, h * 0.26)
      ..quadraticBezierTo(w * 0.86, h * 0.32, w * 0.88, h * 0.52)
      ..close();
    // Cuello
    final neck = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.38, h * 0.06, w * 0.24, h * 0.24),
      Radius.circular(w * 0.06),
    );
    canvas.drawRRect(body, glass);
    canvas.drawPath(shoulders, glass);
    canvas.drawRRect(neck, dark);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.35, h * 0.0, w * 0.30, h * 0.08), Radius.circular(w * 0.05)),
      cap,
    );
    // Etiqueta
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.18, h * 0.58, w * 0.64, h * 0.2), Radius.circular(w * 0.05)),
      Paint()..color = const Color(0xFFF5F0FF),
    );
    canvas.drawRect(Rect.fromLTWH(w * 0.18, h * 0.66, w * 0.64, h * 0.04), Paint()..color = C.pink);
    // Brillo
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.22, h * 0.36, w * 0.08, h * 0.2), Radius.circular(w * 0.04)),
      shine,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
