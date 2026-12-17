import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'common.dart';

/// Motor común de los juegos de palabras por turnos con tiempo
/// (charadas, mímica y tabú): configuración, equipos, rotación de turnos y
/// resumen corregible de cada turno. La pantalla del turno la pone cada juego.

const Strings _s = {
  'es': {
    'startTurn': 'Empezar turno',
    'turnSummary': 'Resumen del turno',
    'tapToFix': 'Toca una palabra para corregirla',
    'confirm': 'Confirmar',
    'nothing': 'Ni una. Vergonzoso.',
    'correctN': '{n} aciertos',
    'whoGuessed': '¿Quién adivinó?',
    'forbidden': 'Prohibida',
    'endTurn': 'Terminar turno',
    'noCategories': 'Elige al menos una categoría',
    'mode': 'Modo',
    'passed': 'Pasada',
    'difficulty': 'Dificultad',
    'diff_easy': 'Fácil (una palabra)',
    'diff_medium': 'Media (2 o 3 palabras)',
    'diff_hard': 'Difícil (frases largas)',
    'allowPass': 'Se puede pasar',
    'allowPassDesc': 'Si está apagado, hay que actuar cada palabra hasta que la adivinen',
    'noWords': 'No hay palabras con esa combinación',
  },
  'en': {
    'startTurn': 'Start turn',
    'turnSummary': 'Turn summary',
    'tapToFix': 'Tap a word to fix it',
    'confirm': 'Confirm',
    'nothing': 'Zero. Shameful.',
    'correctN': '{n} correct',
    'whoGuessed': 'Who guessed it?',
    'forbidden': 'Forbidden',
    'endTurn': 'End turn',
    'noCategories': 'Pick at least one category',
    'mode': 'Mode',
    'passed': 'Passed',
    'difficulty': 'Difficulty',
    'diff_easy': 'Easy (one word)',
    'diff_medium': 'Medium (2 or 3 words)',
    'diff_hard': 'Hard (long phrases)',
    'allowPass': 'Passing allowed',
    'allowPassDesc': 'If off, you must act out every word until they get it',
    'noWords': 'No words for that combination',
  },
};

class WordItem {
  final String text;
  final List<String> forbidden;
  final String? category;
  const WordItem(this.text, {this.forbidden = const [], this.category});
}

enum EntryStatus { correct, passed, forbidden }

class TurnEntry {
  final WordItem item;
  EntryStatus status;
  String? guesserId;
  TurnEntry(this.item, this.status, {this.guesserId});
}

class TurnArgs {
  final Player actor;
  final List<Player> guessers;
  final bool individual;
  final int seconds;
  final WordItem Function() draw;
  final Color color;
  final String? teamLabel;
  final bool allowPass;
  const TurnArgs({
    this.allowPass = true,
    required this.actor,
    required this.guessers,
    required this.individual,
    required this.seconds,
    required this.draw,
    required this.color,
    this.teamLabel,
  });
}

class WordTurnGame extends StatefulWidget {
  final String gameId;
  final String contentFile;
  final bool hasCategories;
  final bool needsGuesser;
  final bool hasForbidden;
  final bool privateTurn;
  final bool hasDifficulty;
  final bool hasPassOption;
  final Widget Function(TurnArgs) turnBuilder;
  const WordTurnGame({
    super.key,
    this.hasDifficulty = false,
    this.hasPassOption = false,
    required this.gameId,
    required this.contentFile,
    required this.hasCategories,
    required this.needsGuesser,
    required this.hasForbidden,
    required this.privateTurn,
    required this.turnBuilder,
  });

  @override
  State<WordTurnGame> createState() => _WordTurnGameState();
}

enum _Phase { loading, config, between, gate, summary }

class _WordTurnGameState extends State<WordTurnGame> {
  final raw = <String, num>{};
  _Phase phase = _Phase.loading;
  List<Category> cats = [];
  List<WordItem> cards = [];
  Set<String> selected = {};
  int seconds = 60;
  Set<String> diffs = {'easy', 'medium', 'hard'};
  bool allowPass = true;
  bool teamsMode = false;
  int numTeams = 2;
  List<Player> order = [];
  List<List<Player>> teams = [];
  List<int> memberIdx = [];
  List<int> teamScore = [];
  int turnIdx = 0;
  int teamIdx = 0;
  List<TurnEntry> entries = [];
  Player? lastActor;
  int lastTeam = 0;

  bool get canTeams => order.length >= 4;
  int get maxTeams => (order.length ~/ 2).clamp(2, 4);

