import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'common.dart';

const Strings _s = {
  'es': {
    'duel': 'Duelo',
    'duelDesc': 'Dos jugadores, el primero en tocar cuando se ponga verde',
    'stop10': 'Para en 10 s',
    'stop10Desc': 'El cronómetro se esconde; páralo en 10,00',
    'taps': 'Toque rápido',
    'tapsDesc': 'Toca todo lo que puedas en 5 segundos',
    'choosePlayers': 'Elegir jugadores',
    'randomPlayers': 'Al azar',
    'bestOf': 'Al mejor de',
    'wait': 'Espera…',
    'tap': '¡TOCA!',
    'falseStart': '¡Salida en falso!',
    'winsRound': 'gana la ronda',
    'winsMatch': '¡gana el duelo!',
    'pick2': 'Elige 2 jugadores',
    'start': 'Empezar',
    'tapToStop': 'Toca para parar',
    'hiddenTime': '¿?',
    'yourTime': 'Tu tiempo',
    'off': 'Te desviaste',
    'tapHere': '¡TOCA!',
    'taps_n': '{n} toques',
    'nextPlayer': 'Siguiente jugador',
    'seeResults': 'Ver resultados',
    'backToMenu': 'Volver al menú',
    'rematch': 'Revancha',
  },
  'en': {
    'duel': 'Duel',
    'duelDesc': 'Two players, first to tap when it turns green',
    'stop10': 'Stop at 10 s',
    'stop10Desc': 'The timer hides; stop it at 10.00',
    'taps': 'Tap frenzy',
    'tapsDesc': 'Tap as much as you can in 5 seconds',
    'choosePlayers': 'Pick players',
    'randomPlayers': 'Random',
    'bestOf': 'Best of',
    'wait': 'Wait…',
    'tap': 'TAP!',
    'falseStart': 'False start!',
    'winsRound': 'wins the round',
    'winsMatch': 'wins the duel!',
    'pick2': 'Pick 2 players',
    'start': 'Start',
    'tapToStop': 'Tap to stop',
    'hiddenTime': '??',
    'yourTime': 'Your time',
    'off': 'Off by',
    'tapHere': 'TAP!',
    'taps_n': '{n} taps',
    'nextPlayer': 'Next player',
    'seeResults': 'See results',
    'backToMenu': 'Back to menu',
    'rematch': 'Rematch',
  },
};

enum _Mode { menu, duel, stop10, taps }

class ReflexesGame extends StatefulWidget {
  const ReflexesGame({super.key});
  @override
  State<ReflexesGame> createState() => _ReflexesGameState();
}

class _ReflexesGameState extends State<ReflexesGame> {
  static const id = 'reflexes';
  final raw = <String, num>{};
  _Mode mode = _Mode.menu;
  int bestOf = 3;
  List<Player> duelists = [];

  @override
  void initState() {
    super.initState();
    bestOf = context.read<AppState>().configFor(id)['bestOf'] ?? 3;
  }

  Future<void> _startDuel({required bool random}) async {
    final players = sessionPlayers(context);
    List<Player>? sel;
    if (random) {
      sel = ([...players]..shuffle(rng)).take(2).toList();
    } else {
      sel = await pickPlayers(context,
          players: players, title: trg(_s, 'pick2'), multi: true, maxSelected: 2);
      if (sel == null || sel.length != 2) return;
    }
    if (!mounted) return;
    setState(() {
      duelists = sel!;
      mode = _Mode.duel;
    });
  }

  void _menu() => setState(() => mode = _Mode.menu);

