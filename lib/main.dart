import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/bootstrap.dart';
import 'app/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final Bootstrapped ready;
  try {
    ready = await bootstrap();
  } on Object catch (e) {
    runApp(StartupErrorApp(error: e));
    return;
  }
  runApp(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(ready.db),
        preferencesProvider.overrideWithValue(ready.prefs),
      ],
      child: const MyMovoApp(),
    ),
  );
}
