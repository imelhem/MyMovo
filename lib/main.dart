import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/bootstrap.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final Bootstrapped ready;
  try {
    ready = await bootstrap();
  } on Object catch (e) {
    runApp(StartupErrorApp(error: e));
    return;
  }
  runApp(ProviderScope(overrides: ready.overrides, child: const MyMovoApp()));
}