  @override
  void initState() {
    super.initState();
    order = [...sessionPlayers(context)];
    turnIdx = order.isEmpty ? 0 : rng.nextInt(order.length);
    final cfg = context.read<AppState>().configFor(widget.gameId);
    seconds = cfg['time'] ?? 60;
    diffs = ((cfg['diffs'] as List?)?.cast<String>().toSet() ?? {'easy', 'medium', 'hard'});
    if (diffs.isEmpty) diffs = {'easy', 'medium', 'hard'};
    allowPass = cfg['allowPass'] ?? true;
    teamsMode = (cfg['teams'] ?? false) && canTeams;
    numTeams = ((cfg['numTeams'] ?? 2) as int).clamp(2, maxTeams);
    teams = makeTeams(order, numTeams);
    _load(cfg);
  }

  Future<void> _load(Map<String, dynamic> cfg) async {
    if (widget.hasCategories) {
      cats = await Content.categories(widget.contentFile);
      final saved = (cfg['cats'] as List?)?.cast<String>().toSet();
      final ids = cats.map((c) => c.id).toSet();
      selected = saved == null ? ids : saved.intersection(ids);
    } else {
      final d = await Content.load(widget.contentFile);
      cards = (d['cards'] as List)
          .map((e) => WordItem(e['word'].toString(),
              forbidden: (e['forbidden'] as List).map((f) => f.toString()).toList()))
          .toList();
    }
    if (mounted) setState(() => phase = _Phase.config);
  }

  /// Dificultad por número de palabras: 1 fácil, 2-3 media, 4 o más difícil.
  static String difficultyOf(String text) {
    final n = text.trim().split(RegExp(r'\s+')).length;
    return n <= 1 ? 'easy' : (n <= 3 ? 'medium' : 'hard');
  }

  /// Índices permitidos por categoría según la dificultad elegida.
  Map<String, List<int>> get _allowed => {
        for (final c in cats)
          if (selected.contains(c.id))
            c.id: [
              for (var i = 0; i < c.words.length; i++)
                if (!widget.hasDifficulty || diffs.contains(difficultyOf(c.words[i]))) i
            ],
      };

  bool get _hasWords => !widget.hasCategories || _allowed.values.any((l) => l.isNotEmpty);

  WordItem _draw() {
    final state = context.read<AppState>();
    if (widget.hasCategories && widget.hasDifficulty) {
      final byId = {for (final c in cats) c.id: c};
      final allowed = _allowed..removeWhere((_, l) => l.isEmpty);
      final key = '${widget.gameId}:${(diffs.toList()..sort()).join('+')}';
      final (catId, j) = state.drawFromCategories(key, {for (final e in allowed.entries) e.key: e.value.length});
      final c = byId[catId]!;
      return WordItem(c.words[allowed[catId]![j]], category: '${c.icon} ${c.name}');
    }
    if (widget.hasCategories) {
      final byId = {for (final c in cats) c.id: c};
      final (catId, i) = state.drawFromCategories(widget.gameId, {
        for (final id in selected)
          if (byId[id] != null) id: byId[id]!.words.length,
      });
      final c = byId[catId]!;
      return WordItem(c.words[i], category: '${c.icon} ${c.name}');
    }
    return cards[state.draw(widget.gameId, cards.length)];
  }

  Player get actor {
    if (teamsMode) {
      final t = teams[teamIdx];
      return t[memberIdx[teamIdx] % t.length];
    }
    return order[turnIdx % order.length];
  }

  void _start() {
    context.read<AppState>().saveConfig(widget.gameId, {
      'cats': selected.toList(),
      'time': seconds,
      'diffs': diffs.toList(),
      'allowPass': allowPass,
      'teams': teamsMode,
      'numTeams': numTeams,
    });
    if (teamsMode) {
      memberIdx = [for (final t in teams) rng.nextInt(t.length)];
      teamScore = List.filled(teams.length, 0);
      teamIdx = rng.nextInt(teams.length);
    }
    setState(() => phase = _Phase.between);
  }

  Future<void> _startTurn() async {
    final a = actor;
    final args = TurnArgs(
      actor: a,
      guessers: teamsMode ? teams[teamIdx].where((p) => p.id != a.id).toList() : order.where((p) => p.id != a.id).toList(),
      individual: !teamsMode,
      seconds: seconds,
      draw: _draw,
      color: teamsMode ? C.teamColors[teamIdx % 4] : C.pink,
      teamLabel: teamsMode ? tr('teamN', {'n': teamIdx + 1}) : null,
      allowPass: !widget.hasPassOption || allowPass,
    );
    final res = await Navigator.of(context).push<List<TurnEntry>>(
      MaterialPageRoute(builder: (_) => widget.turnBuilder(args)),
    );
    if (!mounted) return;
    setState(() {
      entries = res ?? [];
      lastActor = a;
      lastTeam = teamIdx;
      phase = _Phase.summary;
    });
  }

