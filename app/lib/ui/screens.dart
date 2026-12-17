import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../core/l10n.dart';
import '../core/models.dart';
import '../core/sfx.dart';
import '../core/theme.dart';
import '../core/version.dart';
import '../games/registry.dart';
import 'players_editor.dart';
import 'widgets.dart';

// ===========================================================================
// Inicio
// ===========================================================================

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final s = state.session;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Align(
              alignment: Alignment.topRight,
              child: IconButton(
                icon: const Icon(Icons.settings_rounded, size: 30),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
              ),
            ),
            const Spacer(),
            SizedBox(
              height: 120,
              child: Stack(alignment: Alignment.center, children: [
                for (var i = 0; i < 5; i++)
                  Positioned(
                    left: 20.0 + i * 52,
                    top: i.isEven ? 0 : 30,
                    child: AvatarImg([0, 1, 15, 17, 24][i], size: 72),
                  ),
              ]),
            ),
            const SizedBox(height: 16),
            Text(tr('appName'), style: display(72, color: C.yellow), textAlign: TextAlign.center),
            Text(tr('tagline'), style: const TextStyle(color: C.muted, fontSize: 16), textAlign: TextAlign.center),
            const Spacer(),
            if (s != null) ...[
              FilledButton.icon(
                icon: const Icon(Icons.play_arrow_rounded),
                onPressed: () =>
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const SessionScreen())),
                label: Text('${tr('continueSession')} (${s.players.length})'),
              ),
              const SizedBox(height: 12),
            ],
            (s == null ? FilledButton.icon : OutlinedButton.icon)(
              icon: const Icon(Icons.celebration_rounded),
              onPressed: () async {
                if (s != null && !await confirm(context, tr('endSessionConfirm'))) return;
                if (!context.mounted) return;
                Navigator.push(context, MaterialPageRoute(builder: (_) => const SetupScreen()));
              },
              label: Text(tr('newSession')),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.people_alt_rounded),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MemoryScreen())),
              label: Text(tr('memory')),
            ),
            const SizedBox(height: 12),
          ]),
        ),
      ),
    );
  }
}

// ===========================================================================
// Nueva sesión
// ===========================================================================

class ModePicker extends StatelessWidget {
  final PlayMode value;
  final ValueChanged<PlayMode> onChanged;
  const ModePicker({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    const icons = {PlayMode.points: '🏆', PlayMode.drinks: '🍺', PlayMode.mixed: '🍻'};
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(tr('mode'), style: display(22)),
      const SizedBox(height: 8),
      for (final m in PlayMode.values)
        Card(
          color: m == value ? C.pink.withValues(alpha: 0.25) : C.surface,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: m == value ? C.pink : Colors.transparent, width: 2)),
          child: ListTile(
            leading: Text(icons[m]!, style: const TextStyle(fontSize: 30)),
            title: Text(modeName(m), style: display(20)),
            subtitle: Text(tr('mode_${m.name}_desc'), style: const TextStyle(color: C.muted)),
            onTap: () => onChanged(m),
          ),
        ),
    ]);
  }
}

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});
  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final List<Player> players = [];
  late PlayMode mode;

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    mode = state.defaultMode;
    for (var i = 0; i < 4; i++) {
      players.add(AppState.newDefaultPlayer(players));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('newSession'))),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: ListView(padding: const EdgeInsets.all(16), children: [
              PlayersEditor(players: players, onChanged: () => setState(() {})),
              const SizedBox(height: 20),
              ModePicker(value: mode, onChanged: (m) => setState(() => mode = m)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                icon: const Icon(Icons.rocket_launch_rounded),
                onPressed: players.length < kMinPlayers
                    ? null
                    : () {
                        context.read<AppState>().startSession(players, mode);
                        Navigator.pushReplacement(
                            context, MaterialPageRoute(builder: (_) => const SessionScreen()));
                      },
                label: Text(tr('start')),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

// ===========================================================================
// Sesión: lista de juegos + mini podio
// ===========================================================================

class SessionScreen extends StatelessWidget {
  const SessionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final s = state.session;
    if (s == null) return const HomeScreen();
    final top = state.ranking.take(3).toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('games')),
        actions: [
          IconButton(
            icon: const Icon(Icons.group_rounded),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SessionPlayersScreen())),
          ),
          PopupMenuButton<String>(
            onSelected: (v) async {
              if (v == 'end') {
                if (!await confirm(context, tr('endSessionConfirm'), okText: tr('endSession'))) return;
                if (!context.mounted) return;
                Navigator.pushReplacement(
                    context, MaterialPageRoute(builder: (_) => const PodiumScreen(finalPodium: true)));
              } else if (v.startsWith('mode:')) {
                state.setSessionMode(playModeFrom(v.substring(5)));
              }
            },
            itemBuilder: (c) => [
              for (final m in PlayMode.values)
                CheckedPopupMenuItem(value: 'mode:${m.name}', checked: s.mode == m, child: Text(modeName(m))),
              const PopupMenuDivider(),
              PopupMenuItem(value: 'end', child: Text(tr('endSession'))),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: CustomScrollView(slivers: [
          SliverToBoxAdapter(
            child: GestureDetector(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PodiumScreen())),
              child: Card(
                margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                color: C.surface2,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(children: [
                    const Text('🏆', style: TextStyle(fontSize: 30)),
                    const SizedBox(width: 10),
                    for (var i = 0; i < top.length; i++)
                      Expanded(
                        child: Column(children: [
                          AvatarImg(top[i].avatar,
                              size: 40, ring: i == 0 && (s.scores[top[i].id] ?? 0) > 0, ringColor: C.yellow),
                          Text(playerName(top[i]), overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                          Text('${s.scores[top[i].id] ?? 0}', style: display(16, color: C.yellow)),
                        ]),
                      ),
                    const Icon(Icons.chevron_right, color: C.muted),
                  ]),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(children: [
                Pill('${modeName(s.mode)} · ${s.players.length} ${tr('players').toLowerCase()}', color: C.cyan),
              ]),
            ),
          ),
          for (final g in GameGroup.values) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                child: Text(tr('group_${g.name}'), style: display(24, color: C.yellow)),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              sliver: SliverGrid.count(
                crossAxisCount: 2,
                childAspectRatio: 1.15,
                children: [
                  for (final def in kGames.where((d) => d.group == g)) _GameTile(def: def, players: s.players.length),
                ],
              ),
            ),
          ],
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ]),
      ),
    );
  }
}

