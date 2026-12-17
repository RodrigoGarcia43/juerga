import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/l10n.dart';
import '../core/models.dart';
import '../core/theme.dart';

class AvatarImg extends StatelessWidget {
  final int index;
  final double size;
  final bool dim;
  final bool ring;
  final Color ringColor;
  const AvatarImg(this.index,
      {super.key, this.size = 48, this.dim = false, this.ring = false, this.ringColor = C.yellow});

  @override
  Widget build(BuildContext context) {
    Widget img = ClipOval(
      child: Image.asset(avatarAsset(index.clamp(0, kAvatarCount - 1)),
          width: size, height: size, fit: BoxFit.cover, filterQuality: FilterQuality.medium),
    );
    if (dim) img = Opacity(opacity: 0.25, child: img);
    if (ring) {
      img = Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: ringColor, width: 3)),
        child: img,
      );
    }
    return img;
  }
}

class PlayerBadge extends StatelessWidget {
  final Player player;
  final double size;
  final bool vertical;
  final TextStyle? style;
  final Widget? trailing;
  const PlayerBadge(this.player, {super.key, this.size = 40, this.vertical = false, this.style, this.trailing});

  @override
  Widget build(BuildContext context) {
    final name = Text(playerName(player),
        style: style ?? display(size * 0.45), overflow: TextOverflow.ellipsis, textAlign: TextAlign.center);
    if (vertical) {
      return Column(mainAxisSize: MainAxisSize.min, children: [
        AvatarImg(player.avatar, size: size),
        const SizedBox(height: 6),
        name,
        if (trailing != null) trailing!,
      ]);
    }
    return Row(mainAxisSize: MainAxisSize.min, children: [
      AvatarImg(player.avatar, size: size),
      const SizedBox(width: 10),
      Flexible(child: name),
      if (trailing != null) ...[const SizedBox(width: 8), trailing!],
    ]);
  }
}

Future<bool> confirm(BuildContext context, String text, {String? okText}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      content: Text(text, style: const TextStyle(fontSize: 18)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('cancel'))),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(okText ?? tr('ok'))),
      ],
    ),
  );
  return r ?? false;
}

/// Selector de jugadores en una hoja inferior. Con [multi] devuelve varios
/// (puede ser lista vacía si [allowNone]). Devuelve null si se cancela.
Future<List<Player>?> pickPlayers(
  BuildContext context, {
  required List<Player> players,
  String? title,
  bool multi = false,
  bool allowNone = false,
  Set<String> initial = const {},
  int? maxSelected,
}) {
  return showModalBottomSheet<List<Player>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: C.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (c) => _PlayerPickerSheet(
      players: players,
      title: title ?? tr('selectPlayers'),
      multi: multi,
      allowNone: allowNone,
      initial: initial,
      maxSelected: maxSelected,
    ),
  );
}

class _PlayerPickerSheet extends StatefulWidget {
  final List<Player> players;
  final String title;
  final bool multi;
  final bool allowNone;
  final Set<String> initial;
  final int? maxSelected;
  const _PlayerPickerSheet(
      {required this.players,
      required this.title,
      required this.multi,
      required this.allowNone,
      required this.initial,
      this.maxSelected});

  @override
  State<_PlayerPickerSheet> createState() => _PlayerPickerSheetState();
}

class _PlayerPickerSheetState extends State<_PlayerPickerSheet> {
  late final Set<String> sel = {...widget.initial};

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(widget.title, style: display(26), textAlign: TextAlign.center),
            const SizedBox(height: 12),
            Flexible(
              child: GridView.count(
                shrinkWrap: true,
                crossAxisCount: 4,
                childAspectRatio: 0.72,
                children: [
                  for (final p in widget.players)
                    InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        if (!widget.multi) {
                          Navigator.pop(context, [p]);
                          return;
                        }
                        setState(() {
                          if (sel.contains(p.id)) {
                            sel.remove(p.id);
                          } else if (widget.maxSelected == null || sel.length < widget.maxSelected!) {
                            sel.add(p.id);
                          }
                        });
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Column(children: [
                          AvatarImg(p.avatar, size: 58, ring: sel.contains(p.id), ringColor: C.pink),
                          const SizedBox(height: 4),
                          Text(playerName(p),
                              maxLines: 2,
                              textAlign: TextAlign.center,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: sel.contains(p.id) ? FontWeight.bold : FontWeight.normal,
                                  color: sel.contains(p.id) ? C.pink : C.text)),
                        ]),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                    onPressed: () => Navigator.pop(context, widget.allowNone ? <Player>[] : null),
                    child: Text(widget.allowNone ? tr('nobody') : tr('cancel'))),
              ),
              if (widget.multi) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: sel.isEmpty && !widget.allowNone
                        ? null
                        : () => Navigator.pop(context, widget.players.where((p) => sel.contains(p.id)).toList()),
                    child: Text(tr('ok')),
                  ),
                ),
              ],
            ]),
          ]),
        ),
      ),
    );
  }
}

