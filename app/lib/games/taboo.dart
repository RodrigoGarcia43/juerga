import 'package:flutter/material.dart';

import 'word_turn.dart';

/// Tabú: describir sin decir las 5 prohibidas. Motor en word_turn.dart.
class TabooGame extends StatelessWidget {
  const TabooGame({super.key});

  @override
  Widget build(BuildContext context) => WordTurnGame(
        gameId: 'taboo',
        contentFile: 'taboo',
        hasCategories: false,
        needsGuesser: true,
        hasForbidden: true,
        privateTurn: true,
        turnBuilder: (a) => CardTurn(args: a, showForbidden: true, needsGuesser: true),
      );
}
