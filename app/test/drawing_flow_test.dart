import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:juerga/core/app_state.dart';
import 'package:juerga/core/models.dart';
import 'package:juerga/core/theme.dart';
import 'package:juerga/games/drawing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppState> _state(int n, Map<String, dynamic> cfg) async {
  SharedPreferences.setMockInitialValues({});
  final s = AppState();
  await s.load();
  s.setLang('es');
  final list = <Player>[];
  for (var i = 0; i < n; i++) {
    list.add(AppState.newDefaultPlayer(list));
  }
  s.startSession(list, PlayMode.mixed);
  s.saveConfig('drawing', cfg);
  return s;
}

Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> play(WidgetTester tester, int players, Map<String, dynamic> cfg, int expectedTurns) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 2.75;
  final s = await _state(players, cfg);
  await tester.pumpWidget(ChangeNotifierProvider.value(
      value: s, child: MaterialApp(theme: buildTheme(), home: const DrawingGame())));
  await settle(tester);
  for (var i = 0; i < 60 && find.byType(Scrollable).evaluate().isEmpty; i++) {
    await settle(tester);
  }
  await tester.scrollUntilVisible(find.text('Empezar cadena'), 200, scrollable: find.byType(Scrollable).first);
  final btn = tester.widget<ButtonStyleButton>(
      find.ancestor(of: find.text('Empezar cadena'), matching: find.byWidgetPredicate((w) => w is ButtonStyleButton)));
  btn.onPressed!();
  await settle(tester);
  var turns = 0;
  while (find.text('Toca cuando lo tenga (y nadie más mire)').evaluate().isNotEmpty) {
    await tester.tap(find.text('Toca cuando lo tenga (y nadie más mire)'));
    await settle(tester);
    if (find.text('Memoriza este dibujo').evaluate().isNotEmpty) {
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      await settle(tester);
    }
    final tf = find.byType(TextField);
    if (tf.evaluate().isNotEmpty) {
      await tester.enterText(tf, 'un gato con resaca');
      await settle(tester);
    } else {
      // un trazo en el lienzo
      final pad = find.descendant(of: find.byType(AspectRatio).last, matching: find.byType(GestureDetector));
      await tester.dragFrom(tester.getCenter(pad.first), const Offset(40, 30));
    }
    final send = tester.widget<ButtonStyleButton>(
        find.ancestor(of: find.text('Listo, pasar'), matching: find.byWidgetPredicate((w) => w is ButtonStyleButton)));
    send.onPressed!();
    await settle(tester);
    turns++;
    expect(tester.takeException(), isNull);
  }
  expect(turns, expectedTurns);
  // reproducción: avanzar el tiempo
  for (var i = 0; i < 40; i++) {
    await tester.pump(const Duration(seconds: 1));
  }
  await settle(tester);
  expect(tester.takeException(), isNull);
  expect(find.text('Votar mejor aporte'), findsOneWidget);
  addTearDown(tester.view.reset);
}

void main() {
  setUp(() => rootBundle.clear());
  testWidgets('hide + example, 5 players (prime -> 2x3)', (t) => play(t, 5, {'mode': 'hide', 'source': 'example', 'drawTime': 0}, 6));
  testWidgets('hide + app phrase, 4 players (artist + 3)', (t) => play(t, 4, {'mode': 'hide', 'source': 'app', 'drawTime': 0}, 4));
  testWidgets('classic + free, 4 players', (t) => play(t, 4, {'mode': 'classic', 'source': 'free', 'drawTime': 0}, 4));
  testWidgets('classic + example, 3 players', (t) => play(t, 3, {'mode': 'classic', 'source': 'example', 'drawTime': 0}, 3));
  testWidgets('replica + example, 3 players', (t) => play(t, 3, {'mode': 'replica', 'source': 'example', 'drawTime': 0}, 3));
  testWidgets('memory + app, 3 players', (t) => play(t, 3, {'mode': 'memory', 'source': 'app', 'drawTime': 0, 'peekTime': 3}, 3));
}
