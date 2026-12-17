import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'core/app_state.dart';
import 'core/sfx.dart';
import 'core/theme.dart';
import 'ui/screens.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final state = AppState();
  await state.load();
  WakelockPlus.enable();
  Sfx.init(state);
  runApp(ChangeNotifierProvider.value(value: state, child: const JuergaApp()));
}

class JuergaApp extends StatelessWidget {
  const JuergaApp({super.key});

  @override
  Widget build(BuildContext context) {
    final lang = context.select<AppState, String>((s) => s.lang);
    return MaterialApp(
      key: ValueKey(lang),
      title: 'Juerga',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const HomeScreen(),
    );
  }
}
