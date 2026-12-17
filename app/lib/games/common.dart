import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../core/l10n.dart';
import '../core/models.dart';
import '../core/scoring.dart';
import '../core/sfx.dart';
import '../core/theme.dart';
import '../ui/widgets.dart';
import 'registry.dart';

export '../core/app_state.dart';
export '../core/content.dart';
export '../core/l10n.dart';
export '../core/models.dart';
export '../core/sfx.dart';
export '../core/theme.dart';
export '../ui/widgets.dart';

// ---------------------------------------------------------------------------
// Modo de juego y castigos
// ---------------------------------------------------------------------------

PlayMode get currentMode => AppState.modeStatic;
bool get drinksOn => currentMode != PlayMode.points;
bool get penaltyPointsOn => currentMode != PlayMode.drinks;

/// Aplica un castigo de [n] a [playerId] en la puntuación cruda del juego y
/// devuelve el texto a mostrar según el modo:
///  - Puntos: "−n pts" (resta en el juego)
///  - Bebida: "Bebe n tragos" (no resta)
///  - Mixto: las dos cosas
String penalize(Map<String, num> raw, String playerId, [int n = 1]) {
  if (penaltyPointsOn) raw[playerId] = (raw[playerId] ?? 0) - n;
  return penaltyText(n);
}

String penaltyText([int n = 1]) {
  final drink = n == 1 ? tr('drink1') : tr('drinkN', {'n': n});
  final pts = tr('minusPts', {'n': n});
  switch (currentMode) {
    case PlayMode.points:
      return pts;
    case PlayMode.drinks:
      return '🍺 $drink';
    case PlayMode.mixed:
      return '🍺 $drink · $pts';
  }
}

void award(Map<String, num> raw, String playerId, [num n = 1]) => raw[playerId] = (raw[playerId] ?? 0) + n;

List<Player> sessionPlayers(BuildContext context) => context.read<AppState>().session?.players ?? [];

// ---------------------------------------------------------------------------
// Equipos
// ---------------------------------------------------------------------------

List<List<Player>> makeTeams(List<Player> players, int n) {
  final shuffled = [...players]..shuffle(rng);
  final teams = List.generate(n, (_) => <Player>[]);
  for (var i = 0; i < shuffled.length; i++) {
    teams[i % n].add(shuffled[i]);
  }
  return teams;
}

class TeamsPreview extends StatelessWidget {
  final List<List<Player>> teams;
  final VoidCallback onShuffle;
  const TeamsPreview({super.key, required this.teams, required this.onShuffle});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (var t = 0; t < teams.length; t++)
        Card(
          color: C.teamColors[t % 4].withValues(alpha: 0.15),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tr('teamN', {'n': t + 1}), style: display(18, color: C.teamColors[t % 4])),
              const SizedBox(height: 6),
              Wrap(spacing: 10, runSpacing: 6, children: [
                for (final p in teams[t]) PlayerBadge(p, size: 28),
              ]),
            ]),
          ),
        ),
      TextButton.icon(onPressed: onShuffle, icon: const Icon(Icons.shuffle), label: Text(tr('shuffleTeams'))),
    ]);
  }
}

// ---------------------------------------------------------------------------
// Armazón común de un juego
// ---------------------------------------------------------------------------

/// Scaffold común: título, reglas, marcador del juego y menú para terminar.
/// [raw] es la puntuación cruda del juego (más alto = mejor). Al terminar se
/// normaliza a puntos de sesión.
class GameShell extends StatelessWidget {
  final String gameId;
  final Widget body;
  final Map<String, num> raw;
  final bool showScore;
  final bool canFinish;
  final List<Widget> extraActions;
  final Color? background;
  const GameShell({
    super.key,
    required this.gameId,
    required this.body,
    required this.raw,
    this.showScore = true,
    this.canFinish = true,
    this.extraActions = const [],
    this.background,
  });

  @override
  Widget build(BuildContext context) {
    final def = gameById(gameId);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await gameMenu(context, gameId, raw, canFinish: canFinish);
      },
      child: Scaffold(
        backgroundColor: background,
        appBar: AppBar(
          title: Text('${def.emoji} ${def.name}'),
          leading: IconButton(
              icon: const Icon(Icons.close), onPressed: () => gameMenu(context, gameId, raw, canFinish: canFinish)),
          actions: [
            ...extraActions,
            if (showScore)
              IconButton(icon: const Icon(Icons.leaderboard_rounded), onPressed: () => showLocalScore(context, raw)),
            IconButton(icon: const Icon(Icons.help_outline_rounded), onPressed: () => showRules(context, def)),
          ],
        ),
        body: SafeArea(child: body),
      ),
    );
  }
}

Future<void> showRules(BuildContext context, GameDef def) => showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('${def.emoji} ${def.name}', style: display(26)),
        content: SingleChildScrollView(child: Text(def.rules, style: const TextStyle(fontSize: 16, height: 1.4))),
        actions: [FilledButton(onPressed: () => Navigator.pop(c), child: Text(tr('close')))],
      ),
    );

