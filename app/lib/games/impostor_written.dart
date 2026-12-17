import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'common.dart';

const Strings _s = {
  'es': {
    'yourQuestion': 'Tu pregunta',
    'answerHint': 'Tu respuesta (corta)',
    'send': 'Enviar y ocultar',
    'realQuestion': 'La pregunta era',
    'answers': 'Respuestas',
    'defend': 'Que cada uno defienda su respuesta. Luego, a votar.',
    'vote': 'Votar impostores',
    'voteTitle': '¿Quién es el impostor?',
    'impostorsWere': 'Los impostores eran',
    'theirQuestion': 'Su pregunta',
    'caught': '¡PILLADO!',
    'escaped': 'Se escapó',
    'startRound': 'Empezar ronda',
    'impostorCount': 'Número de impostores',
    'writing': 'Respuesta {i} de {n}',
  },
  'en': {
    'yourQuestion': 'Your question',
    'answerHint': 'Your answer (short)',
    'send': 'Send and hide',
    'realQuestion': 'The question was',
    'answers': 'Answers',
    'defend': 'Everyone defends their answer. Then vote.',
    'vote': 'Vote impostors',
    'voteTitle': 'Who is the impostor?',
    'impostorsWere': 'The impostors were',
    'theirQuestion': 'Their question',
    'caught': 'CAUGHT!',
    'escaped': 'Got away',
    'startRound': 'Start round',
    'impostorCount': 'Number of impostors',
    'writing': 'Answer {i} of {n}',
  },
};

enum _P { config, pass, write, reveal, result }

class ImpostorWrittenGame extends StatefulWidget {
  const ImpostorWrittenGame({super.key});
  @override
  State<ImpostorWrittenGame> createState() => _ImpostorWrittenGameState();
}

class _ImpostorWrittenGameState extends State<ImpostorWrittenGame> {
  static const id = 'impostor_written';
  final raw = <String, num>{};
  List<Map<String, dynamic>>? pairs;
  _P phase = _P.config;
  int impostorCount = 1;
  Map<String, dynamic> pair = {};
  List<Player> order = [];
  Set<String> impostors = {};
  final answers = <String, String>{};
  int idx = 0;
  final ctrl = TextEditingController();
  Set<String> accused = {};
  final outcome = <String, List<String>>{};

