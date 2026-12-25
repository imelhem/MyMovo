// The RevenueCat calls legacy-rn/src/purchases/provider.tsx makes, behind an
// interface so the provider logic is testable without the SDK.
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import 'context.dart';

// RevenueCat public Android SDK key (same as legacy); no Google service
// credentials belong in the app.
const _androidApiKey = 'goog_DhsnYtpGHoylezNqvUVHTkbfNXm';

abstract class StoreClient {
  Future<void> configure();
  Future<StoreCustomer> customerInfo();

  /// The default offering's packages.
  Future<List<StorePackage>> packages();

  /// Null when the user cancelled.
  Future<StoreCustomer?> purchase(StorePackage package);
  Future<StoreCustomer> restore();
  void addListener(void Function(StoreCustomer) listener);
  void removeListener(void Function(StoreCustomer) listener);
}

StoreCustomer _customer(CustomerInfo info) {
  final pro = info.entitlements.active['pro'];
  return StoreCustomer(
    pro: pro == null
        ? null
        : ProEntitlement(
            isActive: pro.isActive,
            expirationDate: pro.expirationDate,
          ),
  );
}

StorePackageType _type(PackageType type) => switch (type) {
  PackageType.weekly => StorePackageType.weekly,
  PackageType.monthly => StorePackageType.monthly,
  PackageType.annual => StorePackageType.annual,
  _ => StorePackageType.other,
};

class RevenueCatStore implements StoreClient {
  Future<void>? _configured;
  final _listeners =
      <void Function(StoreCustomer), CustomerInfoUpdateListener>{};

  /// Legacy `configure`: once, retried after a failure.
  @override
  Future<void> configure() => _configured ??=
      () async {
        if (!await Purchases.isConfigured) {
          await Purchases.configure(PurchasesConfiguration(_androidApiKey));
        }
      }().catchError((Object error) {
        _configured = null;
        throw error;
      });

  @override
  Future<StoreCustomer> customerInfo() async =>
      _customer(await Purchases.getCustomerInfo());

  @override
  Future<List<StorePackage>> packages() async {
    final offerings = await Purchases.getOfferings();
    return [
      for (final p
          in offerings.all['default']?.availablePackages ?? <Package>[])
        StorePackage(
          identifier: p.identifier,
          type: _type(p.packageType),
          priceString: p.storeProduct.priceString,
          native: p,
        ),
    ];
  }

  @override
  Future<StoreCustomer?> purchase(StorePackage package) async {
    try {
      final result = await Purchases.purchase(
        PurchaseParams.package(package.native! as Package),
      );
      return _customer(result.customerInfo);
    } on PlatformException catch (e) {
      if (PurchasesErrorHelper.getErrorCode(e) ==
          PurchasesErrorCode.purchaseCancelledError) {
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<StoreCustomer> restore() async =>
      _customer(await Purchases.restorePurchases());

  @override
  void addListener(void Function(StoreCustomer) listener) {
    void native(CustomerInfo info) => listener(_customer(info));
    _listeners[listener] = native;
    Purchases.addCustomerInfoUpdateListener(native);
  }

  @override
  void removeListener(void Function(StoreCustomer) listener) {
    final native = _listeners.remove(listener);
    if (native != null) Purchases.removeCustomerInfoUpdateListener(native);
  }
}
