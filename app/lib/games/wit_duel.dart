import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'common.dart';

const Strings _s = {
  'es': {
    'versus': 'Duelo',
    'vs': 'VS',
    'start': 'Escribir respuestas',
    'prompt': 'Pregunta',
    'answerHint': 'La respuesta más graciosa que se te ocurra',
    'send': 'Enviar y ocultar',
    'voteNow': 'Lean las dos en voz alta. Mano alzada y toquen la ganadora.',
    'tie': 'Empate',
    'winner': 'Gana',
    'noWinner': 'Empate: nadie suma',
    'otherPrompt': 'Otra pregunta',
  },
  'en': {
    'versus': 'Duel',
    'vs': 'VS',
    'start': 'Write answers',
    'prompt': 'Prompt',
    'answerHint': 'The funniest answer you can think of',
    'send': 'Send and hide',
    'voteNow': 'Read both out loud. Show of hands, then tap the winner.',
    'tie': 'Tie',
    'winner': 'Winner',
    'noWinner': 'Tie: no points',
    'otherPrompt': 'Another prompt',
  },
};

enum _P { ready, passA, writeA, passB, writeB, vote, result }

class WitDuelGame extends StatefulWidget {
  const WitDuelGame({super.key});
  @override
  State<WitDuelGame> createState() => _WitDuelGameState();
}

class _WitDuelGameState extends State<WitDuelGame> {
  static const id = 'wit_duel';
  final raw = <String, num>{};
  List<String>? prompts;
  final queue = <String>[];
  _P phase = _P.ready;
  String prompt = '';
  Player? a;
  Player? b;
  final ctrl = TextEditingController();
  String ansA = '';
  String ansB = '';
  bool aFirst = true;
  Player? winner;

  @override
  void initState() {
    super.initState();
    Content.strings('wit_duel', 'prompts').then((p) {
      if (!mounted) return;
      prompts = p;
      _newRound();
    });
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  void _newPrompt() {
    prompt = prompts![context.read<AppState>().draw(id, prompts!.length)];
  }

  /// Cola barajada para que todos jueguen un número parecido de duelos.
  Player _pop(List<Player> players, {String? exclude}) {
    queue.removeWhere((pid) => !players.any((p) => p.id == pid));
    if (queue.where((pid) => pid != exclude).isEmpty) {
      final more = players.map((p) => p.id).where((pid) => pid != exclude && !queue.contains(pid)).toList()
        ..shuffle(rng);
      queue.addAll(more);
    }
    final pid = queue.firstWhere((x) => x != exclude);
    queue.remove(pid);
    return players.firstWhere((p) => p.id == pid);
  }

  void _newRound() {
    final players = sessionPlayers(context);
    a = _pop(players);
    b = _pop(players, exclude: a!.id);
    _newPrompt();
    ansA = '';
    ansB = '';
    winner = null;
    aFirst = rng.nextBool();
    setState(() => phase = _P.ready);
  }

  void _submit() {
    final t = ctrl.text.trim().isEmpty ? '…' : ctrl.text.trim();
    ctrl.clear();
    FocusScope.of(context).unfocus();
    if (phase == _P.writeA) {
      ansA = t;
      setState(() => phase = _P.passB);
    } else {
      ansB = t;
      Sfx.play('flip');
      setState(() => phase = _P.vote);
    }
  }

  void _pick(Player? w) {
    winner = w;
    if (w != null) {
      award(raw, w.id, 1);
      Sfx.play('win');
    }
    setState(() => phase = _P.result);
  }

  Widget _ready() => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(children: [
          Text(trg(_s, 'versus'), style: display(26, color: C.muted)),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: PlayerBadge(a!, size: 84, vertical: true)),
            Text(trg(_s, 'vs'), style: display(40, color: C.pink)),
            Expanded(child: PlayerBadge(b!, size: 84, vertical: true)),
          ]),
          const SizedBox(height: 24),
          BigCard(prompt, header: trg(_s, 'prompt'), fontSize: 26, color: C.surface2),
          TextButton.icon(
              onPressed: () => setState(_newPrompt), icon: const Icon(Icons.refresh), label: Text(trg(_s, 'otherPrompt'))),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            child: FilledButton(onPressed: () => setState(() => phase = _P.passA), child: Text(trg(_s, 'start'))),
          ),
        ]),
      );

  Widget _write(Player p) => ListView(padding: const EdgeInsets.all(20), children: [
        Center(child: PlayerBadge(p, size: 44)),
        const SizedBox(height: 16),
        BigCard(prompt, header: trg(_s, 'prompt'), fontSize: 26, color: C.surface2),
        const SizedBox(height: 16),
        TextField(
          controller: ctrl,
          autofocus: true,
          maxLength: 90,
          maxLines: 3,
          minLines: 1,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(hintText: trg(_s, 'answerHint')),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(onPressed: _submit, icon: const Icon(Icons.visibility_off), label: Text(trg(_s, 'send'))),
      ]);

  Widget _answerCard(String text, Color color, VoidCallback? onTap, {Player? author, bool win = false}) => Card(
        color: color.withValues(alpha: win ? 0.45 : 0.18),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20), side: BorderSide(color: color, width: win ? 4 : 2)),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              Text(text, style: display(26), textAlign: TextAlign.center),
              if (author != null) ...[
                const SizedBox(height: 10),
                PlayerBadge(author, size: 32, trailing: win ? const Text('🏆', style: TextStyle(fontSize: 22)) : null),
              ],
            ]),
          ),
        ),
      );

  Widget _voteOrResult() {
    final first = aFirst ? (a!, ansA) : (b!, ansB);
    final second = aFirst ? (b!, ansB) : (a!, ansA);
    final reveal = phase == _P.result;
    return Column(children: [
      Expanded(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          BigCard(prompt, fontSize: 22, color: C.surface2),
          const SizedBox(height: 6),
          if (!reveal) Text(trg(_s, 'voteNow'), style: const TextStyle(color: C.muted), textAlign: TextAlign.center),
          const SizedBox(height: 10),
          _answerCard(first.$2, C.pink, reveal ? null : () => _pick(first.$1),
              author: reveal ? first.$1 : null, win: reveal && winner?.id == first.$1.id),
          const SizedBox(height: 10),
          _answerCard(second.$2, C.cyan, reveal ? null : () => _pick(second.$1),
              author: reveal ? second.$1 : null, win: reveal && winner?.id == second.$1.id),
          if (reveal) ...[
            const SizedBox(height: 14),
            Center(
              child: winner == null
                  ? Pill(trg(_s, 'noWinner'), color: C.yellow)
                  : Pill('${trg(_s, 'winner')}: ${playerName(winner!)} +1', color: C.green),
            ),
          ],
        ]),
      ),
      Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          width: double.infinity,
          child: reveal
              ? FilledButton(onPressed: _newRound, child: Text(tr('nextRound')))
              : OutlinedButton(onPressed: () => _pick(null), child: Text(trg(_s, 'tie'))),
        ),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    if (prompts == null || a == null) return GameShell(gameId: id, raw: raw, body: const LoadingView());
    return GameShell(
      gameId: id,
      raw: raw,
      canFinish: phase == _P.ready || phase == _P.result,
      body: switch (phase) {
        _P.ready => _ready(),
        _P.passA => PassPhone(player: a!, onReady: () => setState(() => phase = _P.writeA)),
        _P.writeA => _write(a!),
        _P.passB => PassPhone(player: b!, onReady: () => setState(() => phase = _P.writeB)),
        _P.writeB => _write(b!),
        _P.vote || _P.result => _voteOrResult(),
      },
    );
  }
}