  @override
  Widget build(BuildContext context) {
    return GameShell(
      gameId: id,
      raw: raw,
      body: switch (mode) {
        _Mode.menu => ListView(padding: const EdgeInsets.all(16), children: [
            _menuCard('🤠', trg(_s, 'duel'), trg(_s, 'duelDesc'), [
              ChoiceRow<int>(
                label: trg(_s, 'bestOf'),
                options: const [1, 3, 5],
                value: bestOf,
                labelOf: (v) => '$v',
                onChanged: (v) {
                  setState(() => bestOf = v);
                  context.read<AppState>().saveConfig(id, {'bestOf': v});
                },
              ),
              Row(children: [
                Expanded(
                    child: OutlinedButton(
                        onPressed: () => _startDuel(random: true), child: Text(trg(_s, 'randomPlayers')))),
                const SizedBox(width: 10),
                Expanded(
                    child: FilledButton(
                        onPressed: () => _startDuel(random: false), child: Text(trg(_s, 'choosePlayers')))),
              ]),
            ]),
            _menuCard('⏱️', trg(_s, 'stop10'), trg(_s, 'stop10Desc'), [
              FilledButton(onPressed: () => setState(() => mode = _Mode.stop10), child: Text(tr('play'))),
            ]),
            _menuCard('👆', trg(_s, 'taps'), trg(_s, 'tapsDesc'), [
              FilledButton(onPressed: () => setState(() => mode = _Mode.taps), child: Text(tr('play'))),
            ]),
          ]),
        _Mode.duel => _Duel(
            key: ValueKey(duelists.map((p) => p.id).join()),
            a: duelists[0],
            b: duelists[1],
            bestOf: bestOf,
            raw: raw,
            onExit: _menu,
          ),
        _Mode.stop10 => _Solo(key: const ValueKey('stop10'), stop10: true, raw: raw, onExit: _menu),
        _Mode.taps => _Solo(key: const ValueKey('taps'), stop10: false, raw: raw, onExit: _menu),
      },
    );
  }

  Widget _menuCard(String emoji, String title, String desc, List<Widget> children) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Text(emoji, style: const TextStyle(fontSize: 36)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: display(24)),
                  Text(desc, style: const TextStyle(color: C.muted)),
                ]),
              ),
            ]),
            const SizedBox(height: 10),
            ...children,
          ]),
        ),
      );
}

// ---------------------------------------------------------------------------
// Duelo
// ---------------------------------------------------------------------------

enum _DuelState { waiting, go, roundOver, matchOver }

class _Duel extends StatefulWidget {
  final Player a; // abajo
  final Player b; // arriba (rotado)
  final int bestOf;
  final Map<String, num> raw;
  final VoidCallback onExit;
  const _Duel(
      {super.key, required this.a, required this.b, required this.bestOf, required this.raw, required this.onExit});
  @override
  State<_Duel> createState() => _DuelStateW();
}

class _DuelStateW extends State<_Duel> {
  int winsA = 0, winsB = 0;
  _DuelState st = _DuelState.waiting;
  Timer? _timer;
  Player? roundWinner;
  bool falseStart = false;
  String penaltyMsg = '';

  int get needed => widget.bestOf ~/ 2 + 1;

  @override
  void initState() {
    super.initState();
    _arm();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _arm() {
    _timer?.cancel();
    st = _DuelState.waiting;
    roundWinner = null;
    falseStart = false;
    _timer = Timer(Duration(milliseconds: 2000 + rng.nextInt(4000)), () {
      if (!mounted) return;
      Sfx.play('go');
      setState(() => st = _DuelState.go);
    });
  }

  void _tap(Player who) {
    if (st == _DuelState.waiting) {
      _timer?.cancel();
      falseStart = true;
      _roundWon(who.id == widget.a.id ? widget.b : widget.a);
    } else if (st == _DuelState.go) {
      falseStart = false;
      _roundWon(who);
    }
  }

  void _roundWon(Player w) {
    roundWinner = w;
    if (w.id == widget.a.id) {
      winsA++;
    } else {
      winsB++;
    }
    Sfx.vibrate();
    if (winsA >= needed || winsB >= needed) {
      final winner = winsA >= needed ? widget.a : widget.b;
      final loser = winner.id == widget.a.id ? widget.b : widget.a;
      award(widget.raw, winner.id);
      penaltyMsg = penalize(widget.raw, loser.id);
      Sfx.play('win');
      setState(() => st = _DuelState.matchOver);
    } else {
      Sfx.play(falseStart ? 'wrong' : 'correct');
      setState(() => st = _DuelState.roundOver);
      _timer = Timer(const Duration(milliseconds: 1600), () {
        if (mounted) setState(_arm);
      });
    }
  }

  Widget _half(Player p, int wins) {
    final color = switch (st) {
      _DuelState.waiting => C.red,
      _DuelState.go => C.green,
      _ => C.surface,
    };
    String msg;
    switch (st) {
      case _DuelState.waiting:
        msg = trg(_s, 'wait');
      case _DuelState.go:
        msg = trg(_s, 'tap');
      case _DuelState.roundOver:
        msg = roundWinner?.id == p.id
            ? '🏆 ${trg(_s, 'winsRound')}'
            : (falseStart ? trg(_s, 'falseStart') : '😵');
      case _DuelState.matchOver:
        msg = roundWinner?.id == p.id ? '👑 ${trg(_s, 'winsMatch')}' : penaltyMsg;
    }
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (_) => _tap(p),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        color: color,
        width: double.infinity,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          PlayerBadge(p, size: 56, style: display(26, color: Colors.white)),
          const SizedBox(height: 8),
          Text('${'●' * wins}${'○' * (needed - wins)}', style: display(26, color: Colors.white)),
          const SizedBox(height: 8),
          Text(msg, style: display(34, color: Colors.white), textAlign: TextAlign.center),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Expanded(child: RotatedBox(quarterTurns: 2, child: _half(widget.b, winsB))),
      Container(height: 4, color: C.bg),
      Expanded(child: _half(widget.a, winsA)),
      if (st == _DuelState.matchOver)
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Expanded(child: OutlinedButton(onPressed: widget.onExit, child: Text(trg(_s, 'backToMenu')))),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: () => setState(() {
                  winsA = 0;
                  winsB = 0;
                  _arm();
                }),
                child: Text(trg(_s, 'rematch')),
              ),
            ),
          ]),
        ),
    ]);
  }
}