/// Pantalla de "pásale el móvil a X". Oculta lo privado hasta que se toca.
class PassPhone extends StatelessWidget {
  final Player player;
  final VoidCallback onReady;
  final String? subtitle;
  const PassPhone({super.key, required this.player, required this.onReady, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onReady,
      child: Container(
        color: C.bg,
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(tr('passPhoneTo'), style: display(24, color: C.muted)),
          const SizedBox(height: 20),
          AvatarImg(player.avatar, size: 150, ring: true),
          const SizedBox(height: 16),
          Text(playerName(player), style: display(40), textAlign: TextAlign.center),
          if (subtitle != null) ...[
            const SizedBox(height: 10),
            Text(subtitle!, style: const TextStyle(fontSize: 16, color: C.muted), textAlign: TextAlign.center),
          ],
          const SizedBox(height: 40),
          const Icon(Icons.touch_app_rounded, size: 48, color: C.yellow),
          const SizedBox(height: 8),
          Text(tr('tapWhenReady'), style: const TextStyle(color: C.muted), textAlign: TextAlign.center),
        ]),
      ),
    );
  }
}

/// Selector de opción única en fila de chips.
class ChoiceRow<T> extends StatelessWidget {
  final String label;
  final List<T> options;
  final T value;
  final String Function(T) labelOf;
  final ValueChanged<T> onChanged;
  const ChoiceRow(
      {super.key,
      required this.label,
      required this.options,
      required this.value,
      required this.labelOf,
      required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: display(18, color: C.muted)),
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final o in options)
            ChoiceChip(
              label: Text(labelOf(o)),
              selected: o == value,
              onSelected: (_) => onChanged(o),
            ),
        ]),
      ]),
    );
  }
}

class SwitchRow extends StatelessWidget {
  final String label;
  final String? desc;
  final bool value;
  final ValueChanged<bool> onChanged;
  const SwitchRow({super.key, required this.label, this.desc, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) => SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(label, style: display(18)),
        subtitle: desc == null ? null : Text(desc!, style: const TextStyle(color: C.muted)),
        value: value,
        onChanged: onChanged,
      );
}

class StepperRow extends StatelessWidget {
  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;
  final String Function(int)? format;
  const StepperRow(
      {super.key,
      required this.label,
      required this.value,
      required this.min,
      required this.max,
      required this.onChanged,
      this.format});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Expanded(child: Text(label, style: display(18))),
          IconButton.filledTonal(
              onPressed: value > min ? () => onChanged(value - 1) : null, icon: const Icon(Icons.remove)),
          SizedBox(
              width: 64,
              child: Text(format?.call(value) ?? '$value', textAlign: TextAlign.center, style: display(22))),
          IconButton.filledTonal(
              onPressed: value < max ? () => onChanged(value + 1) : null, icon: const Icon(Icons.add)),
        ]),
      );
}

/// Chips de categorías con selección múltiple.
class CategoryPicker extends StatelessWidget {
  final List<({String id, String name, String icon})> categories;
  final Set<String> selected;
  final ValueChanged<Set<String>> onChanged;
  const CategoryPicker({super.key, required this.categories, required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text(tr('categories'), style: display(18, color: C.muted))),
        TextButton(onPressed: () => onChanged(categories.map((c) => c.id).toSet()), child: Text(tr('all'))),
        TextButton(onPressed: () => onChanged({}), child: Text(tr('none'))),
      ]),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final c in categories)
          FilterChip(
            label: Text('${c.icon} ${c.name}'),
            selected: selected.contains(c.id),
            onSelected: (v) {
              final s = {...selected};
              v ? s.add(c.id) : s.remove(c.id);
              onChanged(s);
            },
          ),
      ]),
    ]);
  }
}

/// Tarjeta grande de texto (para preguntas, palabras, cartas).
class BigCard extends StatelessWidget {
  final String text;
  final String? header;
  final Color color;
  final double fontSize;
  final Widget? footer;
  const BigCard(this.text,
      {super.key, this.header, this.color = C.surface, this.fontSize = 30, this.footer});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: color,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (header != null) ...[
            Text(header!, style: display(18, color: C.muted), textAlign: TextAlign.center),
            const SizedBox(height: 14),
          ],
          Text(text, style: display(fontSize), textAlign: TextAlign.center),
          if (footer != null) ...[const SizedBox(height: 14), footer!],
        ]),
      ),
    );
  }
}

class LoadingView extends StatelessWidget {
  const LoadingView({super.key});
  @override
  Widget build(BuildContext context) => const Center(child: CircularProgressIndicator());
}

/// Pequeña burbuja para mostrar un castigo o premio.
class Pill extends StatelessWidget {
  final String text;
  final Color color;
  const Pill(this.text, {super.key, this.color = C.pink});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(30)),
        child: Text(text, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 16)),
      );
}
