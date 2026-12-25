// Port of legacy-rn/src/hooks/useOnboarding.ts and the onboarding half of
// legacy `AppGate` (src/app/_layout.tsx).
//
// The flag lives in preferences under legacy's AsyncStorage key, so a user
// who finished onboarding in the RN app never sees it again. One provider
// is shared by the gate and every screen, which is what legacy's
// module-scope store was for.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'bootstrap.dart';
import 'providers.dart';

class OnboardingController extends Notifier<bool> {
  @override
  bool build() =>
      ref.watch(preferencesProvider).getString(PrefKeys.onboardingCompleted) ==
      '1';

  Future<void> markComplete() async {
    await ref
        .read(preferencesProvider)
        .setString(PrefKeys.onboardingCompleted, '1');
    state = true;
  }

  Future<void> reset() async {
    await ref.read(preferencesProvider).remove(PrefKeys.onboardingCompleted);
    state = false;
  }

  /// Re-reads the persisted flag.
  void refresh() => state = build();
}

/// Whether onboarding was completed.
final onboardingProvider = NotifierProvider<OnboardingController, bool>(
  OnboardingController.new,
);

/// Vehicles at startup. Legacy's gate counts them once, when it mounts, so
/// a user with cars (from an old install) skips onboarding even without the
/// flag. Overridden by bootstrap.
final initialVehicleCountProvider = Provider<int>((ref) => 0);

/// Legacy `showOnboarding`: not completed and no vehicles at startup.
bool showOnboarding({required bool completed, required int vehicleCount}) =>
    !completed && vehicleCount == 0;

/// The onboarding redirect: while onboarding shows, every location outside
/// `/onboarding` goes to the welcome screen (the App Lock redirect runs
/// first).
String? onboardingRedirect(bool show, Uri uri) {
  if (!show || uri.path.startsWith('/onboarding/')) return null;
  return '/onboarding/welcome';
}
