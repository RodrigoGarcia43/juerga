import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'common.dart';

const Strings _s = {
  'es': {
    'source': 'Tarjetas',
    'sourcePlayers': 'Las escriben ustedes',
    'sourceApp': 'Las pone la app',
    'perPlayer': 'Tarjetas por jugador',
    'writeYours': 'Escribe {n} cosas (famosos, personajes, objetos, lo que sea)',
    'cardN': 'Tarjeta {n}',
    'round1': 'Ronda 1: describe libremente',
    'round2': 'Ronda 2: una sola palabra',
    'round3': 'Ronda 3: solo mímica',
    'left': '{n} en la pecera',
    'startTurn': 'Empezar turno',
    'turnDone': 'Turno terminado: {n} aciertos',
    'roundDone': '¡Ronda {n} terminada!',
    'startRound': 'Empezar ronda {n}',
    'gameOver': '¡Pecera vacía, se acabó!',
    'seeResults': 'Ver resultados',
    'needOne': 'Escribe al menos una',
    'describer': 'Describe',
  },
  'en': {
    'source': 'Cards',
    'sourcePlayers': 'You write them',
    'sourceApp': 'The app picks them',
    'perPlayer': 'Cards per player',
    'writeYours': 'Write {n} things (celebrities, characters, objects, anything)',
    'cardN': 'Card {n}',
    'round1': 'Round 1: describe freely',
    'round2': 'Round 2: one word only',
    'round3': 'Round 3: mime only',
    'left': '{n} in the bowl',
    'startTurn': 'Start turn',
    'turnDone': 'Turn over: {n} correct',
    'roundDone': 'Round {n} done!',
    'startRound': 'Start round {n}',
    'gameOver': 'Bowl empty, game over!',
    'seeResults': 'See results',
    'needOne': 'Write at least one',
    'describer': 'Clue-giver',
  },
};

enum _Phase { config, writeGate, writing, between, turn, roundEnd, gameEnd }

class FishbowlGame extends StatefulWidget {
  const FishbowlGame({super.key});
  @override
  State<FishbowlGame> createState() => _FishbowlGameState();
}

class _FishbowlGameState extends State<FishbowlGame> {
  static const id = 'fishbowl';
  static const _appCats = ['celebrities', 'characters', 'movies', 'objects', 'party'];
  final raw = <String, num>{};
  _Phase phase = _Phase.config;
  List<Player> players = [];
  int numTeams = 2;
  String source = 'app';
  int perPlayer = 3;
  int seconds = 60;
  List<List<Player>> teams = [];
  List<int> memberIdx = [];
  List<int> teamScore = [];
  int teamIdx = 0;
  int round = 1;
  List<String> allCards = [];
  List<String> bowl = [];
  int writerIdx = 0;
  List<TextEditingController> ctrls = [];
  int remaining = 0;
  int turnCorrect = 0;
  int? lastTurnCorrect;
  bool timeUp = false;
  Timer? _timer;
  bool loading = false;

  int get maxTeams => (players.length ~/ 2).clamp(2, 4);

  @override
  void initState() {
    super.initState();
    players = [...sessionPlayers(context)];
    final cfg = context.read<AppState>().configFor(id);
    source = cfg['source'] ?? 'app';
    perPlayer = cfg['perPlayer'] ?? 3;
    seconds = cfg['time'] ?? 60;
    numTeams = ((cfg['numTeams'] ?? 2) as int).clamp(2, maxTeams);
    teams = makeTeams(players, numTeams);
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in ctrls) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _start() async {
    context.read<AppState>().saveConfig(id, {
      'source': source,
      'perPlayer': perPlayer,
      'time': seconds,
      'numTeams': numTeams,
    });
    memberIdx = [for (final t in teams) rng.nextInt(t.length)];
    teamScore = List.filled(teams.length, 0);
    teamIdx = rng.nextInt(teams.length);
    if (source == 'players') {
      allCards = [];
      writerIdx = 0;
      setState(() => phase = _Phase.writeGate);
      return;
    }
    setState(() => loading = true);
    final cats = await Content.categories('charades');
    if (!mounted) return;
    final byId = {for (final c in cats) c.id: c};
    final state = context.read<AppState>();
    final lengths = {
      for (final cid in _appCats)
        if (byId[cid] != null) cid: byId[cid]!.words.length,
    };
    final picked = <String>{};
    final target = perPlayer * players.length;
    var guard = 0;
    while (picked.length < target && guard < target * 5) {
      guard++;
      final (cid, i) = state.drawFromCategories('charades', lengths);
      if (cid.isEmpty) break;
      picked.add(byId[cid]!.words[i]);
    }
    allCards = picked.toList();
    _fillBowl();
    setState(() {
      loading = false;
      phase = _Phase.between;
    });
  }

