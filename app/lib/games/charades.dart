import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:sensors_plus/sensors_plus.dart';

import 'common.dart';
import 'word_turn.dart';

const Strings _s = {
  'es': {
    'forehead': 'Ponte el móvil en la frente',
    'foreheadHint': 'En horizontal, con la pantalla hacia los demás. Empieza solo (o toca).',
    'correct': '¡Correcto!',
    'pass': '¡Paso!',
    'hintUp': '⬆ acierto · ⬇ pasar',
    'hintDown': '⬇ acierto · ⬆ pasar',
  },
  'en': {
    'forehead': 'Put the phone on your forehead',
    'foreheadHint': 'Landscape, screen facing the others. Starts by itself (or tap).',
    'correct': 'Correct!',
    'pass': 'Pass!',
    'hintUp': '⬆ correct · ⬇ pass',
    'hintDown': '⬇ correct · ⬆ pass',
  },
};

/// Charadas tipo "en la frente". Motor de turnos en word_turn.dart.
class CharadesGame extends StatelessWidget {
  const CharadesGame({super.key});

  @override
  Widget build(BuildContext context) => WordTurnGame(
        gameId: 'charades',
        contentFile: 'charades',
        hasCategories: true,
        needsGuesser: false,
        hasForbidden: false,
        privateTurn: false,
        turnBuilder: (a) => CharadesTurn(args: a),
      );
}

enum _Stage { waiting, countdown, playing, over }

class CharadesTurn extends StatefulWidget {
  final TurnArgs args;
  const CharadesTurn({super.key, required this.args});
  @override
  State<CharadesTurn> createState() => _CharadesTurnState();
}

class _CharadesTurnState extends State<CharadesTurn> {
  final entries = <TurnEntry>[];
  _Stage stage = _Stage.waiting;
  late WordItem current;
  late int remaining = widget.args.seconds;
  int countdown = 3;
  bool needNeutral = true;
  bool flashing = false;
  bool? flashCorrect;
  DateTime? _neutralSince;
  Timer? _timer;
  StreamSubscription<AccelerometerEvent>? _sub;
  late final bool invert;

  @override
  void initState() {
    super.initState();
    invert = context.read<AppState>().invertTilt;
    SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    current = widget.args.draw();
    _sub = accelerometerEventStream(samplingPeriod: SensorInterval.gameInterval).listen(_onAccel);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _sub?.cancel();
    _restore();
    super.dispose();
  }

