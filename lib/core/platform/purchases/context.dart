// Port of legacy-rn/src/purchases/context.ts: the free-tier vehicle limit,
// the Pro entitlement check and the purchases state screens read.
const freeVehicleLimit = 1;

/// Legacy `canAddVehicle`.
bool canAddVehicle(int count, bool pro) => pro || count < freeVehicleLimit;

/// The `pro` entitlement as the store reports it.
class ProEntitlement {
  const ProEntitlement({required this.isActive, this.expirationDate});

  final bool isActive;

  /// ISO-8601, or null for a lifetime entitlement.
  final String? expirationDate;
}

/// What a customer-info answer carries for this app: its active `pro`
/// entitlement, if any.
class StoreCustomer {
  const StoreCustomer({this.pro});

  final ProEntitlement? pro;
}

enum StorePackageType { weekly, monthly, annual, other }

/// A store package, reduced to what the Pro screen shows. [native] is the
/// SDK object the store needs back to buy it.
class StorePackage {
  const StorePackage({
    required this.identifier,
    required this.type,
    required this.priceString,
    this.native,
  });

  final String identifier;
  final StorePackageType type;
  final String priceString;
  final Object? native;
}

/// Legacy `hasActivePro`: a cached subscription never grants access past its
/// expiration, and an unreadable date grants nothing.
bool hasActivePro(StoreCustomer? info, [DateTime? now]) {
  final entitlement = info?.pro;
  if (entitlement == null || !entitlement.isActive) return false;
  final expiry = entitlement.expirationDate;
  if (expiry == null) return true;
  final date = DateTime.tryParse(expiry);
  return date != null && date.isAfter(now ?? DateTime.now());
}

class PurchasesState {
  const PurchasesState({
    required this.supported,
    required this.ready,
    this.customer,
    this.packages = const [],
    this.checkedAt,
  });

  /// Legacy `PurchasesContext` default: unsupported, so nothing is gated.
  static const unsupported = PurchasesState(supported: false, ready: true);

  final bool supported;
  final bool ready;
  final StoreCustomer? customer;
  final List<StorePackage> packages;

  /// Legacy `now`: re-evaluated each minute so an expiry takes effect.
  final DateTime? checkedAt;

  bool get hasPro => hasActivePro(customer, checkedAt);

  PurchasesState copyWith({
    bool? ready,
    StoreCustomer? customer,
    List<StorePackage>? packages,
    DateTime? checkedAt,
  }) => PurchasesState(
    supported: supported,
    ready: ready ?? this.ready,
    customer: customer ?? this.customer,
    packages: packages ?? this.packages,
    checkedAt: checkedAt ?? this.checkedAt,
  );
}