class _GameTile extends StatelessWidget {
  final GameDef def;
  final int players;
  const _GameTile({required this.def, required this.players});

  @override
  Widget build(BuildContext context) {
    final enough = players >= def.minPlayers;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          if (!enough) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(tr('minPlayers', {'n': def.minPlayers}))));
            return;
          }
          Navigator.push(context, MaterialPageRoute(builder: (_) => def.builder()));
        },
        onLongPress: () => showDialog(
          context: context,
          builder: (c) => AlertDialog(
            title: Text('${def.emoji} ${def.name}', style: display(24)),
            content: SingleChildScrollView(child: Text(def.rules)),
            actions: [FilledButton(onPressed: () => Navigator.pop(c), child: Text(tr('close')))],
          ),
        ),
        child: Opacity(
          opacity: enough ? 1 : 0.4,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(def.emoji, style: const TextStyle(fontSize: 34)),
              const Spacer(),
              Text(def.name, style: display(19), maxLines: 2),
              const SizedBox(height: 2),
              Text(def.desc,
                  style: const TextStyle(color: C.muted, fontSize: 12), maxLines: 2, overflow: TextOverflow.ellipsis),
            ]),
          ),
        ),
      ),
    );
  }
}

class SessionPlayersScreen extends StatelessWidget {
  const SessionPlayersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final s = state.session!;
    return Scaffold(
      appBar: AppBar(title: Text(tr('sessionPlayers'))),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          PlayersEditor(players: s.players, confirmRemove: true, onChanged: state.sessionPlayersChanged),
        ]),
      ),
    );
  }
}

// ===========================================================================
// Podio
// ===========================================================================

class PodiumScreen extends StatefulWidget {
  final bool finalPodium;
  const PodiumScreen({super.key, this.finalPodium = false});
  @override
  State<PodiumScreen> createState() => _PodiumScreenState();
}

class _PodiumScreenState extends State<PodiumScreen> with SingleTickerProviderStateMixin {
  late final AnimationController anim =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..forward();

  @override
  void initState() {
    super.initState();
    if (widget.finalPodium) Sfx.play('win');
  }

