import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'common.dart';

const Strings _s = {
  'es': {
    'question': 'Pregunta de la ronda',
    'otherQuestion': 'Otra pregunta',
    'startWriting': 'Que escriban todos',
    'everyoneWrites': 'Pasando el móvil, cada uno escribe su respuesta en secreto.',
    'writeHere': 'Escribe tu confesión…',
    'send': 'Enviar',
    'writerN': 'Respuesta {i} de {n}',
    'confessionN': 'Confesión {i} de {n}',
    'whose': '¿De quién es?',
    'whoseTitle': '¿Quién escribió esto?',
    'accused': 'Acusaron a',
    'itWas': 'Era de',
    'caught': '¡Pillado!',
    'fooled': '¡Los engañó a todos!',
    'next': 'Siguiente confesión',
    'summary': 'Resumen de la ronda',
    'seeSummary': 'Ver resumen',
  },
  'en': {
    'question': 'This round\'s question',
    'otherQuestion': 'Another question',
    'startWriting': 'Everyone writes',
    'everyoneWrites': 'Passing the phone, everyone writes their answer in secret.',
    'writeHere': 'Write your confession…',
    'send': 'Send',
    'writerN': 'Answer {i} of {n}',
    'confessionN': 'Confession {i} of {n}',
    'whose': 'Whose is it?',
    'whoseTitle': 'Who wrote this?',
    'accused': 'They accused',
    'itWas': 'It was',
    'caught': 'Busted!',
    'fooled': 'Fooled everyone!',
    'next': 'Next confession',
    'summary': 'Round summary',
    'seeSummary': 'See summary',
  },
};

enum _Phase { ready, pass, write, reveal, revealed, summary }

class ConfessionsGame extends StatefulWidget {
  const ConfessionsGame({super.key});
  @override
  State<ConfessionsGame> createState() => _ConfessionsGameState();
}

