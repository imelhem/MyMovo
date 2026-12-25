// Port of legacy-rn/src/purchases/provider.tsx: RevenueCat customer status
// and offerings, refreshed on launch, on resume and each minute.
import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb, kReleaseMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'context.dart';
import 'store.dart';

/// Legacy `supported`: Android only.
final purchasesSupportedProvider = Provider<bool>(
  (ref) => !kIsWeb && Platform.isAndroid,
);

/// Test builds only: `--dart-define=MYMOVO_FORCE_PRO=true` grants Pro without
/// a store (iOS has none). Ignored in release builds, so it cannot ship.
const forceProForTesting =
    !kReleaseMode && bool.fromEnvironment('MYMOVO_FORCE_PRO');

final storeClientProvider = Provider<StoreClient>((ref) => RevenueCatStore());

class PurchasesController extends Notifier<PurchasesState> {
  late StoreClient _store;

  @override
  PurchasesState build() {
    if (forceProForTesting) {
      return const PurchasesState(
        supported: false,
        ready: true,
        customer: StoreCustomer(pro: ProEntitlement(isActive: true)),
      );
    }
    if (!ref.watch(purchasesSupportedProvider)) {
      return PurchasesState.unsupported;
    }
    _store = ref.watch(storeClientProvider);
    void update(StoreCustomer customer) =>
        state = state.copyWith(customer: customer, checkedAt: DateTime.now());
    _store.addListener(update);
    final lifecycle = AppLifecycleListener(
      onResume: () => unawaited(refresh().catchError((_) {})),
    );
    final timer = Timer.periodic(const Duration(minutes: 1), (_) {
      state = state.copyWith(checkedAt: DateTime.now());
      final current = WidgetsBinding.instance.lifecycleState;
      if (current == null || current == AppLifecycleState.resumed) {
        unawaited(refresh().catchError((_) {}));
      }
    });
    ref.onDispose(() {
      _store.removeListener(update);
      lifecycle.dispose();
      timer.cancel();
    });
    Future.microtask(() => refresh().catchError((_) {}));
    return const PurchasesState(supported: true, ready: false);
  }

  /// Legacy `refresh`. Customer status is independent of the store catalogue
  /// being available: a failing offerings call keeps the fresh status.
  Future<void> refresh() async {
    if (!state.supported) return;
    try {
      await _store.configure();
      final customer = await _store.customerInfo();
      state = state.copyWith(customer: customer, checkedAt: DateTime.now());
      final packages = await _store.packages();
      state = state.copyWith(packages: packages);
    } finally {
      state = state.copyWith(ready: true);
    }
  }

  /// Legacy `purchase`: false when cancelled; other errors propagate.
  Future<bool> purchase(StorePackage package) async {
    if (!state.supported) return false;
    await _store.configure();
    final customer = await _store.purchase(package);
    if (customer == null) return false;
    state = state.copyWith(customer: customer, checkedAt: DateTime.now());
    return hasActivePro(customer);
  }

  Future<bool> restore() async {
    if (!state.supported) return false;
    await _store.configure();
    final customer = await _store.restore();
    state = state.copyWith(customer: customer, checkedAt: DateTime.now());
    return hasActivePro(customer);
  }
}

final purchasesProvider = NotifierProvider<PurchasesController, PurchasesState>(
  PurchasesController.new,
);
