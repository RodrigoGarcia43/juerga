import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'common.dart';

const Strings _s = {
  'es': {
    'limit': 'Límite de preguntas',
    'start': 'Empezar',
    'putOnForehead': 'Ponte el móvil en la frente',
    'noPeek': 'Sin mirar. La pantalla, hacia los demás.',
    'ready': 'Ya lo tengo en la frente',
    'tapToCount': 'Toquen para contar cada pregunta',
    'guessed': '¡Lo adivinó!',
    'giveUp': 'Se rinde',
    'questions': 'Preguntas',
    'was': 'Era',
    'guessedIn': 'Lo adivinó en {n} preguntas',
    'gaveUp': 'Se rindió',
    'limitReached': 'Llegó al límite',
    'nextPlayer': 'Siguiente jugador',
    'pickCats': 'Elige al menos una categoría',
    'points': '+{n} pts',
  },
  'en': {
    'limit': 'Question limit',
    'start': 'Start',
    'putOnForehead': 'Put the phone on your forehead',
    'noPeek': 'No peeking. Screen facing the others.',
    'ready': 'It\'s on my forehead',
    'tapToCount': 'Tap to count each question',
    'guessed': 'Got it!',
    'giveUp': 'Gives up',
    'questions': 'Questions',
    'was': 'It was',
    'guessedIn': 'Guessed it in {n} questions',
    'gaveUp': 'Gave up',
    'limitReached': 'Hit the limit',
    'nextPlayer': 'Next player',
    'pickCats': 'Pick at least one category',
    'points': '+{n} pts',
  },
};

enum _P { config, intro, playing, result }

class WhoAmIGame extends StatefulWidget {
  const WhoAmIGame({super.key});
  @override
  State<WhoAmIGame> createState() => _WhoAmIGameState();
}

class _WhoAmIGameState extends State<WhoAmIGame> {
  static const id = 'who_am_i';
  final raw = <String, num>{};
  List<Category>? cats;
  Set<String> selected = {};
  int limit = 20; // 0 = sin límite
  _P phase = _P.config;
  int turn = 0;
  String word = '';
  Category? cat;
  int questions = 0;
  bool guessed = false;
  bool hitLimit = false;
  String outcome = '';
  late AppState _state;

  int get effLimit => limit == 0 ? 25 : limit;

  @override
  void initState() {
    super.initState();
    _state = context.read<AppState>();
    final cfg = _state.configFor(id);
    limit = (cfg['limit'] as int?) ?? 20;
    Content.categories(id).then((c) {
      if (!mounted) return;
      final saved = (cfg['cats'] as List?)?.map((e) => e.toString()).toSet();
      setState(() {
        cats = c;
        selected = (saved == null || saved.isEmpty) ? c.map((e) => e.id).toSet() : saved.where((x) => c.any((k) => k.id == x)).toSet();
        if (selected.isEmpty) selected = c.map((e) => e.id).toSet();
      });
    });
  }

  @override
  void dispose() {
    _portrait();
    super.dispose();
  }

  void _landscape() {
    SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  void _portrait() {
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  void _saveCfg() => _state.saveConfig(id, {'limit': limit, 'cats': selected.toList()});

  Player get _player {
    final ps = sessionPlayers(context);
    return ps[turn % ps.length];
  }

  void _start() {
    if (selected.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(trg(_s, 'pickCats'))));
      return;
    }
    _saveCfg();
    setState(() => phase = _P.intro);
  }

  void _beginTurn() {
    final lengths = {for (final c in cats!.where((c) => selected.contains(c.id))) c.id: c.words.length};
    final (cid, idx) = _state.drawFromCategories(id, lengths);
    cat = cats!.firstWhere((c) => c.id == cid);
    word = cat!.words[idx];
    questions = 0;
    guessed = false;
    hitLimit = false;
    _landscape();
    Sfx.play('go');
    setState(() => phase = _P.playing);
  }

  void _ask() {
    if (phase != _P.playing) return;
    setState(() => questions++);
    Sfx.play('tick');
    Sfx.vibrate();
    if (limit != 0 && questions >= limit) {
      hitLimit = true;
      Sfx.play('buzzer');
      _finish(false);
    }
  }

  void _undo() {
    if (questions > 0) setState(() => questions--);
  }

