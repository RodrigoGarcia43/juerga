import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'common.dart';

enum Suit { spades, hearts, diamonds, clubs }

extension SuitX on Suit {
  String get symbol => switch (this) {
        Suit.spades => '♠',
        Suit.hearts => '♥',
        Suit.diamonds => '♦',
        Suit.clubs => '♣',
      };
  bool get isRed => this == Suit.hearts || this == Suit.diamonds;
}

class PlayingCardData {
  /// 1 = A, 11 = J, 12 = Q, 13 = K.
  final int rank;
  final Suit suit;
  const PlayingCardData(this.rank, this.suit);

  bool get isRed => suit.isRed;
  String get rankLabel => switch (rank) { 1 => 'A', 11 => 'J', 12 => 'Q', 13 => 'K', _ => '$rank' };
  String get label => '$rankLabel${suit.symbol}';

  /// Valor en tragos: A=1, 2-10 su número, figuras 10.
  int get drinkValue => rank >= 11 ? 10 : rank;
}

List<PlayingCardData> buildDeck({int decks = 1}) {
  final out = <PlayingCardData>[];
  for (var d = 0; d < decks; d++) {
    for (final s in Suit.values) {
      for (var r = 1; r <= 13; r++) {
        out.add(PlayingCardData(r, s));
      }
    }
  }
  out.shuffle(rng);
  return out;
}

/// Carta dibujada. Con [faceUp] cambiando se anima el giro en 3D.
class PlayingCard extends StatelessWidget {
  final PlayingCardData? card;
  final bool faceUp;
  final double width;
  final VoidCallback? onTap;
  final bool highlight;
  const PlayingCard({
    super.key,
    this.card,
    this.faceUp = true,
    this.width = 120,
    this.onTap,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final target = faceUp && card != null ? 0.0 : 1.0;
    return GestureDetector(
      onTap: onTap,
      child: TweenAnimationBuilder<double>(
        // Empieza boca abajo: una carta nueva boca arriba aparece girándose.
        tween: Tween(begin: 1.0, end: target),
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
        builder: (c, t, _) {
          final angle = t * math.pi;
          final showBack = angle > math.pi / 2;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0015)
              ..rotateY(angle),
            child: showBack
                ? Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.rotationY(math.pi),
                    child: _back(),
                  )
                : _front(),
          );
        },
      ),
    );
  }

  double get height => width * 1.4;

  BoxDecoration _deco(Color color) => BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(width * 0.1),
        border: highlight ? Border.all(color: C.yellow, width: 3) : null,
        boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 8, offset: Offset(0, 3))],
      );

  Widget _front() {
    final c = card;
    if (c == null) return _back();
    final color = c.isRed ? const Color(0xFFD62839) : const Color(0xFF1B1B1B);
    final corner = TextStyle(color: color, fontSize: width * 0.17, fontWeight: FontWeight.bold, height: 1);
    Widget cornerLabel() => Column(mainAxisSize: MainAxisSize.min, children: [
          Text(c.rankLabel, style: corner),
          Text(c.suit.symbol, style: corner.copyWith(fontSize: width * 0.14)),
        ]);
    return Container(
      width: width,
      height: height,
      decoration: _deco(Colors.white),
      child: Stack(children: [
        Positioned(left: width * 0.07, top: width * 0.06, child: cornerLabel()),
        Positioned(
          right: width * 0.07,
          bottom: width * 0.06,
          child: Transform.rotate(angle: math.pi, child: cornerLabel()),
        ),
        Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(c.suit.symbol, style: TextStyle(color: color, fontSize: width * 0.42, height: 1)),
            if (c.rank == 1 || c.rank > 10)
              Text(c.rankLabel,
                  style: TextStyle(
                      color: color, fontSize: width * 0.2, fontFamily: kDisplayFont, height: 1)),
          ]),
        ),
      ]),
    );
  }

  Widget _back() => Container(
        width: width,
        height: height,
        decoration: _deco(const Color(0xFF6A1B9A)),
        padding: EdgeInsets.all(width * 0.07),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(width * 0.06),
            border: Border.all(color: C.yellow.withValues(alpha: 0.8), width: 2),
            gradient: const LinearGradient(
              colors: [C.pink, C.purple],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          alignment: Alignment.center,
          child: Text('🍻', style: TextStyle(fontSize: width * 0.3)),
        ),
      );
}