  void _fillBowl() => bowl = [...allCards]..shuffle(rng);

  // -------------------------------------------------------------- escribir
  void _openWriter() {
    for (final c in ctrls) {
      c.dispose();
    }
    ctrls = List.generate(perPlayer, (_) => TextEditingController());
    setState(() => phase = _Phase.writing);
  }

  void _submitWriter() {
    final words = ctrls.map((c) => c.text.trim()).where((t) => t.isNotEmpty).toList();
    if (words.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(trg(_s, 'needOne'))));
      return;
    }
    FocusScope.of(context).unfocus();
    for (final w in words) {
      if (!allCards.any((c) => c.toLowerCase() == w.toLowerCase())) allCards.add(w);
    }
    writerIdx++;
    if (writerIdx >= players.length) {
      _fillBowl();
      setState(() => phase = _Phase.between);
    } else {
      setState(() => phase = _Phase.writeGate);
    }
  }

  // ----------------------------------------------------------------- turno
  Player get describer {
    final t = teams[teamIdx];
    return t[memberIdx[teamIdx] % t.length];
  }

  void _startTurn() {
    remaining = seconds;
    turnCorrect = 0;
    timeUp = false;
    Sfx.play('go');
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || phase != _Phase.turn) return;
      setState(() => remaining--);
      if (remaining <= 5 && remaining > 0) Sfx.play('tick');
      if (remaining <= 0) _endTurn(byTime: true);
    });
    setState(() => phase = _Phase.turn);
  }

  void _correct() {
    if (phase != _Phase.turn || bowl.isEmpty) return;
    bowl.removeAt(0);
    for (final p in teams[teamIdx]) {
      award(raw, p.id);
    }
    teamScore[teamIdx]++;
    turnCorrect++;
    Sfx.play('correct');
    Sfx.vibrate();
    if (bowl.isEmpty) {
      _endRound();
    } else {
      setState(() {});
    }
  }

  void _pass() {
    if (phase != _Phase.turn || bowl.length < 2) return;
    bowl.add(bowl.removeAt(0));
    Sfx.play('flip');
    setState(() {});
  }

  void _advanceTeam() {
    memberIdx[teamIdx]++;
    teamIdx = (teamIdx + 1) % teams.length;
  }

  void _endTurn({bool byTime = false}) {
    _timer?.cancel();
    if (byTime) {
      Sfx.play('buzzer');
      Sfx.vibrate(heavy: true);
    }
    lastTurnCorrect = turnCorrect;
    _advanceTeam();
    setState(() => phase = _Phase.between);
  }

  void _endRound() {
    _timer?.cancel();
    Sfx.play('win');
    lastTurnCorrect = null;
    _advanceTeam();
    setState(() => phase = round >= 3 ? _Phase.gameEnd : _Phase.roundEnd);
  }

  // -------------------------------------------------------------------- UI
  @override
  Widget build(BuildContext context) {
    return GameShell(
      gameId: id,
      raw: raw,
      canFinish: phase != _Phase.turn,
      body: loading
          ? const LoadingView()
          : switch (phase) {
              _Phase.config => _config(),
              _Phase.writeGate => PassPhone(
                  player: players[writerIdx],
                  subtitle: '${writerIdx + 1}/${players.length}',
                  onReady: _openWriter,
                ),
              _Phase.writing => _writing(),
              _Phase.between => _between(),
              _Phase.turn => _turn(),
              _Phase.roundEnd => _roundEnd(),
              _Phase.gameEnd => _gameEnd(),
            },
    );
  }

  Widget _config() {
    return Column(children: [
      Expanded(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          ChoiceRow<String>(
            label: trg(_s, 'source'),
            options: const ['app', 'players'],
            value: source,
            labelOf: (v) => trg(_s, v == 'app' ? 'sourceApp' : 'sourcePlayers'),
            onChanged: (v) => setState(() => source = v),
          ),
          StepperRow(
            label: trg(_s, 'perPlayer'),
            value: perPlayer,
            min: 2,
            max: 5,
            onChanged: (v) => setState(() => perPlayer = v),
          ),
          ChoiceRow<int>(
            label: tr('time'),
            options: const [30, 45, 60, 90],
            value: seconds,
            labelOf: (v) => tr('seconds', {'n': v}),
            onChanged: (v) => setState(() => seconds = v),
          ),
          StepperRow(
            label: tr('numTeams'),
            value: numTeams,
            min: 2,
            max: maxTeams,
            onChanged: (v) => setState(() {
              numTeams = v;
              teams = makeTeams(players, numTeams);
            }),
          ),
          TeamsPreview(teams: teams, onShuffle: () => setState(() => teams = makeTeams(players, numTeams))),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(width: double.infinity, child: FilledButton(onPressed: _start, child: Text(tr('start')))),
      ),
    ]);
  }

  Widget _writing() {
    final p = players[writerIdx];
    return Column(children: [
      Expanded(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          PlayerBadge(p, size: 44),
          const SizedBox(height: 10),
          Text(trg(_s, 'writeYours', {'n': perPlayer}), style: const TextStyle(color: C.muted)),
          const SizedBox(height: 12),
          for (var i = 0; i < ctrls.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TextField(
                controller: ctrls[i],
                maxLength: 40,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: i == ctrls.length - 1 ? TextInputAction.done : TextInputAction.next,
                decoration: InputDecoration(labelText: trg(_s, 'cardN', {'n': i + 1}), counterText: ''),
              ),
            ),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton(onPressed: _submitWriter, child: Text(tr('hideAndPass'))),
        ),
      ),
    ]);
  }

  String get _roundRule => trg(_s, 'round$round');

  Widget _scores() => Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.center, children: [
        for (var t = 0; t < teams.length; t++)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: C.teamColors[t % 4].withValues(alpha: t == teamIdx ? 0.35 : 0.12),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: C.teamColors[t % 4], width: t == teamIdx ? 2 : 1),
            ),
            child: Column(children: [
              Text(tr('teamN', {'n': t + 1}), style: display(16, color: C.teamColors[t % 4])),
              Text('${teamScore[t]}', style: display(30)),
            ]),
          ),
      ]);

  Widget _between() {
    final color = C.teamColors[teamIdx % 4];
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(children: [
        Pill(_roundRule, color: C.yellow),
        const SizedBox(height: 6),
        Text(trg(_s, 'left', {'n': bowl.length}), style: const TextStyle(color: C.muted)),
        if (lastTurnCorrect != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(trg(_s, 'turnDone', {'n': lastTurnCorrect}), style: display(18, color: C.muted)),
          ),
        const Spacer(),
        Text(tr('teamN', {'n': teamIdx + 1}), style: display(30, color: color)),
        Text(trg(_s, 'describer'), style: display(18, color: C.muted)),
        const SizedBox(height: 10),
        AvatarImg(describer.avatar, size: 120, ring: true, ringColor: color),
        const SizedBox(height: 8),
        Text(playerName(describer), style: display(34)),
        const Spacer(),
        _scores(),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
              onPressed: _startTurn, icon: const Icon(Icons.play_arrow_rounded), label: Text(trg(_s, 'startTurn'))),
        ),
      ]),
    );
  }

  Widget _turn() {
    final color = C.teamColors[teamIdx % 4];
    final low = remaining <= 10;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        Row(children: [
          AvatarImg(describer.avatar, size: 40, ring: true, ringColor: color),
          const SizedBox(width: 8),
          Expanded(child: Text(_roundRule, style: display(16, color: C.yellow))),
          Text('$remaining', style: display(40, color: low ? C.red : C.text)),
        ]),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
              value: remaining / seconds, minHeight: 8, color: low ? C.red : color, backgroundColor: C.surface2),
        ),
        Expanded(
          child: Center(
            child: bowl.isEmpty
                ? const SizedBox()
                : Text(bowl.first, style: display(48), textAlign: TextAlign.center),
          ),
        ),
        Text(trg(_s, 'left', {'n': bowl.length}), style: const TextStyle(color: C.muted)),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
                onPressed: bowl.length < 2 ? null : _pass,
                icon: const Icon(Icons.skip_next_rounded),
                label: Text(tr('pass'))),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: C.green, foregroundColor: Colors.black),
              onPressed: _correct,
              icon: const Icon(Icons.check_rounded),
              label: Text(tr('correct')),
            ),
          ),
        ]),
      ]),
    );
  }

  Widget _roundEnd() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(children: [
        const Spacer(),
        const Text('🐟', style: TextStyle(fontSize: 90)),
        Text(trg(_s, 'roundDone', {'n': round}), style: display(36), textAlign: TextAlign.center),
        const SizedBox(height: 24),
        _scores(),
        const Spacer(),
        Pill(trg(_s, 'round${round + 1}'), color: C.yellow),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () {
              round++;
              _fillBowl();
              setState(() => phase = _Phase.between);
            },
            child: Text(trg(_s, 'startRound', {'n': round + 1})),
          ),
        ),
      ]),
    );
  }

  Widget _gameEnd() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(children: [
        const Spacer(),
        const Text('🏆', style: TextStyle(fontSize: 90)),
        Text(trg(_s, 'gameOver'), style: display(34), textAlign: TextAlign.center),
        const SizedBox(height: 24),
        _scores(),
        const Spacer(),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
              onPressed: () => finishGame(context, id, raw), child: Text(trg(_s, 'seeResults'))),
        ),
      ]),
    );
  }
}