  void _finish(bool ok) {
    final p = _player;
    guessed = ok;
    if (ok) {
      final pts = (effLimit + 1 - questions).clamp(1, 1000);
      award(raw, p.id, pts);
      outcome = trg(_s, 'points', {'n': pts});
      Sfx.play('correct');
    } else {
      outcome = penalize(raw, p.id);
      if (!hitLimit) Sfx.play('wrong');
    }
    _portrait();
    setState(() => phase = _P.result);
  }

  void _next() {
    turn++;
    setState(() => phase = _P.intro);
  }

  Widget _config() => ListView(padding: const EdgeInsets.all(20), children: [
        CategoryPicker(
          categories: [for (final c in cats!) (id: c.id, name: c.name, icon: c.icon)],
          selected: selected,
          onChanged: (v) => setState(() => selected = v),
        ),
        const SizedBox(height: 12),
        ChoiceRow<int>(
          label: trg(_s, 'limit'),
          options: const [10, 15, 20, 0],
          value: limit,
          labelOf: (v) => v == 0 ? tr('noLimit') : '$v',
          onChanged: (v) => setState(() => limit = v),
        ),
        const SizedBox(height: 24),
        FilledButton(onPressed: _start, child: Text(trg(_s, 'start'))),
      ]);

  Widget _intro() {
    final p = _player;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(children: [
        const Spacer(),
        Text(tr('turnOf'), style: display(22, color: C.muted)),
        const SizedBox(height: 10),
        PlayerBadge(p, size: 110, vertical: true),
        const SizedBox(height: 24),
        const Text('🤔', style: TextStyle(fontSize: 64)),
        Text(trg(_s, 'putOnForehead'), style: display(26), textAlign: TextAlign.center),
        const SizedBox(height: 6),
        Text(trg(_s, 'noPeek'), style: const TextStyle(color: C.muted), textAlign: TextAlign.center),
        const Spacer(),
        SizedBox(width: double.infinity, child: FilledButton(onPressed: _beginTurn, child: Text(trg(_s, 'ready')))),
      ]),
    );
  }

  Widget _playing() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _ask,
      child: Container(
        color: C.bg,
        child: Stack(children: [
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 80),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(word, style: display(72, color: C.yellow), textAlign: TextAlign.center),
                ),
                const SizedBox(height: 12),
                Text('${cat!.icon} ${cat!.name}', style: display(28, color: C.cyan)),
                const SizedBox(height: 10),
                Text(trg(_s, 'tapToCount'), style: const TextStyle(color: C.muted)),
              ]),
            ),
          ),
          Positioned(
            top: 12,
            right: 20,
            child: Column(children: [
              Text(trg(_s, 'questions'), style: const TextStyle(color: C.muted)),
              Text(limit == 0 ? '$questions' : '$questions/$limit', style: display(52, color: C.pink)),
              TextButton(onPressed: _undo, child: const Text('−1')),
            ]),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 12,
            child: Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                    onPressed: () => _finish(false), icon: const Icon(Icons.flag), label: Text(trg(_s, 'giveUp'))),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: C.green, foregroundColor: Colors.black),
                    onPressed: () => _finish(true),
                    icon: const Icon(Icons.check),
                    label: Text(trg(_s, 'guessed'))),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _result() {
    final p = _player;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(children: [
        const Spacer(),
        PlayerBadge(p, size: 80, vertical: true),
        const SizedBox(height: 16),
        Text(trg(_s, 'was'), style: display(20, color: C.muted)),
        Text(word, style: display(40, color: C.yellow), textAlign: TextAlign.center),
        Text('${cat!.icon} ${cat!.name}', style: const TextStyle(color: C.cyan)),
        const SizedBox(height: 20),
        Text(
            guessed
                ? trg(_s, 'guessedIn', {'n': questions})
                : trg(_s, hitLimit ? 'limitReached' : 'gaveUp'),
            style: display(24)),
        const SizedBox(height: 10),
        Pill(outcome, color: guessed ? C.green : C.yellow),
        const Spacer(),
        SizedBox(width: double.infinity, child: FilledButton(onPressed: _next, child: Text(trg(_s, 'nextPlayer')))),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (cats == null) return GameShell(gameId: id, raw: raw, body: const LoadingView());
    if (phase == _P.playing) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _finish(false);
        },
        child: Scaffold(body: _playing()),
      );
    }
    return GameShell(
      gameId: id,
      raw: raw,
      body: switch (phase) {
        _P.config => _config(),
        _P.intro => _intro(),
        _P.result => _result(),
        _P.playing => const SizedBox(),
      },
    );
  }
}
