import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'common.dart';

const int kBudget = 20;

const Strings _s = {
  'es': {
    'goal': 'Objetivo',
    'otherScenario': 'Otro escenario',
    'start': 'Empezar subasta',
    'budget': 'Cada uno tiene \${n}',
    'itemN': 'Elemento {i} de {n}',
    'bidAloud': 'Pujen en voz alta. Puja mínima \$1.',
    'nobodyWants': 'Nadie lo quiere',
    'hadBids': 'Vendido',
    'whoWon': '¿Quién ganó la puja?',
    'price': 'Precio final',
    'sold': 'Vendido',
    'nobodyMoney': 'Nadie tiene dinero. Queda sin vender.',
    'skipItem': 'Siguiente',
    'collections': 'Lo que armó cada uno',
    'left': 'Le sobran \${n}',
    'nothing': 'Nada. Absolutamente nada.',
    'vote': 'Votar ganador',
    'voteWinner': '¿Quién lo logró mejor?',
    'voteSecond': '¿Segundo puesto? (opcional)',
    'voteThird': '¿Tercer puesto? (opcional)',
    'pitch': 'Cada uno presenta lo que armó. Después, a votar.',
  },
  'en': {
    'goal': 'Goal',
    'otherScenario': 'Another scenario',
    'start': 'Start auction',
    'budget': 'Everyone has \${n}',
    'itemN': 'Item {i} of {n}',
    'bidAloud': 'Bid out loud. Minimum bid \$1.',
    'nobodyWants': 'Nobody wants it',
    'hadBids': 'Sold',
    'whoWon': 'Who won the bid?',
    'price': 'Final price',
    'sold': 'Sold',
    'nobodyMoney': 'Nobody has money left. Unsold.',
    'skipItem': 'Next',
    'collections': 'What everyone built',
    'left': '\${n} left',
    'nothing': 'Nothing. Absolutely nothing.',
    'vote': 'Vote the winner',
    'voteWinner': 'Who nailed it?',
    'voteSecond': 'Second place? (optional)',
    'voteThird': 'Third place? (optional)',
    'pitch': 'Everyone pitches their build. Then vote.',
  },
};

enum _P { config, item, price, collections }

class AuctionGame extends StatefulWidget {
  const AuctionGame({super.key});
  @override
  State<AuctionGame> createState() => _AuctionGameState();
}

class _AuctionGameState extends State<AuctionGame> {
  static const id = 'auction';
  final raw = <String, num>{};
  List<Map<String, dynamic>>? scenarios;
  int scenarioIdx = 0;
  _P phase = _P.config;
  List<Map<String, dynamic>> items = [];
  int itemIdx = 0;
  final budgets = <String, int>{};
  final won = <String, List<(String, int)>>{};
  bool anyMoney = true;
  Player? bidWinner;
  int price = 1;

  @override
  void initState() {
    super.initState();
    Content.load('auction').then((d) {
      if (!mounted) return;
      scenarios = (d['scenarios'] as List).map((e) => Map<String, dynamic>.from(e)).toList();
      _newScenario();
    });
  }

  Map<String, dynamic> get scenario => scenarios![scenarioIdx];

  void _newScenario() => setState(() => scenarioIdx = context.read<AppState>().draw(id, scenarios!.length));

  int _budget(String pid) => budgets.putIfAbsent(pid, () => kBudget);

  List<Player> get _withMoney => sessionPlayers(context).where((p) => _budget(p.id) >= 1).toList();

  void _start() {
    budgets.clear();
    won.clear();
    items = _pickItems((scenario['items'] as List).map((e) => Map<String, dynamic>.from(e)).toList());
    itemIdx = 0;
    _prepareItem();
    Sfx.play('go');
    setState(() => phase = _P.item);
  }

  /// Cuántos elementos salen: 10 con 2 jugadores, 20 con 20, lineal entre medias.
  int get _itemCount {
    final n = sessionPlayers(context).length;
    return (10 + ((n - 2) * 10 / 18).round()).clamp(10, 20);
  }

