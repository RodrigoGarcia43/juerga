import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:juerga/core/app_state.dart';
import 'package:juerga/core/models.dart';
import 'package:juerga/core/theme.dart';
import 'package:juerga/games/registry.dart';
import 'package:juerga/ui/screens.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppState> _state(String lang) async {
  SharedPreferences.setMockInitialValues({});
  final s = AppState();
  await s.load();
  s.setLang(lang);
  final list = <Player>[];
  for (var i = 0; i < 6; i++) {
    list.add(AppState.newDefaultPlayer(list));
  }
  s.startSession(list, PlayMode.mixed);
  return s;
}

void main() {
  for (final lang in ['es', 'en']) {
    testWidgets('home + session screens ($lang)', (tester) async {
      final s = await _state(lang);
      await tester.pumpWidget(ChangeNotifierProvider.value(
          value: s, child: MaterialApp(theme: buildTheme(), home: const SessionScreen())));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
    });

    for (final g in kGames) {
      testWidgets('game ${g.id} opens ($lang)', (tester) async {
        final s = await _state(lang);
        await tester.pumpWidget(ChangeNotifierProvider.value(
            value: s, child: MaterialApp(theme: buildTheme(), home: g.builder())));
        for (var i = 0; i < 10; i++) {
          await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 30)));
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(tester.takeException(), isNull);
      });
    }
  }
}