  @override
  void initState() {
    super.initState();
    impostorCount = (context.read<AppState>().configFor(id)['impostors'] as int?) ?? 1;
    Content.load('impostor_written').then((d) {
      if (!mounted) return;
      setState(() => pairs = (d['pairs'] as List).map((e) => Map<String, dynamic>.from(e)).toList());
    });
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  int get maxImpostors {
    final n = sessionPlayers(context).length;
    final m = (n / 3).round();
    return m < 1 ? 1 : m;
  }

  void _startRound() {
    final players = sessionPlayers(context);
    final count = impostorCount.clamp(1, maxImpostors);
    pair = pairs![context.read<AppState>().draw(id, pairs!.length)];
    order = [...players]..shuffle(rng);
    impostors = ([...players]..shuffle(rng)).take(count).map((p) => p.id).toSet();
    answers.clear();
    accused = {};
    outcome.clear();
    idx = 0;
    ctrl.clear();
    setState(() => phase = _P.pass);
  }

  void _submit() {
    answers[order[idx].id] = ctrl.text.trim().isEmpty ? '…' : ctrl.text.trim();
    ctrl.clear();
    FocusScope.of(context).unfocus();
    idx++;
    setState(() => phase = idx >= order.length ? _P.reveal : _P.pass);
    if (phase == _P.reveal) Sfx.play('flip');
  }

  Future<void> _vote() async {
    final sel = await pickPlayers(context,
        players: sessionPlayers(context),
        title: trg(_s, 'voteTitle'),
        multi: true,
        maxSelected: impostors.length);
    if (sel == null || !mounted) return;
    accused = sel.map((p) => p.id).toSet();
    final players = sessionPlayers(context);
    void add(String pid, String txt) => outcome.putIfAbsent(pid, () => []).add(txt);
    var anyCaught = false;
    for (final imp in impostors) {
      if (accused.contains(imp)) {
        anyCaught = true;
        add(imp, penalize(raw, imp));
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

  Widget _config() => ListView(padding: const EdgeInsets.all(20), children: [
        StepperRow(
          label: trg(_s, 'impostorCount'),
          value: impostorCount.clamp(1, maxImpostors),
          min: 1,
          max: maxImpostors,
          onChanged: (v) {
            setState(() => impostorCount = v);
            context.read<AppState>().saveConfig(id, {'impostors': v});
          },
        ),
        const SizedBox(height: 24),
        FilledButton(onPressed: _startRound, child: Text(trg(_s, 'startRound'))),
      ]);

  Widget _write() {
    final p = order[idx];
    final q = impostors.contains(p.id) ? pair['impostor'] : pair['real'];
    return ListView(padding: const EdgeInsets.all(20), children: [
      Text(trg(_s, 'writing', {'i': idx + 1, 'n': order.length}),
          style: const TextStyle(color: C.muted), textAlign: TextAlign.center),
      const SizedBox(height: 8),
      Center(child: PlayerBadge(p, size: 44)),
      const SizedBox(height: 16),
      BigCard(q.toString(), header: trg(_s, 'yourQuestion'), fontSize: 26, color: C.surface2),
      const SizedBox(height: 16),
      TextField(
        controller: ctrl,
        autofocus: true,
        maxLength: 60,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(hintText: trg(_s, 'answerHint')),
        onSubmitted: (_) => _submit(),
      ),
      const SizedBox(height: 12),
      FilledButton.icon(onPressed: _submit, icon: const Icon(Icons.visibility_off), label: Text(trg(_s, 'send'))),
    ]);
  }

  Widget _answersList({bool showImpostors = false}) {
    final players = sessionPlayers(context);
    return Column(children: [
      for (final p in order)
        if (players.any((x) => x.id == p.id))
          Card(
            color: showImpostors && impostors.contains(p.id) ? C.red.withValues(alpha: 0.25) : C.surface,
            child: ListTile(
              leading: AvatarImg(p.avatar, size: 44),
              title: Text(answers[p.id] ?? '…', style: display(22)),
              subtitle: Text(playerName(p)),
              trailing: showImpostors
                  ? SizedBox(
                      width: 120,
                      child: Text(
                        '${impostors.contains(p.id) ? '🕵️ ' : ''}${(outcome[p.id] ?? const <String>[]).join(' · ')}',
                        textAlign: TextAlign.end,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: C.yellow, fontSize: 12),
                      ),
                    )
                  : null,
            ),
          ),
    ]);
  }

  Widget _reveal() => Column(children: [
        Expanded(
          child: ListView(padding: const EdgeInsets.all(16), children: [
            BigCard(pair['real'].toString(), header: trg(_s, 'realQuestion'), fontSize: 26, color: C.surface2),
            const SizedBox(height: 8),
            Text(trg(_s, 'defend'), style: const TextStyle(color: C.muted), textAlign: TextAlign.center),
            const SizedBox(height: 8),
            _answersList(),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                  onPressed: _vote, icon: const Icon(Icons.how_to_vote), label: Text(trg(_s, 'vote')))),
        ),
      ]);

  Widget _result() {
    final players = sessionPlayers(context);
    final imps = players.where((p) => impostors.contains(p.id)).toList();
    return Column(children: [
      Expanded(
        child: ListView(padding: const EdgeInsets.all(16), children: [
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
          BigCard(pair['impostor'].toString(), header: trg(_s, 'theirQuestion'), fontSize: 22, color: C.red.withValues(alpha: 0.2)),
          BigCard(pair['real'].toString(), header: trg(_s, 'realQuestion'), fontSize: 20),
          const SizedBox(height: 8),
          _answersList(showImpostors: true),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
            width: double.infinity, child: FilledButton(onPressed: _startRound, child: Text(tr('nextRound')))),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    if (pairs == null) return GameShell(gameId: id, raw: raw, body: const LoadingView());
    return GameShell(
      gameId: id,
      raw: raw,
      canFinish: phase == _P.config || phase == _P.result,
      body: switch (phase) {
        _P.config => _config(),
        _P.pass => PassPhone(player: order[idx], onReady: () => setState(() => phase = _P.write)),
        _P.write => _write(),
        _P.reveal => _reveal(),
        _P.result => _result(),
      },
    );
  }
}
