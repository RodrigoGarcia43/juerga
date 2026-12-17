import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'common.dart';

const Strings _s = {
  'es': {
    'impostorCount': 'Número de impostores',
    'hint': 'Pista para el impostor',
    'hintDesc': 'El impostor ve la categoría',
    'debate': 'Tiempo de debate',
    'startRound': 'Repartir palabras',
    'secretWord': 'La palabra secreta es',
    'youAreImpostor': 'ERES EL IMPOSTOR',
    'impostorHint': 'Categoría: {cat}',
    'noHint': 'Sin pista. Suerte.',
    'starts': 'Empieza',
    'oneWord': 'Por turnos, una palabra cada uno. Sin delatarla.',
    'vote': 'Votar impostores',
    'voteTitle': '¿Quién es el impostor?',
    'guessed': '¿{name} adivinó la palabra?',
    'impostorsWere': 'Los impostores eran',
    'caught': '¡PILLADO!',
    'escaped': 'Se escapó',
    'wordWas': 'La palabra era',
    'selectCats': 'Elige al menos una categoría',
    'debateOver': '¡Se acabó el debate!',
  },
  'en': {
    'impostorCount': 'Number of impostors',
    'hint': 'Hint for the impostor',
    'hintDesc': 'The impostor sees the category',
    'debate': 'Discussion time',
    'startRound': 'Deal the words',
    'secretWord': 'The secret word is',
    'youAreImpostor': 'YOU ARE THE IMPOSTOR',
    'impostorHint': 'Category: {cat}',
    'noHint': 'No hint. Good luck.',
    'starts': 'Starting',
    'oneWord': 'In turn, one word each. Don\'t give it away.',
    'vote': 'Vote impostors',
    'voteTitle': 'Who is the impostor?',
    'guessed': 'Did {name} guess the word?',
    'impostorsWere': 'The impostors were',
    'caught': 'CAUGHT!',
    'escaped': 'Got away',
    'wordWas': 'The word was',
    'selectCats': 'Pick at least one category',
    'debateOver': 'Discussion over!',
  },
};

enum _P { config, pass, show, play, result }

class ImpostorClassicGame extends StatefulWidget {
  const ImpostorClassicGame({super.key});
  @override
  State<ImpostorClassicGame> createState() => _ImpostorClassicGameState();
}

class _ImpostorClassicGameState extends State<ImpostorClassicGame> {
  static const id = 'impostor_classic';
  final raw = <String, num>{};
  List<Category>? cats;
  Set<String> selected = {};
  int impostorCount = 1;
  bool hint = true;
  int debate = 0;

  _P phase = _P.config;
  List<Player> order = [];
  Set<String> impostors = {};
  int idx = 0;
  Category? cat;
  String word = '';
  Player? starter;
  int remaining = 0;
  Timer? _timer;
  Set<String> accused = {};
  final outcome = <String, List<String>>{};

