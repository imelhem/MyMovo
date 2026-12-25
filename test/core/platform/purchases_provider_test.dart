// Ports legacy-rn/test/unit/purchases/provider.test.tsx.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/core/platform/purchases/provider.dart';

import '../../support/fake_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeStore store;
  late ProviderContainer container;

  Future<void> start() async {
    container = ProviderContainer(
      overrides: [
        purchasesSupportedProvider.overrideWithValue(true),
        storeClientProvider.overrideWithValue(store),
      ],
    );
    addTearDown(container.dispose);
    container.read(purchasesProvider);
    await pumpEventQueue();
  }

  setUp(() => store = FakeStore());

  test('updates Pro immediately after purchase and restore, while '
      'cancellation is quiet', () async {
    await start();
    final controller = container.read(purchasesProvider.notifier);
    expect(container.read(purchasesProvider).ready, isTrue);
    expect(container.read(purchasesProvider).hasPro, isFalse);

    store.onPurchase = (_) async => null;
    expect(await controller.purchase(monthly), isFalse);
    expect(container.read(purchasesProvider).hasPro, isFalse);

    store.onPurchase = (_) async => proCustomer;
    expect(await controller.purchase(monthly), isTrue);
    expect(container.read(purchasesProvider).hasPro, isTrue);

    store.onRestore = () async => freeCustomer;
    expect(await controller.restore(), isFalse);
    expect(container.read(purchasesProvider).hasPro, isFalse);
  });

  test('keeps customer access when the store catalogue is temporarily '
      'unavailable', () async {
    store
      ..info = proCustomer
      ..offeringsError = StateError('offline');
    await start();
    final state = container.read(purchasesProvider);
    expect(state.ready, isTrue);
    expect(state.hasPro, isTrue);
    expect(state.packages, isEmpty);
  });

  test('a purchase error propagates', () async {
    await start();
    store.onPurchase = (_) async => throw StateError('billing');
    await expectLater(
      container.read(purchasesProvider.notifier).purchase(monthly),
      throwsStateError,
    );
  });

  test('a customer-info update from the store applies at once', () async {
    await start();
    store.listeners.single(proCustomer);
    expect(container.read(purchasesProvider).hasPro, isTrue);
  });

  test('unsupported platforms gate nothing and never call the store', () {
    final c = ProviderContainer(
      overrides: [
        purchasesSupportedProvider.overrideWithValue(false),
        storeClientProvider.overrideWithValue(store),
      ],
    );
    addTearDown(c.dispose);
    final state = c.read(purchasesProvider);
    expect(state.supported, isFalse);
    expect(state.ready, isTrue);
    expect(store.configures, 0);
  });
}