void showLocalScore(BuildContext context, Map<String, num> raw) {
  final players = [...sessionPlayers(context)];
  players.sort((a, b) => (raw[b.id] ?? 0).compareTo(raw[a.id] ?? 0));
  showModalBottomSheet(
    context: context,
    backgroundColor: C.surface,
    builder: (c) => SafeArea(
      child: ListView(padding: const EdgeInsets.all(16), shrinkWrap: true, children: [
        Text(tr('score'), style: display(26), textAlign: TextAlign.center),
        const SizedBox(height: 8),
        for (final p in players)
          ListTile(
            leading: AvatarImg(p.avatar, size: 40),
            title: Text(playerName(p)),
            trailing: Text(_fmt(raw[p.id] ?? 0), style: display(22, color: C.yellow)),
          ),
      ]),
    ),
  );
}

String _fmt(num n) => n == n.roundToDouble() ? n.toInt().toString() : n.toStringAsFixed(2);

/// Menú de salida: terminar y puntuar o salir sin puntuar.
Future<void> gameMenu(BuildContext context, String gameId, Map<String, num> raw, {bool canFinish = true}) async {
  final choice = await showModalBottomSheet<String>(
    context: context,
    backgroundColor: C.surface,
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (canFinish)
            FilledButton.icon(
                onPressed: () => Navigator.pop(c, 'finish'),
                icon: const Icon(Icons.emoji_events),
                label: Text(tr('finishGame'))),
          const SizedBox(height: 10),
          OutlinedButton.icon(
              onPressed: () => Navigator.pop(c, 'quit'), icon: const Icon(Icons.exit_to_app), label: Text(tr('quitGame'))),
          const SizedBox(height: 10),
          TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('cancel'))),
        ]),
      ),
    ),
  );
  if (!context.mounted) return;
  if (choice == 'finish') {
    finishGame(context, gameId, raw);
  } else if (choice == 'quit') {
    Navigator.of(context).pop();
  }
}

/// Termina el juego: muestra resultados y deja sumar al podio.
void finishGame(BuildContext context, String gameId, Map<String, num> raw) {
  Navigator.of(context).pushReplacement(MaterialPageRoute(
    builder: (_) => GameResultsScreen(gameId: gameId, raw: Map.of(raw)),
  ));
}

class GameResultsScreen extends StatelessWidget {
  final String gameId;
  final Map<String, num> raw;
  const GameResultsScreen({super.key, required this.gameId, required this.raw});

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    final def = gameById(gameId);
    final players = [...state.session?.players ?? <Player>[]];
    final noPoints = def.drinking && currentMode == PlayMode.drinks;
    final full = {for (final p in players) p.id: raw[p.id] ?? 0};
    final preview = noPoints ? <String, int>{} : _previewPoints(full);
    players.sort((a, b) => (full[b.id]!).compareTo(full[a.id]!));
    final allTied = full.values.toSet().length <= 1;

    return Scaffold(
      appBar: AppBar(title: Text('${def.emoji} ${tr('results')}'), automaticallyImplyLeading: false),
      body: SafeArea(
        child: Column(children: [
          if (noPoints)
            Padding(padding: const EdgeInsets.all(16), child: Pill(tr('noPointsDrinkMode'), color: C.yellow)),
          if (!noPoints && allTied)
            Padding(padding: const EdgeInsets.all(16), child: Pill(tr('allTied'), color: C.yellow)),
          Expanded(
            child: ListView(padding: const EdgeInsets.symmetric(horizontal: 12), children: [
              for (var i = 0; i < players.length; i++)
                Card(
                  child: ListTile(
                    leading: Row(mainAxisSize: MainAxisSize.min, children: [
                      SizedBox(width: 28, child: Text('${i + 1}', style: display(20, color: C.muted))),
                      AvatarImg(players[i].avatar, size: 44),
                    ]),
                    title: Text(playerName(players[i]), style: display(20)),
                    subtitle: Text('${def.drinking ? tr('penaltyCounter') : tr('score')}: ${_fmt(full[players[i].id]!.abs())}'),
                    trailing: noPoints
                        ? null
                        : Text(_signed(preview[players[i].id] ?? 0),
                            style: display(26,
                                color: (preview[players[i].id] ?? 0) > 0
                                    ? C.green
                                    : (preview[players[i].id] ?? 0) < 0
                                        ? C.red
                                        : C.muted)),
                  ),
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Expanded(
                  child: OutlinedButton(onPressed: () => Navigator.pop(context), child: Text(tr('discard')))),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  icon: const Icon(Icons.emoji_events),
                  onPressed: () {
                    if (!noPoints) state.applyResult(gameId, full);
                    Sfx.play('win');
                    Navigator.pop(context);
                  },
                  label: Text(noPoints ? tr('done') : tr('applyPoints')),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  Map<String, int> _previewPoints(Map<String, num> full) {
    // Misma cuenta que AppState.applyResult, sin aplicarla.
    return rankPoints(full);
  }
}

String _signed(int v) => v > 0 ? '+$v' : '$v';
