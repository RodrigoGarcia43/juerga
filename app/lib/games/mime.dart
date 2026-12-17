import 'package:flutter/material.dart';

import 'word_turn.dart';

/// Mímica: el actor ve la palabra a escondidas y la actúa. Motor en word_turn.dart.
class MimeGame extends StatelessWidget {
  const MimeGame({super.key});

  @override
  Widget build(BuildContext context) => WordTurnGame(
        gameId: 'mime',
        contentFile: 'mime',
        hasCategories: true,
        needsGuesser: true,
        hasForbidden: false,
        privateTurn: true,
        hasDifficulty: true,
        hasPassOption: true,
        turnBuilder: (a) => CardTurn(args: a, showForbidden: false, needsGuesser: true),
      );
}