  void _restore() {
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  void _onAccel(AccelerometerEvent e) {
    if (!mounted) return;
    final z = e.z;
    if (stage == _Stage.waiting) {
      // Arranca solo cuando el móvil lleva medio segundo en vertical.
      if (z.abs() < 3) {
        _neutralSince ??= DateTime.now();
        if (DateTime.now().difference(_neutralSince!) > const Duration(milliseconds: 600)) _startCountdown();
      } else {
        _neutralSince = null;
      }
      return;
    }
    if (stage != _Stage.playing || flashing) return;
    if (needNeutral) {
      if (z.abs() < 3) needNeutral = false;
      return;
    }
    if (z > 6.5) {
      _answer(!invert); // pantalla hacia el techo
    } else if (z < -6.5) {
      _answer(invert); // pantalla hacia el suelo
    }
  }

  void _startCountdown() {
    if (stage != _Stage.waiting) return;
    setState(() {
      stage = _Stage.countdown;
      countdown = 3;
    });
    Sfx.play('tick');
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (stage == _Stage.countdown) {
        if (countdown <= 1) {
          Sfx.play('go');
          Sfx.vibrate();
          setState(() {
            stage = _Stage.playing;
            needNeutral = true;
          });
        } else {
          Sfx.play('tick');
          setState(() => countdown--);
        }
        return;
      }
      if (stage != _Stage.playing) return;
      setState(() => remaining--);
      if (remaining <= 5 && remaining > 0) Sfx.play('tick');
      if (remaining <= 0) _timeUp();
    });
  }

  void _answer(bool correct) {
    if (stage != _Stage.playing || flashing) return;
    entries.add(TurnEntry(current, correct ? EntryStatus.correct : EntryStatus.passed));
    Sfx.play(correct ? 'correct' : 'wrong');
    Sfx.vibrate(heavy: !correct);
    setState(() {
      flashing = true;
      flashCorrect = correct;
      needNeutral = true;
    });
    Future.delayed(const Duration(milliseconds: 700), () {
      if (!mounted || stage != _Stage.playing) return;
      setState(() {
        flashing = false;
        current = widget.args.draw();
      });
    });
  }

  void _timeUp() {
    stage = _Stage.over;
    _timer?.cancel();
    Sfx.play('buzzer');
    Sfx.vibrate(heavy: true);
    setState(() {});
    Future.delayed(const Duration(milliseconds: 1300), _close);
  }

  void _close() {
    if (!mounted) return;
    _timer?.cancel();
    _sub?.cancel();
    _restore();
    Navigator.of(context).pop(entries);
  }

  void _endEarly() {
    if (stage == _Stage.over) return;
    stage = _Stage.over;
    _close();
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.args;
    final bg = flashing ? (flashCorrect! ? const Color(0xFF0F7A3A) : const Color(0xFF8A1C1C)) : C.bg;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _endEarly();
      },
      child: Scaffold(
        backgroundColor: bg,
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (d) {
            if (stage == _Stage.waiting) {
              _startCountdown();
              return;
            }
            final w = MediaQuery.of(context).size.width;
            _answer(d.localPosition.dx > w / 2);
          },
          child: Stack(children: [
            Positioned.fill(child: Center(child: _center())),
            if (stage == _Stage.playing || stage == _Stage.countdown)
              Positioned(
                top: 12,
                left: 16,
                child: Row(children: [
                  AvatarImg(a.actor.avatar, size: 36, ring: true, ringColor: a.color),
                  const SizedBox(width: 8),
                  Text(a.teamLabel ?? playerName(a.actor), style: display(18, color: a.color)),
                ]),
              ),
            if (stage == _Stage.playing)
              Positioned(
                top: 6,
                right: 16,
                child: Text('$remaining', style: display(44, color: remaining <= 10 ? C.red : C.text)),
              ),
            if (stage == _Stage.playing && !flashing)
              Positioned(
                bottom: 10,
                left: 0,
                right: 0,
                child: Text(trg(_s, invert ? 'hintDown' : 'hintUp'),
                    textAlign: TextAlign.center, style: const TextStyle(color: C.muted)),
              ),
            Positioned(
              bottom: 4,
              right: 4,
              child: IconButton(onPressed: _endEarly, icon: const Icon(Icons.close_rounded, color: C.muted)),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _center() {
    switch (stage) {
      case _Stage.waiting:
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('🤳', style: TextStyle(fontSize: 64)),
            Text(trg(_s, 'forehead'), style: display(40), textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(trg(_s, 'foreheadHint'), style: const TextStyle(color: C.muted), textAlign: TextAlign.center),
          ]),
        );
      case _Stage.countdown:
        return Text('$countdown', style: display(140, color: C.yellow));
      case _Stage.over:
        return Column(mainAxisSize: MainAxisSize.min, children: [
          Text(tr('timeUp'), style: display(70, color: C.orange)),
          Text(trg(_s, 'correct').replaceAll('!', '').replaceAll('¡', '') +
              ': ${entries.where((e) => e.status == EntryStatus.correct).length}',
              style: display(30)),
        ]);
      case _Stage.playing:
        if (flashing) {
          return Text(trg(_s, flashCorrect! ? 'correct' : 'pass'), style: display(80));
        }
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (current.category != null)
              Text(current.category!, style: display(20, color: C.muted)),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(current.text, style: display(76), textAlign: TextAlign.center, maxLines: 2),
            ),
          ]),
        );
    }
  }
}