  Future<void> _cycle(TurnEntry e) async {
    final order = [
      EntryStatus.correct,
      EntryStatus.passed,
      if (widget.hasForbidden) EntryStatus.forbidden,
    ];
    final next = order[(order.indexOf(e.status) + 1) % order.length];
    if (next == EntryStatus.correct && widget.needsGuesser && !teamsMode) {
      final pick = await pickPlayers(context,
          players: this.order.where((p) => p.id != lastActor!.id).toList(), title: trg(_s, 'whoGuessed'));
      if (pick == null || pick.isEmpty) return;
      e.guesserId = pick.first.id;
    }
    if (next != EntryStatus.correct) e.guesserId = null;
    setState(() => e.status = next);
  }

  void _confirmTurn() {
    final a = lastActor!;
    for (final e in entries) {
      switch (e.status) {
        case EntryStatus.correct:
          if (teamsMode) {
            for (final p in teams[lastTeam]) {
              award(raw, p.id);
            }
            teamScore[lastTeam]++;
          } else {
            award(raw, a.id);
            if (e.guesserId != null) award(raw, e.guesserId!);
          }
        case EntryStatus.forbidden:
          penalize(raw, a.id);
        case EntryStatus.passed:
          break;
      }
    }
    if (teamsMode) {
      memberIdx[teamIdx]++;
      teamIdx = (teamIdx + 1) % teams.length;
    } else {
      turnIdx++;
    }
    setState(() => phase = _Phase.between);
  }

  // ------------------------------------------------------------------ UI
  @override
  Widget build(BuildContext context) {
    return GameShell(
      gameId: widget.gameId,
      raw: raw,
      canFinish: phase == _Phase.between,
      body: switch (phase) {
        _Phase.loading => const LoadingView(),
        _Phase.config => _config(),
        _Phase.between => _between(),
        _Phase.gate => PassPhone(player: actor, onReady: () {
            setState(() => phase = _Phase.between);
            _startTurn();
          }),
        _Phase.summary => _summary(),
      },
    );
  }

