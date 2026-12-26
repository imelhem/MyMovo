import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../shared/widgets/launch_intro.dart';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/gen/app_localizations.dart';
import 'notification_sync.dart';
import 'onboarding.dart';
import 'providers.dart';
import 'router.dart';
import 'session.dart';
import 'theme.dart';

class MyMovoApp extends ConsumerStatefulWidget {
  const MyMovoApp({super.key, this.initialLocation = '/'});

  final String initialLocation;

  @override
  ConsumerState<MyMovoApp> createState() => _MyMovoAppState();
}

class _MyMovoAppState extends ConsumerState<MyMovoApp> {
  /// Drives the router's App Lock redirect.
  late final _locked = ValueNotifier(_isLocked(ref.read(sessionProvider)));

  /// Drives the onboarding redirect.
  late final _onboarding = ValueNotifier(_showOnboarding());
  late final GoRouter _router = buildRouter(
    initialLocation: widget.initialLocation,
    locked: () => _locked.value,
    onboarding: () => _onboarding.value,
    refresh: Listenable.merge([_locked, _onboarding]),
  );

  bool _showOnboarding() => showOnboarding(
    completed: ref.read(onboardingProvider),
    vehicleCount: ref.read(initialVehicleCountProvider),
  );

  static bool _isLocked(SessionState s) => s.ready && s.locked;

  late final _notifications = RefuelingNotificationSync(ref, _router);

  @override
  void initState() {
    super.initState();
    _notifications.start();
  }

  @override
  void dispose() {
    _notifications.dispose();
    _router.dispose();
    _locked.dispose();
    _onboarding.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(sessionProvider, (_, next) => _locked.value = _isLocked(next));
    ref.listen(
      onboardingProvider,
      (_, _) => _onboarding.value = _showOnboarding(),
    );
    // Legacy hook deps: the refueling preference, the reminder time and the
    // language.
    ref.listen(settingsProvider, (prev, next) {
      if (prev?.reminderRefueling != next.reminderRefueling ||
          prev?.reminderTime != next.reminderTime) {
        _notifications.sync();
      }
    });
    ref.listen(languageProvider, (_, _) => _notifications.sync());
    return MaterialApp.router(
      title: 'MyMovo',
      debugShowCheckedModeBanner: false,
      routerConfig: _router,
      builder: (context, child) => LaunchIntro(child: child!),
      locale: ref.watch(languageProvider),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        // material_ui (Flutter 3.50) doesn't add these by itself.
        ...GlobalMaterialLocalizations.delegates,
      ],
      theme: buildTheme(
        Brightness.light,
        ref.watch(effectiveColorThemeProvider),
      ),
      darkTheme: buildTheme(
        Brightness.dark,
        ref.watch(effectiveColorThemeProvider),
      ),
      themeMode: ref.watch(themePreferenceProvider).mode,
    );
  }
}

/// Shown when the database can't be opened (e.g. a failed migration), instead
/// of crash-looping. Nothing is deleted.
class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({super.key, required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.dark),
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline_rounded, size: 48),
                const SizedBox(height: 16),
                const Text(
                  'MyMovo could not open its data. Your records have not been changed.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                SelectableText('$error', textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