  @override
  void initState() {
    super.initState();
    final cfg = context.read<AppState>().configFor(id);
    impostorCount = (cfg['impostors'] as int?) ?? 1;
    hint = (cfg['hint'] as bool?) ?? true;
    debate = (cfg['debate'] as int?) ?? 0;
    Content.categories('impostor_classic').then((c) {
      if (!mounted) return;
      final saved = (cfg['cats'] as List?)?.cast<String>().toSet();
      setState(() {
        cats = c;
        selected = saved?.where((s) => c.any((x) => x.id == s)).toSet() ?? c.map((x) => x.id).toSet();
        if (selected.isEmpty) selected = c.map((x) => x.id).toSet();
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _save() => context.read<AppState>().saveConfig(
      id, {'impostors': impostorCount, 'hint': hint, 'debate': debate, 'cats': selected.toList()});

  int get maxImpostors {
    final n = sessionPlayers(context).length;
    final m = (n / 3).round();
    return m < 1 ? 1 : m;
  }

  void _startRound() {
    if (selected.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(trg(_s, 'selectCats'))));
      return;
    }
    final players = sessionPlayers(context);
    final lengths = {for (final c in cats!.where((c) => selected.contains(c.id))) c.id: c.words.length};
    final (cid, i) = context.read<AppState>().drawFromCategories(id, lengths);
    cat = cats!.firstWhere((c) => c.id == cid);
    word = cat!.words[i];
    order = [...players]..shuffle(rng);
    impostors = ([...players]..shuffle(rng)).take(impostorCount.clamp(1, maxImpostors)).map((p) => p.id).toSet();
    idx = 0;
    accused = {};
    outcome.clear();
    _timer?.cancel();
    setState(() => phase = _P.pass);
  }

  void _afterShow() {
    idx++;
    if (idx >= order.length) {
      final players = sessionPlayers(context);
      starter = players[rng.nextInt(players.length)];
      remaining = debate;
      if (debate > 0) {
        _timer = Timer.periodic(const Duration(seconds: 1), (t) {
          if (!mounted) return;
          setState(() => remaining--);
          if (remaining <= 5 && remaining > 0) Sfx.play('tick');
          if (remaining <= 0) {
            t.cancel();
            Sfx.play('buzzer');
            Sfx.vibrate(heavy: true);
          }
        });
      }
      Sfx.play('go');
      setState(() => phase = _P.play);
    } else {
      setState(() => phase = _P.pass);
    }
  }

  Future<void> _vote() async {
    final sel = await pickPlayers(context,
        players: sessionPlayers(context),
        title: trg(_s, 'voteTitle'),
        multi: true,
        maxSelected: impostors.length);
    if (sel == null || !mounted) return;
    _timer?.cancel();
    accused = sel.map((p) => p.id).toSet();
    final players = sessionPlayers(context);
    void add(String pid, String txt) => outcome.putIfAbsent(pid, () => []).add(txt);
    var anyCaught = false;
    for (final imp in impostors) {
      final impPlayer = players.where((p) => p.id == imp).firstOrNull;
      if (impPlayer == null) continue;
      if (accused.contains(imp)) {
        anyCaught = true;
        final guessed = await _yesNo(trg(_s, 'guessed', {'name': playerName(impPlayer)}));
        if (!mounted) return;
        if (guessed) {
          award(raw, imp, 2);
          add(imp, '+2');
        } else {
          add(imp, penalize(raw, imp));
        }
        for (final p in players.where((p) => !impostors.contains(p.id))) {
          award(raw, p.id, 1);
          add(p.id, '+1');
        }
      } else {
        award(raw, imp, 3);
        add(imp, '+3');
        for (final p in players.where((p) => !impostors.contains(p.id))) {
          add(p.id, penalize(raw, p.id));
        }
      }
    }
    Sfx.play(anyCaught ? 'correct' : 'boom');
    setState(() => phase = _P.result);
  }

  Future<bool> _yesNo(String text) async {
    final r = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (c) => AlertDialog(
        content: Text(text, style: display(22)),
        actions: [
          OutlinedButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('no'))),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('yes'))),
        ],
      ),
    );
    return r ?? false;
  }

  Widget _config() => ListView(padding: const EdgeInsets.all(20), children: [
        CategoryPicker(
          categories: [for (final c in cats!) (id: c.id, name: c.name, icon: c.icon)],
          selected: selected,
          onChanged: (s) {
            setState(() => selected = s);
            _save();
          },
        ),
        const SizedBox(height: 12),
        StepperRow(
          label: trg(_s, 'impostorCount'),
          value: impostorCount.clamp(1, maxImpostors),
          min: 1,
          max: maxImpostors,
          onChanged: (v) {
            setState(() => impostorCount = v);
            _save();
          },
        ),
        SwitchRow(
          label: trg(_s, 'hint'),
          desc: trg(_s, 'hintDesc'),
          value: hint,
          onChanged: (v) {
            setState(() => hint = v);
            _save();
          },
        ),
        ChoiceRow<int>(
          label: trg(_s, 'debate'),
          options: const [0, 60, 120, 180],
          value: debate,
          labelOf: (v) => v == 0 ? tr('noLimit') : tr('seconds', {'n': v}),
          onChanged: (v) {
            setState(() => debate = v);
            _save();
          },
        ),
        const SizedBox(height: 20),
        FilledButton(onPressed: _startRound, child: Text(trg(_s, 'startRound'))),
      ]);

  Widget _show() {
    final p = order[idx];
    final isImp = impostors.contains(p.id);
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(children: [
        PlayerBadge(p, size: 44),
        const Spacer(),
        if (isImp) ...[
          const Text('🕵️', style: TextStyle(fontSize: 90)),
          Text(trg(_s, 'youAreImpostor'), style: display(36, color: C.red), textAlign: TextAlign.center),
          const SizedBox(height: 12),
          Text(hint ? trg(_s, 'impostorHint', {'cat': '${cat!.icon} ${cat!.name}'}) : trg(_s, 'noHint'),
              style: display(22, color: C.muted), textAlign: TextAlign.center),
        ] else
          BigCard(word, header: trg(_s, 'secretWord'), fontSize: 40, color: C.surface2),
        const Spacer(),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
              onPressed: _afterShow, icon: const Icon(Icons.visibility_off), label: Text(tr('hideAndPass'))),
        ),
      ]),
    );
  }

  Widget _play() => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(children: [
          const Spacer(),
          Text(trg(_s, 'starts'), style: display(24, color: C.muted)),
          const SizedBox(height: 10),
          PlayerBadge(starter!, size: 110, vertical: true),
          const SizedBox(height: 16),
          Text(trg(_s, 'oneWord'), style: const TextStyle(color: C.muted, fontSize: 16), textAlign: TextAlign.center),
          const SizedBox(height: 20),
          if (debate > 0)
            remaining > 0
                ? Text('${remaining ~/ 60}:${(remaining % 60).toString().padLeft(2, '0')}',
                    style: display(64, color: remaining <= 10 ? C.red : C.yellow))
                : Text(trg(_s, 'debateOver'), style: display(30, color: C.red)),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(onPressed: _vote, icon: const Icon(Icons.how_to_vote), label: Text(trg(_s, 'vote'))),
          ),
        ]),
      );

  Widget _result() {
    final players = sessionPlayers(context);
    final imps = players.where((p) => impostors.contains(p.id)).toList();
    return Column(children: [
      Expanded(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          BigCard(word, header: trg(_s, 'wordWas'), fontSize: 34, color: C.surface2),
          const SizedBox(height: 10),
          Text(trg(_s, 'impostorsWere'), style: display(22, color: C.muted), textAlign: TextAlign.center),
          const SizedBox(height: 10),
          Wrap(alignment: WrapAlignment.center, spacing: 20, runSpacing: 12, children: [
            for (final p in imps)
              PlayerBadge(p,
                  size: 70,
                  vertical: true,
                  trailing: Pill(accused.contains(p.id) ? trg(_s, 'caught') : trg(_s, 'escaped'),
                      color: accused.contains(p.id) ? C.green : C.red)),
          ]),
          const SizedBox(height: 14),
          for (final p in players)
            if ((outcome[p.id] ?? const []).isNotEmpty)
              ListTile(
                dense: true,
                leading: AvatarImg(p.avatar, size: 36),
                title: Text(playerName(p)),
                trailing: Text(outcome[p.id]!.join(' · '), style: const TextStyle(color: C.yellow)),
              ),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          Expanded(
              child: OutlinedButton(
                  onPressed: () => setState(() => phase = _P.config), child: Text(tr('settingsGame')))),
          const SizedBox(width: 12),
          Expanded(flex: 2, child: FilledButton(onPressed: _startRound, child: Text(tr('nextRound')))),
        ]),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    if (cats == null) return GameShell(gameId: id, raw: raw, body: const LoadingView());
    return GameShell(
      gameId: id,
      raw: raw,
      canFinish: phase == _P.config || phase == _P.result,
      body: switch (phase) {
        _P.config => _config(),
        _P.pass => PassPhone(player: order[idx], onReady: () => setState(() => phase = _P.show)),
        _P.show => _show(),
        _P.play => _play(),
        _P.result => _result(),
      },
    );
  }
}