  /// Subconjunto al azar que respeta la proporción de valores (high/mid/low).
  List<Map<String, dynamic>> _pickItems(List<Map<String, dynamic>> all) {
    final want = _itemCount.clamp(1, all.length);
    final byTier = <String, List<Map<String, dynamic>>>{};
    for (final it in all) {
      byTier.putIfAbsent((it['value'] ?? 'mid').toString(), () => []).add(it);
    }
    final picked = <Map<String, dynamic>>[];
    for (final tier in byTier.values) {
      tier.shuffle(rng);
      final take = (tier.length * want / all.length).round();
      picked.addAll(tier.take(take));
    }
    final rest = all.where((e) => !picked.contains(e)).toList()..shuffle(rng);
    while (picked.length < want && rest.isNotEmpty) {
      picked.add(rest.removeLast());
    }
    while (picked.length > want) {
      picked.removeAt(rng.nextInt(picked.length));
    }
    return picked..shuffle(rng);
  }

  void _prepareItem() {
    anyMoney = _withMoney.isNotEmpty;
    bidWinner = null;
    price = 1;
  }

  void _sell(Player p, int amount) {
    budgets[p.id] = _budget(p.id) - amount;
    won.putIfAbsent(p.id, () => []).add((items[itemIdx]['name'].toString(), amount));
    Sfx.play('coin');
    _advance();
  }

  void _advance() {
    itemIdx++;
    if (itemIdx >= items.length) {
      Sfx.play('win');
      setState(() => phase = _P.collections);
    } else {
      _prepareItem();
      setState(() => phase = _P.item);
    }
  }

  Future<void> _hadBids() async {
    final sel = await pickPlayers(context, players: _withMoney, title: trg(_s, 'whoWon'));
    if (sel == null || sel.isEmpty || !mounted) return;
    setState(() {
      bidWinner = sel.first;
      price = 2.clamp(1, _budget(bidWinner!.id));
      phase = _P.price;
    });
  }

  Future<void> _vote() async {
    final players = sessionPlayers(context);
    final first = await pickPlayers(context, players: players, title: trg(_s, 'voteWinner'));
    if (first == null || first.isEmpty || !mounted) return;
    award(raw, first.first.id, 3);
    final rest = players.where((p) => p.id != first.first.id).toList();
    if (rest.isNotEmpty) {
      final second = await pickPlayers(context, players: rest, title: trg(_s, 'voteSecond'), allowNone: true);
      if (!mounted) return;
      if (second != null && second.isNotEmpty) {
        award(raw, second.first.id, 2);
        final rest2 = rest.where((p) => p.id != second.first.id).toList();
        if (rest2.isNotEmpty) {
          final third = await pickPlayers(context, players: rest2, title: trg(_s, 'voteThird'), allowNone: true);
          if (!mounted) return;
          if (third != null && third.isNotEmpty) award(raw, third.first.id, 1);
        }
      }
    }
    finishGame(context, id, raw);
  }