class _ConfessionsGameState extends State<ConfessionsGame> with SingleTickerProviderStateMixin {
  static const id = 'confessions';
  final raw = <String, num>{};
  List<String>? prompts;
  int index = 0;
  _Phase phase = _Phase.ready;
  List<Player> writers = [];
  int writerIdx = 0;
  final answers = <String, String>{};
  List<String> revealOrder = [];
  int revealIdx = 0;
  Player? accused;
  bool lastCaught = false;
  String resultText = '';
  final ctrl = TextEditingController();
  late final AnimationController anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));

  @override
  void initState() {
    super.initState();
    Content.strings('confessions', 'prompts').then((p) {
      if (!mounted) return;
      prompts = p;
      _newPrompt();
    });
  }

  @override
  void dispose() {
    ctrl.dispose();
    anim.dispose();
    super.dispose();
  }

  void _newPrompt() {
    final i = context.read<AppState>().draw(id, prompts!.length);
    setState(() => index = i);
  }

  void _startWriting() {
    writers = [...sessionPlayers(context)]..shuffle(rng);
    writerIdx = 0;
    answers.clear();
    ctrl.clear();
    setState(() => phase = _Phase.pass);
  }

  void _send() {
    final t = ctrl.text.trim();
    if (t.isEmpty) return;
    answers[writers[writerIdx].id] = t;
    ctrl.clear();
    FocusScope.of(context).unfocus();
    writerIdx++;
    if (writerIdx >= writers.length) {
      revealOrder = answers.keys.toList()..shuffle(rng);
      revealIdx = 0;
      Sfx.play('flip');
      setState(() => phase = _Phase.reveal);
    } else {
      setState(() => phase = _Phase.pass);
    }
  }

  Player? _player(String pid) => sessionPlayers(context).where((p) => p.id == pid).firstOrNull;

  Future<void> _guess() async {
    final sel = await pickPlayers(context, players: sessionPlayers(context), title: trg(_s, 'whoseTitle'));
    if (sel == null || sel.isEmpty || !mounted) return;
    final authorId = revealOrder[revealIdx];
    accused = sel.first;
    lastCaught = accused!.id == authorId;
    if (lastCaught) {
      resultText = penalize(raw, authorId, 1);
      Sfx.play('wrong');
      Sfx.vibrate(heavy: true);
    } else {
      award(raw, authorId, 1);
      resultText = '+1';
      Sfx.play('win');
    }
    anim.forward(from: 0);
    setState(() => phase = _Phase.revealed);
  }

  void _nextConfession() {
    revealIdx++;
    if (revealIdx >= revealOrder.length) {
      setState(() => phase = _Phase.summary);
    } else {
      setState(() => phase = _Phase.reveal);
    }
  }

  void _nextRound() {
    _newPrompt();
    setState(() => phase = _Phase.ready);
  }

  Widget _confessionCard(String text) => Card(
    color: C.surface2,
    child: Padding(
      padding: const EdgeInsets.all(26),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('🤫', style: TextStyle(fontSize: 44)),
          const SizedBox(height: 10),
          Text('"$text"', style: display(26), textAlign: TextAlign.center),
        ],
      ),
    ),
  );

  Widget _ready() => Padding(
    padding: const EdgeInsets.all(20),
    child: Column(
      children: [
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  BigCard(prompts![index], header: trg(_s, 'question'), color: C.surface2),
                  TextButton.icon(
                    onPressed: _newPrompt,
                    icon: const Icon(Icons.refresh),
                    label: Text(trg(_s, 'otherQuestion')),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    trg(_s, 'everyoneWrites'),
                    style: const TextStyle(color: C.muted),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _startWriting,
            icon: const Icon(Icons.edit_note),
            label: Text(trg(_s, 'startWriting')),
          ),
        ),
      ],
    ),
  );

  Widget _write() {
    final p = writers[writerIdx];
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Text(tr('onlyYou', {'name': playerName(p)}), style: display(18, color: C.muted)),
          Text(trg(_s, 'writerN', {'i': writerIdx + 1, 'n': writers.length}), style: const TextStyle(color: C.muted)),
          const SizedBox(height: 12),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  BigCard(prompts![index], color: C.surface2, fontSize: 24),
                  const SizedBox(height: 12),
                  TextField(
                    controller: ctrl,
                    autofocus: true,
                    maxLength: 140,
                    minLines: 2,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(hintText: trg(_s, 'writeHere')),
                    onChanged: (_) => setState(() {}),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: ctrl.text.trim().isEmpty ? null : _send,
              icon: const Icon(Icons.send_rounded),
              label: Text(trg(_s, 'send')),
            ),
          ),
        ],
      ),
    );
  }

  Widget _reveal() {
    final text = answers[revealOrder[revealIdx]]!;
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Text(
            prompts![index],
            style: display(18, color: C.muted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            trg(_s, 'confessionN', {'i': revealIdx + 1, 'n': revealOrder.length}),
            style: const TextStyle(color: C.muted),
          ),
          Expanded(
            child: Center(child: SingleChildScrollView(child: _confessionCard(text))),
          ),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _guess,
              icon: const Icon(Icons.search_rounded),
              label: Text(trg(_s, 'whose')),
            ),
          ),
        ],
      ),
    );
  }

  Widget _revealed() {
    final authorId = revealOrder[revealIdx];
    final author = _player(authorId);
    final text = answers[authorId]!;
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    _confessionCard(text),
                    const SizedBox(height: 14),
                    if (accused != null)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('${trg(_s, 'accused')}: ', style: const TextStyle(color: C.muted)),
                          PlayerBadge(accused!, size: 30),
                        ],
                      ),
                    const SizedBox(height: 14),
                    AnimatedBuilder(
                      animation: anim,
                      builder: (c, child) =>
                          Transform.scale(scale: Curves.elasticOut.transform(anim.value), child: child),
                      child: Column(
                        children: [
                          Text(
                            trg(_s, lastCaught ? 'caught' : 'fooled'),
                            style: display(34, color: lastCaught ? C.red : C.green),
                          ),
                          const SizedBox(height: 8),
                          Text(trg(_s, 'itWas'), style: display(18, color: C.muted)),
                          const SizedBox(height: 6),
                          if (author != null) PlayerBadge(author, size: 80, vertical: true),
                          const SizedBox(height: 10),
                          Pill(resultText, color: lastCaught ? C.yellow : C.green),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _nextConfession,
              child: Text(revealIdx + 1 >= revealOrder.length ? trg(_s, 'seeSummary') : trg(_s, 'next')),
            ),
          ),
        ],
      ),
    );
  }

  Widget _summary() => Column(
    children: [
      Expanded(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(trg(_s, 'summary'), style: display(26), textAlign: TextAlign.center),
            const SizedBox(height: 4),
            Text(
              prompts![index],
              style: const TextStyle(color: C.muted),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            for (final pid in revealOrder)
              if (_player(pid) != null)
                Card(
                  child: ListTile(
                    leading: AvatarImg(_player(pid)!.avatar, size: 44),
                    title: Text(answers[pid]!),
                    subtitle: Text(playerName(_player(pid)!), style: const TextStyle(color: C.muted)),
                  ),
                ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton(onPressed: _nextRound, child: Text(tr('nextRound'))),
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    if (prompts == null) return GameShell(gameId: id, raw: raw, body: const LoadingView());
    return GameShell(
      gameId: id,
      raw: raw,
      canFinish: phase == _Phase.ready || phase == _Phase.summary,
      body: switch (phase) {
        _Phase.ready => _ready(),
        _Phase.pass => PassPhone(
          player: writers[writerIdx],
          subtitle: trg(_s, 'writerN', {'i': writerIdx + 1, 'n': writers.length}),
          onReady: () => setState(() => phase = _Phase.write),
        ),
        _Phase.write => _write(),
        _Phase.reveal => _reveal(),
        _Phase.revealed => _revealed(),
        _Phase.summary => _summary(),
      },
    );
  }
}
