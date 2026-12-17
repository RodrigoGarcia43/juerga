import 'package:flutter_test/flutter_test.dart';
import 'package:juerga/games/liars_dice.dart';

void main() {
  group('isValidRaise sin comodines', () {
    test('primera apuesta: cualquier cantidad ≥ 1', () {
      expect(isValidRaise(null, null, 1, 3, onesWild: false), isTrue);
      expect(isValidRaise(null, null, 0, 3, onesWild: false), isFalse);
    });
    test('subir cantidad o mismo número con cara mayor', () {
      expect(isValidRaise(3, 4, 4, 2, onesWild: false), isTrue);
      expect(isValidRaise(3, 4, 3, 5, onesWild: false), isTrue);
      expect(isValidRaise(3, 4, 3, 4, onesWild: false), isFalse);
      expect(isValidRaise(3, 4, 3, 2, onesWild: false), isFalse);
      expect(isValidRaise(3, 4, 2, 6, onesWild: false), isFalse);
    });
  });

  group('isValidRaise con comodines (Perudo)', () {
    test('a unos: al menos la mitad redondeando hacia arriba', () {
      expect(isValidRaise(5, 4, 3, 1, onesWild: true), isTrue); // ceil(5/2) = 3
      expect(isValidRaise(5, 4, 2, 1, onesWild: true), isFalse);
      expect(isValidRaise(6, 4, 3, 1, onesWild: true), isTrue); // ceil(6/2) = 3
    });
    test('de unos a otra cara: el doble más uno', () {
      expect(isValidRaise(3, 1, 7, 5, onesWild: true), isTrue);
      expect(isValidRaise(3, 1, 6, 5, onesWild: true), isFalse);
    });
    test('de unos a unos: subir cantidad', () {
      expect(isValidRaise(3, 1, 4, 1, onesWild: true), isTrue);
      expect(isValidRaise(3, 1, 3, 1, onesWild: true), isFalse);
    });
    test('entre caras normales: regla de siempre', () {
      expect(isValidRaise(3, 4, 3, 5, onesWild: true), isTrue);
      expect(isValidRaise(3, 4, 3, 3, onesWild: true), isFalse);
    });
  });

  group('countDice', () {
    const dice = [1, 1, 3, 4, 4, 6, 1, 4];
    test('sin comodines cuenta solo la cara', () {
      expect(countDice(dice, 4, onesWild: false), 3);
      expect(countDice(dice, 1, onesWild: false), 3);
    });
    test('con comodines los unos cuentan para cualquier cara salvo el 1', () {
      expect(countDice(dice, 4, onesWild: true), 6);
      expect(countDice(dice, 2, onesWild: true), 3);
      expect(countDice(dice, 1, onesWild: true), 3);
    });
  });
}