  Widget _balances() {
    final players = sessionPlayers(context);
    return SizedBox(
      height: 78,
      child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
        for (final p in players)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Column(children: [
              AvatarImg(p.avatar, size: 40, dim: _budget(p.id) < 1),
              Text('\$${_budget(p.id)}', style: display(16, color: _budget(p.id) < 1 ? C.muted : C.green)),
            ]),
          ),
      ]),
    );
  }

  Widget _goalHeader({double size = 24}) => BigCard(scenario['goal'].toString(),
      header: '${scenario['icon'] ?? '🎯'} ${trg(_s, 'goal')}', fontSize: size, color: C.surface2);

  Widget _config() => ListView(padding: const EdgeInsets.all(20), children: [
        _goalHeader(size: 30),
        TextButton.icon(onPressed: _newScenario, icon: const Icon(Icons.refresh), label: Text(trg(_s, 'otherScenario'))),
        const SizedBox(height: 8),
        Text(trg(_s, 'budget', {'n': kBudget}), style: display(22, color: C.green), textAlign: TextAlign.center),
        const SizedBox(height: 24),
        FilledButton.icon(onPressed: _start, icon: const Icon(Icons.gavel), label: Text(trg(_s, 'start'))),
      ]);

  Widget _itemCard() {
    final it = items[itemIdx];
    return Card(
      color: C.surface,
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(children: [
          Text(trg(_s, 'itemN', {'i': itemIdx + 1, 'n': items.length}), style: const TextStyle(color: C.muted)),
          const SizedBox(height: 10),
          Text(it['name'].toString(), style: display(32), textAlign: TextAlign.center),
          if ((it['desc'] ?? '').toString().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(it['desc'].toString(), style: const TextStyle(fontSize: 17, color: C.muted), textAlign: TextAlign.center),
          ],
        ]),
      ),
    );
  }

  Widget _item() => Column(children: [
        _balances(),
        Expanded(
          child: ListView(padding: const EdgeInsets.all(16), children: [
            Text(scenario['goal'].toString(), style: display(18, color: C.muted), textAlign: TextAlign.center),
            const SizedBox(height: 8),
            _itemCard(),
            const SizedBox(height: 16),
            if (anyMoney)
              Text(trg(_s, 'bidAloud'), style: display(18, color: C.muted), textAlign: TextAlign.center)
            else
              Center(child: Pill(trg(_s, 'nobodyMoney'), color: C.yellow)),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: !anyMoney
              ? SizedBox(width: double.infinity, child: FilledButton(onPressed: _advance, child: Text(trg(_s, 'skipItem'))))
              : Column(children: [
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _advance,
                      icon: const Icon(Icons.block),
                      label: Text(trg(_s, 'nobodyWants')),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                        onPressed: _hadBids, icon: const Icon(Icons.gavel), label: Text(trg(_s, 'hadBids'))),
                  ),
                ]),
        ),
      ]);

  Widget _price() {
    final max = _budget(bidWinner!.id);
    return Column(children: [
      _balances(),
      Expanded(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          _itemCard(),
          const SizedBox(height: 16),
          Center(child: PlayerBadge(bidWinner!, size: 64, vertical: true)),
          const SizedBox(height: 12),
          StepperRow(
            label: trg(_s, 'price'),
            value: price.clamp(1, max),
            min: 1,
            max: max,
            format: (v) => '\$$v',
            onChanged: (v) => setState(() => price = v),
          ),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          Expanded(
              child: OutlinedButton(onPressed: () => setState(() => phase = _P.item), child: Text(tr('back')))),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: FilledButton(
                onPressed: () => _sell(bidWinner!, price.clamp(1, max)), child: Text('${trg(_s, 'sold')} \$${price.clamp(1, max)}')),
          ),
        ]),
      ),
    ]);
  }

  Widget _collections() {
    final players = sessionPlayers(context);
    return Column(children: [
      Expanded(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          _goalHeader(size: 22),
          const SizedBox(height: 6),
          Text(trg(_s, 'pitch'), style: const TextStyle(color: C.muted), textAlign: TextAlign.center),
          const SizedBox(height: 10),
          Text(trg(_s, 'collections'), style: display(22, color: C.yellow)),
          for (final p in players)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  PlayerBadge(p,
                      size: 40,
                      trailing: Text(trg(_s, 'left', {'n': _budget(p.id)}), style: const TextStyle(color: C.green))),
                  const SizedBox(height: 8),
                  if ((won[p.id] ?? const []).isEmpty)
                    Text(trg(_s, 'nothing'), style: const TextStyle(color: C.muted))
                  else
                    for (final (name, cost) in won[p.id]!)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Text('• $name  (\$$cost)', style: const TextStyle(fontSize: 16)),
                      ),
                ]),
              ),
            ),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(onPressed: _vote, icon: const Icon(Icons.emoji_events), label: Text(trg(_s, 'vote'))),
        ),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    if (scenarios == null) return GameShell(gameId: id, raw: raw, body: const LoadingView());
    return GameShell(
      gameId: id,
      raw: raw,
      showScore: false,
      canFinish: phase == _P.collections,
      body: switch (phase) {
        _P.config => _config(),
        _P.item => _item(),
        _P.price => _price(),
        _P.collections => _collections(),
      },
    );
  }
}