  Widget _config() {
    return Column(children: [
      Expanded(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          if (widget.hasCategories)
            CategoryPicker(
              categories: [for (final c in cats) (id: c.id, name: c.name, icon: c.icon)],
              selected: selected,
              onChanged: (s) => setState(() => selected = s),
            ),
          ChoiceRow<int>(
            label: tr('time'),
            options: const [30, 45, 60, 90, 120, 180, 240, 300],
            value: seconds,
            labelOf: (v) => v >= 120 && v % 60 == 0 ? '${v ~/ 60} min' : tr('seconds', {'n': v}),
            onChanged: (v) => setState(() => seconds = v),
          ),
          if (widget.hasDifficulty) ...[
            Text(trg(_s, 'difficulty'), style: display(18, color: C.muted)),
            const SizedBox(height: 6),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final d in const ['easy', 'medium', 'hard'])
                FilterChip(
                  label: Text(trg(_s, 'diff_$d')),
                  selected: diffs.contains(d),
                  onSelected: (v) => setState(() {
                    final n = {...diffs};
                    v ? n.add(d) : n.remove(d);
                    if (n.isNotEmpty) diffs = n;
                  }),
                ),
            ]),
            const SizedBox(height: 8),
          ],
          if (widget.hasPassOption)
            SwitchRow(
              label: trg(_s, 'allowPass'),
              desc: trg(_s, 'allowPassDesc'),
              value: allowPass,
              onChanged: (v) => setState(() => allowPass = v),
            ),
          if (canTeams) ...[
            ChoiceRow<bool>(
              label: trg(_s, 'mode'),
              options: const [false, true],
              value: teamsMode,
              labelOf: (v) => v ? tr('teams') : tr('individual'),
              onChanged: (v) => setState(() => teamsMode = v),
            ),
            if (teamsMode) ...[
              StepperRow(
                label: tr('numTeams'),
                value: numTeams,
                min: 2,
                max: maxTeams,
                onChanged: (v) => setState(() {
                  numTeams = v;
                  teams = makeTeams(order, numTeams);
                }),
              ),
              TeamsPreview(teams: teams, onShuffle: () => setState(() => teams = makeTeams(order, numTeams))),
            ],
          ],
        ]),
      ),
      Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: widget.hasCategories && (selected.isEmpty || !_hasWords) ? null : _start,
            child: Text(widget.hasCategories && selected.isEmpty
                ? trg(_s, 'noCategories')
                : !_hasWords
                    ? trg(_s, 'noWords')
                    : tr('start')),
          ),
        ),
      ),
    ]);
  }

  Widget _scoreboard() {
    if (teamsMode) {
      return Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.center, children: [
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
    }
    final sorted = [...order]..sort((a, b) => (raw[b.id] ?? 0).compareTo(raw[a.id] ?? 0));
    return Wrap(spacing: 12, runSpacing: 10, alignment: WrapAlignment.center, children: [
      for (final p in sorted.take(8))
        Column(mainAxisSize: MainAxisSize.min, children: [
          AvatarImg(p.avatar, size: 36),
          Text('${(raw[p.id] ?? 0).toInt()}', style: display(16, color: C.yellow)),
        ]),
    ]);
  }

  Widget _between() {
    final a = actor;
    final color = teamsMode ? C.teamColors[teamIdx % 4] : C.pink;
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(children: [
        const Spacer(),
        if (teamsMode) Text(tr('teamN', {'n': teamIdx + 1}), style: display(28, color: color)),
        Text(tr('turnOf'), style: display(20, color: C.muted)),
        const SizedBox(height: 12),
        AvatarImg(a.avatar, size: 130, ring: true, ringColor: color),
        const SizedBox(height: 10),
        Text(playerName(a), style: display(38), textAlign: TextAlign.center),
        const Spacer(),
        _scoreboard(),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            icon: const Icon(Icons.play_arrow_rounded),
            onPressed: () {
              if (widget.privateTurn) {
                setState(() => phase = _Phase.gate);
              } else {
                _startTurn();
              }
            },
            label: Text(trg(_s, 'startTurn')),
          ),
        ),
      ]),
    );
  }

  Widget _summary() {
    final correct = entries.where((e) => e.status == EntryStatus.correct).length;
    final byId = {for (final p in order) p.id: p};
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Column(children: [
          Text(trg(_s, 'turnSummary'), style: display(26)),
          const SizedBox(height: 6),
          PlayerBadge(lastActor!, size: 36),
          const SizedBox(height: 6),
          Pill(trg(_s, 'correctN', {'n': correct}), color: C.green),
          if (entries.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(trg(_s, 'tapToFix'), style: const TextStyle(color: C.muted)),
            ),
        ]),
      ),
      Expanded(
        child: entries.isEmpty
            ? Center(child: Text(trg(_s, 'nothing'), style: display(22, color: C.muted)))
            : ListView(padding: const EdgeInsets.symmetric(horizontal: 12), children: [
                for (final e in entries)
                  Card(
                    color: switch (e.status) {
                      EntryStatus.correct => C.green.withValues(alpha: 0.15),
                      EntryStatus.passed => C.surface,
                      EntryStatus.forbidden => C.red.withValues(alpha: 0.18),
                    },
                    child: ListTile(
                      onTap: () => _cycle(e),
                      leading: Icon(
                        switch (e.status) {
                          EntryStatus.correct => Icons.check_circle_rounded,
                          EntryStatus.passed => Icons.skip_next_rounded,
                          EntryStatus.forbidden => Icons.block_rounded,
                        },
                        color: switch (e.status) {
                          EntryStatus.correct => C.green,
                          EntryStatus.passed => C.muted,
                          EntryStatus.forbidden => C.red,
                        },
                      ),
                      title: Text(e.item.text, style: display(20)),
                      subtitle: e.status == EntryStatus.forbidden
                          ? Text(penaltyText(1), style: const TextStyle(color: C.yellow))
                          : e.status == EntryStatus.passed
                              ? Text(trg(_s, 'passed'), style: const TextStyle(color: C.muted))
                              : null,
                      trailing: e.guesserId != null && byId[e.guesserId] != null
                          ? AvatarImg(byId[e.guesserId]!.avatar, size: 34)
                          : null,
                    ),
                  ),
              ]),
      ),
      Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton(onPressed: _confirmTurn, child: Text(trg(_s, 'confirm'))),
        ),
      ),
    ]);
  }
}

// ===========================================================================
// Pantalla de turno en vertical con botones (mímica y tabú)
// ===========================================================================

class CardTurn extends StatefulWidget {
  final TurnArgs args;
  final bool showForbidden;
  final bool needsGuesser;
  const CardTurn({super.key, required this.args, required this.showForbidden, required this.needsGuesser});

  @override
  State<CardTurn> createState() => _CardTurnState();
}

