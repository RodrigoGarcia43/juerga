import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../core/l10n.dart';
import '../core/models.dart';
import '../core/theme.dart';
import 'widgets.dart';

Future<int?> pickAvatar(BuildContext context, {required Set<int> taken, int? current}) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    backgroundColor: C.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(tr('chooseAvatar'), style: display(26)),
          const SizedBox(height: 12),
          Flexible(
            child: GridView.count(
              shrinkWrap: true,
              crossAxisCount: 5,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              children: [
                for (var i = 0; i < kAvatarCount; i++)
                  GestureDetector(
                    onTap: taken.contains(i) && i != current ? null : () => Navigator.pop(c, i),
                    child: AvatarImg(i,
                        size: 60, dim: taken.contains(i) && i != current, ring: i == current, ringColor: C.pink),
                  ),
              ],
            ),
          ),
        ]),
      ),
    ),
  );
}

Future<String?> editName(BuildContext context, String initial) {
  final ctrl = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(tr('name')),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        maxLength: 18,
        onSubmitted: (v) => Navigator.pop(c, v),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('cancel'))),
        FilledButton(onPressed: () => Navigator.pop(c, ctrl.text), child: Text(tr('ok'))),
      ],
    ),
  );
}

/// Edita una lista de jugadores (borrador de nueva sesión o la sesión en
/// curso). Muta [players] y llama a [onChanged].
class PlayersEditor extends StatelessWidget {
  final List<Player> players;
  final VoidCallback onChanged;
  final bool confirmRemove;
  const PlayersEditor({super.key, required this.players, required this.onChanged, this.confirmRemove = false});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final inSession = players.map((p) => p.memoryId).whereType<String>().toSet();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (state.memory.isNotEmpty) ...[
        Text(tr('fromMemory'), style: display(16, color: C.muted)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final m in state.memory)
            FilterChip(
              avatar: AvatarImg(m.avatar, size: 24),
              label: Text(m.name),
              selected: inSession.contains(m.id),
              onSelected: (v) {
                if (v) {
                  if (players.length >= kMaxPlayers) return;
                  // Si hay un "Jugador N" sin tocar, se reemplaza por este.
                  final idx = players.lastIndexWhere((p) => p.isDefault);
                  final others = [...players];
                  if (idx >= 0) others.removeAt(idx);
                  final np = AppState.playerFromMemory(m, others);
                  if (idx >= 0 && !confirmRemove) {
                    players[idx] = np;
                  } else {
                    players.add(np);
                  }
                } else {
                  players.removeWhere((p) => p.memoryId == m.id);
                }
                onChanged();
              },
            ),
        ]),
        const SizedBox(height: 16),
      ],
      Row(children: [
        Expanded(child: Text('${tr('players')}: ${players.length}', style: display(22))),
        IconButton.filledTonal(
          onPressed: players.length > kMinPlayers && !confirmRemove
              ? () {
                  final idx = players.lastIndexWhere((p) => p.isDefault);
                  players.removeAt(idx >= 0 ? idx : players.length - 1);
                  onChanged();
                }
              : null,
          icon: const Icon(Icons.remove),
        ),
        const SizedBox(width: 8),
        IconButton.filled(
          onPressed: players.length < kMaxPlayers
              ? () {
                  players.add(AppState.newDefaultPlayer(players));
                  onChanged();
                }
              : null,
          icon: const Icon(Icons.add),
        ),
      ]),
      const SizedBox(height: 4),
      Text(tr('newPlayerHint'), style: const TextStyle(color: C.muted, fontSize: 13)),
      const SizedBox(height: 8),
      for (final p in players)
        Card(
          margin: const EdgeInsets.symmetric(vertical: 4),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            leading: GestureDetector(
              onTap: () async {
                final a = await pickAvatar(context,
                    taken: players.where((o) => o.id != p.id).map((o) => o.avatar).toSet(), current: p.avatar);
                if (a == null) return;
                p.avatar = a;
                if (!p.isDefault) state.syncPlayerToMemory(p);
                onChanged();
              },
              child: AvatarImg(p.avatar, size: 52),
            ),
            title: Text(playerName(p),
                style: display(20, color: p.isDefault ? C.muted : C.text), overflow: TextOverflow.ellipsis),
            onTap: () async {
              final n = await editName(context, p.isDefault ? '' : p.name!);
              if (n == null) return;
              if (n.trim().isEmpty) {
                p.name = null;
                p.memoryId = null;
                p.number = AppState.freeNumber(players.where((o) => o.id != p.id).toList());
              } else {
                p.name = n.trim();
              }
              state.syncPlayerToMemory(p);
              onChanged();
            },
            trailing: IconButton(
              icon: const Icon(Icons.close_rounded, color: C.muted),
              onPressed: players.length <= kMinPlayers
                  ? null
                  : () async {
                      if (confirmRemove &&
                          !await confirm(context, tr('removeFromSession', {'name': playerName(p)}),
                              okText: tr('remove'))) {
                        return;
                      }
                      players.remove(p);
                      onChanged();
                    },
            ),
          ),
        ),
    ]);
  }
}