// ---------------------------------------------------------------------------
// Para en 10 s / Toque rápido: todos por turnos, luego reparto 2/1/castigo
// ---------------------------------------------------------------------------

enum _SoloPhase { pass, ready, countdown, running, done, results }

class _Solo extends StatefulWidget {
  final bool stop10;
  final Map<String, num> raw;
  final VoidCallback onExit;
  const _Solo({super.key, required this.stop10, required this.raw, required this.onExit});
  @override
  State<_Solo> createState() => _SoloState();
}

class _SoloState extends State<_Solo> {
  late final List<Player> order = [...sessionPlayers(context)]..shuffle(rng);
  int turn = 0;
  _SoloPhase phase = _SoloPhase.pass;
  final results = <String, double>{};
  final sw = Stopwatch();
  Timer? _ui;
  int countdown = 3;
  int taps = 0;
  final outcomes = <String, String>{};

  @override
  void dispose() {
    _ui?.cancel();
    super.dispose();
  }

  Player get current => order[turn];

  void _start() {
    if (widget.stop10) {
      sw
        ..reset()
        ..start();
      Sfx.play('go');
      _ui = Timer.periodic(const Duration(milliseconds: 30), (_) {
        if (mounted) setState(() {});
      });
      setState(() => phase = _SoloPhase.running);
    } else {
      countdown = 3;
      setState(() => phase = _SoloPhase.countdown);
      Sfx.play('tick');
      _ui = Timer.periodic(const Duration(milliseconds: 700), (t) {
        if (!mounted) return;
        if (countdown <= 1) {
          t.cancel();
          taps = 0;
          sw
            ..reset()
            ..start();
          Sfx.play('go');
          setState(() => phase = _SoloPhase.running);
          _ui = Timer.periodic(const Duration(milliseconds: 50), (t2) {
            if (!mounted) return;
            if (sw.elapsedMilliseconds >= 5000) {
              t2.cancel();
              sw.stop();
              Sfx.play('buzzer');
              results[current.id] = taps.toDouble();
              setState(() => phase = _SoloPhase.done);
            } else {
              setState(() {});
            }
          });
        } else {
          Sfx.play('tick');
          setState(() => countdown--);
        }
      });
    }
  }

  void _stopTimer() {
    if (phase != _SoloPhase.running || !widget.stop10) return;
    sw.stop();
    _ui?.cancel();
    final t = sw.elapsedMilliseconds / 1000.0;
    results[current.id] = (t - 10).abs();
    Sfx.play('buzzer');
    Sfx.vibrate();
    setState(() => phase = _SoloPhase.done);
  }

  void _nextTurn() {
    if (turn + 1 >= order.length) {
      _score();
      setState(() => phase = _SoloPhase.results);
    } else {
      setState(() {
        turn++;
        phase = _SoloPhase.pass;
      });
    }
  }

  List<Player> get _ranked {
    final list = [...order];
    list.sort((a, b) => widget.stop10
        ? results[a.id]!.compareTo(results[b.id]!)
        : results[b.id]!.compareTo(results[a.id]!));
    return list;
  }