class _CardTurnState extends State<CardTurn> {
  final entries = <TurnEntry>[];
  late WordItem current;
  late int remaining = widget.args.seconds;
  int countdown = 3;
  bool paused = false;
  bool over = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    current = widget.args.draw();
    Sfx.play('tick');
    _timer = Timer.periodic(const Duration(seconds: 1), _onTick);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _onTick(Timer t) {
    if (!mounted || paused || over) return;
    if (countdown > 0) {
      setState(() => countdown--);
      Sfx.play(countdown == 0 ? 'go' : 'tick');
      return;
    }
    setState(() => remaining--);
    if (remaining <= 5 && remaining > 0) Sfx.play('tick');
    if (remaining <= 0) _timeUp();
  }

  void _timeUp() {
    over = true;
    _timer?.cancel();
    Sfx.play('buzzer');
    Sfx.vibrate(heavy: true);
    setState(() {});
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (mounted) Navigator.of(context).pop(entries);
    });
  }

  void _endEarly() {
    if (over) return;
    over = true;
    _timer?.cancel();
    Navigator.of(context).pop(entries);
  }

  Future<void> _correct() async {
    if (over || countdown > 0) return;
    String? guesser;
    if (widget.needsGuesser && widget.args.individual) {
      paused = true;
      final pick = await pickPlayers(context, players: widget.args.guessers, title: trg(_s, 'whoGuessed'));
      paused = false;
      if (!mounted || over || pick == null || pick.isEmpty) return;
      guesser = pick.first.id;
    }
    entries.add(TurnEntry(current, EntryStatus.correct, guesserId: guesser));
    Sfx.play('correct');
    Sfx.vibrate();
    setState(() => current = widget.args.draw());
  }

  void _pass() {
    if (over || countdown > 0) return;
    entries.add(TurnEntry(current, EntryStatus.passed));
    Sfx.play('flip');
    setState(() => current = widget.args.draw());
  }

  void _forbidden() {
    if (over || countdown > 0) return;
    entries.add(TurnEntry(current, EntryStatus.forbidden));
    Sfx.play('wrong');
    Sfx.vibrate(heavy: true);
    setState(() => current = widget.args.draw());
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.args;
    final low = remaining <= 10;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _endEarly();
      },
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              Row(children: [
                AvatarImg(a.actor.avatar, size: 40, ring: true, ringColor: a.color),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(a.teamLabel ?? playerName(a.actor),
                      style: display(18, color: a.color), overflow: TextOverflow.ellipsis),
                ),
                Text('$remaining', style: display(40, color: low ? C.red : C.text)),
                IconButton(
                    onPressed: _endEarly, tooltip: trg(_s, 'endTurn'), icon: const Icon(Icons.stop_circle_outlined)),
              ]),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: remaining / a.seconds,
                  minHeight: 8,
                  color: low ? C.red : a.color,
                  backgroundColor: C.surface2,
                ),
              ),
              Expanded(
                child: Center(
                  child: over
                      ? Text(tr('timeUp'), style: display(64, color: C.orange))
                      : countdown > 0
                          ? Text('$countdown', style: display(120, color: C.yellow))
                          : SingleChildScrollView(child: _card()),
                ),
              ),
              Pill(trg(_s, 'correctN', {'n': entries.where((e) => e.status == EntryStatus.correct).length}),
                  color: C.green),
              const SizedBox(height: 12),
              Row(children: [
                if (widget.args.allowPass)
                  Expanded(
                    child: OutlinedButton.icon(
                        onPressed: _pass, icon: const Icon(Icons.skip_next_rounded), label: Text(tr('pass'))),
                  ),
                if (widget.showForbidden) ...[
                  if (widget.args.allowPass) const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: C.red),
                      onPressed: _forbidden,
                      icon: const Icon(Icons.block_rounded),
                      label: Text(trg(_s, 'forbidden')),
                    ),
                  ),
                ],
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: C.green, foregroundColor: Colors.black),
                    onPressed: _correct,
                    icon: const Icon(Icons.check_rounded),
                    label: Text(tr('correct')),
                  ),
                ),
              ]),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _card() {
    return Column(mainAxisSize: MainAxisSize.min, children: [
      if (current.category != null)
        Text(current.category!, style: display(18, color: C.muted), textAlign: TextAlign.center),
      const SizedBox(height: 10),
      Text(current.text, style: display(46), textAlign: TextAlign.center),
      if (widget.showForbidden && current.forbidden.isNotEmpty) ...[
        const SizedBox(height: 20),
        Card(
          color: C.red.withValues(alpha: 0.15),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
            child: Column(children: [
              for (final f in current.forbidden)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Text('🚫 $f', style: display(22, color: const Color(0xFFFF9C9C))),
                ),
            ]),
          ),
        ),
      ],
    ]);
  }
}
