import 'package:mymovo/core/platform/purchases/context.dart';
import 'package:mymovo/core/platform/purchases/store.dart';

const proCustomer = StoreCustomer(
  pro: ProEntitlement(isActive: true, expirationDate: null),
);
const freeCustomer = StoreCustomer();

const monthly = StorePackage(
  identifier: r'$rc_monthly',
  type: StorePackageType.monthly,
  priceString: r'$2.99',
);

/// A scripted store: set the next answers, then read what was called.
class FakeStore implements StoreClient {
  StoreCustomer info = freeCustomer;
  Object? infoError;
  List<StorePackage> offered = const [];
  Object? offeringsError;
  Future<StoreCustomer?> Function(StorePackage)? onPurchase;
  Future<StoreCustomer> Function()? onRestore;
  int configures = 0;
  int refreshes = 0;
  final listeners = <void Function(StoreCustomer)>[];

  @override
  Future<void> configure() async => configures++;

  @override
  Future<StoreCustomer> customerInfo() async {
    refreshes++;
    if (infoError != null) throw infoError!;
    return info;
  }

  @override
  Future<List<StorePackage>> packages() async {
    final error = offeringsError;
    offeringsError = null;
    if (error != null) throw error;
    return offered;
  }

  @override
  Future<StoreCustomer?> purchase(StorePackage package) => onPurchase!(package);

  @override
  Future<StoreCustomer> restore() => onRestore!();

  @override
  void addListener(void Function(StoreCustomer) listener) =>
      listeners.add(listener);

  @override
  void removeListener(void Function(StoreCustomer) listener) =>
      listeners.remove(listener);
}