  void _score() {
    final r = _ranked;
    if (r.length < 2) return;
    award(widget.raw, r[0].id, 2);
    outcomes[r[0].id] = '+2';
    if (r.length >= 3) {
      award(widget.raw, r[1].id, 1);
      outcomes[r[1].id] = '+1';
    }
    outcomes[r.last.id] = penalize(widget.raw, r.last.id);
    Sfx.play('win');
  }

  String _fmtResult(Player p) {
    final v = results[p.id]!;
    return widget.stop10 ? '${v.toStringAsFixed(2)} s' : trg(_s, 'taps_n', {'n': v.toInt()});
  }

  @override
  Widget build(BuildContext context) {
    switch (phase) {
      case _SoloPhase.pass:
        return PassPhone(player: current, onReady: () => setState(() => phase = _SoloPhase.ready));
      case _SoloPhase.ready:
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(children: [
            const Spacer(),
            PlayerBadge(current, size: 100, vertical: true),
            const SizedBox(height: 16),
            Text(widget.stop10 ? trg(_s, 'stop10Desc') : trg(_s, 'tapsDesc'),
                style: display(22, color: C.muted), textAlign: TextAlign.center),
            const Spacer(),
            SizedBox(width: double.infinity, child: FilledButton(onPressed: _start, child: Text(trg(_s, 'start')))),
          ]),
        );
      case _SoloPhase.countdown:
        return Center(child: Text('$countdown', style: display(150, color: C.yellow)));
      case _SoloPhase.running:
        if (widget.stop10) {
          final t = sw.elapsedMilliseconds / 1000.0;
          return Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (_) => _stopTimer(),
            child: SizedBox.expand(
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(t < 3 ? t.toStringAsFixed(2) : trg(_s, 'hiddenTime'), style: display(110, color: C.cyan)),
                const SizedBox(height: 20),
                Text(trg(_s, 'tapToStop'), style: display(26, color: C.muted)),
              ]),
            ),
          );
        }
        final left = ((5000 - sw.elapsedMilliseconds) / 1000).clamp(0, 5).toStringAsFixed(1);
        return Column(children: [
          const SizedBox(height: 12),
          Text(left, style: display(40, color: C.yellow)),
          Text('$taps', style: display(80)),
          Expanded(
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: (_) {
                if (phase == _SoloPhase.running) setState(() => taps++);
              },
              child: Container(
                margin: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: C.pink, borderRadius: BorderRadius.circular(40)),
                alignment: Alignment.center,
                child: Text(trg(_s, 'tapHere'), style: display(64, color: Colors.white)),
              ),
            ),
          ),
        ]);
      case _SoloPhase.done:
        final elapsed = sw.elapsedMilliseconds / 1000.0;
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(children: [
            const Spacer(),
            PlayerBadge(current, size: 80, vertical: true),
            const SizedBox(height: 16),
            if (widget.stop10) ...[
              Text(trg(_s, 'yourTime'), style: display(20, color: C.muted)),
              Text('${elapsed.toStringAsFixed(2)} s', style: display(72, color: C.cyan)),
              Text('${trg(_s, 'off')} ${_fmtResult(current)}', style: display(22, color: C.muted)),
            ] else
              Text(_fmtResult(current), style: display(64, color: C.cyan)),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _nextTurn,
                child: Text(turn + 1 >= order.length ? trg(_s, 'seeResults') : trg(_s, 'nextPlayer')),
              ),
            ),
          ]),
        );
      case _SoloPhase.results:
        final r = _ranked;
        return Column(children: [
          Expanded(
            child: ListView(padding: const EdgeInsets.all(16), children: [
              for (var i = 0; i < r.length; i++)
                Card(
                  child: ListTile(
                    leading: Row(mainAxisSize: MainAxisSize.min, children: [
                      SizedBox(width: 26, child: Text('${i + 1}', style: display(20, color: C.muted))),
                      AvatarImg(r[i].avatar, size: 40),
                    ]),
                    title: Text(playerName(r[i])),
                    subtitle: Text(_fmtResult(r[i])),
                    trailing: outcomes[r[i].id] == null
                        ? null
                        : Text(outcomes[r[i].id]!,
                            style: TextStyle(
                                color: outcomes[r[i].id]!.startsWith('+') ? C.green : C.yellow,
                                fontWeight: FontWeight.bold)),
                  ),
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
                width: double.infinity,
                child: FilledButton(onPressed: widget.onExit, child: Text(trg(_s, 'backToMenu')))),
          ),
        ]);
    }
  }
}
