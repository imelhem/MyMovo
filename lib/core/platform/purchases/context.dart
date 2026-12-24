// Port of legacy-rn/src/purchases/context.ts: the free-tier vehicle limit
// and the purchases state screens read.
import 'package:flutter_riverpod/flutter_riverpod.dart';

const freeVehicleLimit = 1;

/// Legacy `canAddVehicle`.
bool canAddVehicle(int count, bool pro) => pro || count < freeVehicleLimit;

/// What screens read from the store. The package list, purchase and restore
/// arrive with the RevenueCat provider (phase 6).
class PurchasesState {
  const PurchasesState({
    required this.supported,
    required this.ready,
    required this.hasPro,
  });

  final bool supported;
  final bool ready;
  final bool hasPro;
}

/// Legacy `PurchasesContext` default: unsupported, so nothing is gated.
/// The RevenueCat provider (phase 6) overrides it.
final purchasesProvider = Provider<PurchasesState>(
  (ref) => const PurchasesState(supported: false, ready: true, hasPro: false),
);