  @override
  void dispose() {
    anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final s = state.session;
    if (s == null) return const HomeScreen();
    final ranking = state.ranking;
    Widget block(int pos, double height, Color color) {
      if (pos >= ranking.length) return const Expanded(child: SizedBox());
      final p = ranking[pos];
      return Expanded(
        child: AnimatedBuilder(
          animation: anim,
          builder: (c, _) {
            final t = Curves.elasticOut.transform((anim.value * 1.2 - pos * 0.1).clamp(0.0, 1.0));
            return Column(mainAxisAlignment: MainAxisAlignment.end, children: [
              Transform.scale(scale: t, child: AvatarImg(p.avatar, size: pos == 0 ? 92 : 72, ring: pos == 0)),
              const SizedBox(height: 4),
              Text(playerName(p), style: display(16), overflow: TextOverflow.ellipsis),
              Text('${s.scores[p.id] ?? 0} ${tr('pts')}', style: display(18, color: C.yellow)),
              const SizedBox(height: 6),
              Container(
                height: height * t,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
                ),
                alignment: Alignment.topCenter,
                padding: const EdgeInsets.only(top: 8),
                child: Text('${pos + 1}', style: display(34, color: Colors.black54)),
              ),
            ]);
          },
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.finalPodium ? tr('finalPodium') : tr('podium')),
        automaticallyImplyLeading: !widget.finalPodium,
      ),
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              height: 300,
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                block(1, 120, const Color(0xFFC0C8D8)),
                block(0, 170, C.yellow),
                block(2, 85, const Color(0xFFE08D4F)),
              ]),
            ),
          ),
          Text(tr('gamesPlayed', {'n': s.history.length}), style: const TextStyle(color: C.muted)),
          Expanded(
            child: ListView(padding: const EdgeInsets.all(12), children: [
              for (var i = 3; i < ranking.length; i++)
                ListTile(
                  leading: Row(mainAxisSize: MainAxisSize.min, children: [
                    SizedBox(width: 28, child: Text('${i + 1}', style: display(18, color: C.muted))),
                    AvatarImg(ranking[i].avatar, size: 40),
                  ]),
                  title: Text(playerName(ranking[i])),
                  trailing: Text('${s.scores[ranking[i].id] ?? 0}', style: display(20, color: C.yellow)),
                ),
            ]),
          ),
          if (widget.finalPodium)
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    state.endSession();
                    Navigator.of(context).popUntil((r) => r.isFirst);
                  },
                  child: Text(tr('done')),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

// ===========================================================================
// Memoria de jugadores
// ===========================================================================

class MemoryScreen extends StatelessWidget {
  const MemoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text(tr('memory'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final n = await editName(context, '');
          if (n == null || n.trim().isEmpty || !context.mounted) return;
          final a = await pickAvatar(context, taken: {}, current: null);
          state.addMemory(n, a ?? rng.nextInt(kAvatarCount));
        },
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: Text(tr('addPlayer')),
      ),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Text(state.memory.isEmpty ? tr('memoryEmpty') : tr('memoryHint'),
              style: const TextStyle(color: C.muted)),
          const SizedBox(height: 12),
          for (final m in state.memory)
            Card(
              child: ListTile(
                leading: GestureDetector(
                  onTap: () async {
                    final a = await pickAvatar(context, taken: {}, current: m.avatar);
                    if (a != null) state.updateMemory(m, avatar: a);
                  },
                  child: AvatarImg(m.avatar, size: 48),
                ),
                title: Text(m.name, style: display(20)),
                onTap: () async {
                  final n = await editName(context, m.name);
                  if (n != null && n.trim().isNotEmpty) state.updateMemory(m, name: n);
                },
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, color: C.red),
                  onPressed: () async {
                    if (await confirm(context, tr('deleteConfirm', {'name': m.name}), okText: tr('delete'))) {
                      state.deleteMemory(m);
                    }
                  },
                ),
              ),
            ),
          const SizedBox(height: 80),
        ]),
      ),
    );
  }
}

// ===========================================================================
// Ajustes
// ===========================================================================

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text(tr('settings'))),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          ChoiceRow<String>(
            label: tr('language'),
            options: const ['es', 'en'],
            value: state.lang,
            labelOf: (l) => l == 'es' ? '🇪🇸 Español' : '🇺🇸 English',
            onChanged: state.setLang,
          ),
          const SizedBox(height: 8),
          SwitchRow(label: tr('sound'), value: state.sound, onChanged: state.setSound),
          SwitchRow(
              label: tr('invertTilt'),
              desc: tr('invertTiltDesc'),
              value: state.invertTilt,
              onChanged: state.setInvertTilt),
          const SizedBox(height: 16),
          ModePicker(value: state.mode, onChanged: (m) {
            state.setDefaultMode(m);
            if (state.session != null) state.setSessionMode(m);
          }),
          const SizedBox(height: 24),
          Text(tr('about'), style: display(18, color: C.muted)),
          const SizedBox(height: 6),
          Text(tr('aboutText'), style: const TextStyle(color: C.muted, fontSize: 13)),
          const SizedBox(height: 6),
          Text('Juerga v$kAppVersion', style: const TextStyle(color: C.muted, fontSize: 13)),
        ]),
      ),
    );
  }
}
