// Port of legacy-rn/src/ads/{context.ts,provider.android.tsx,sdk.android.ts}.
// Ads are Android-only; elsewhere [adsSdkProvider] is null and ads stay off.
import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// What the UMP SDK reports after a consent refresh.
typedef ConsentInfo = ({bool canRequestAds, bool privacyOptionsRequired});

/// The parts of the AdMob and UMP SDKs the app uses (a seam for tests).
abstract interface class AdsSdk {
  /// Refreshes consent and shows the form if one is required (legacy
  /// `AdsConsent.gatherConsent`).
  Future<ConsentInfo> gatherConsent();
  Future<void> showPrivacyOptionsForm();
  Future<ConsentInfo> consentInfo();
  Future<void> initialize();
}

class GoogleAdsSdk implements AdsSdk {
  @override
  Future<ConsentInfo> gatherConsent() async {
    final updated = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      updated.complete,
      (error) => updated.completeError(Exception(error.message)),
    );
    await updated.future;
    final dismissed = Completer<void>();
    await ConsentForm.loadAndShowConsentFormIfRequired((error) {
      if (error == null) {
        dismissed.complete();
      } else {
        dismissed.completeError(Exception(error.message));
      }
    });
    await dismissed.future;
    return consentInfo();
  }

  @override
  Future<void> showPrivacyOptionsForm() async {
    final dismissed = Completer<void>();
    await ConsentForm.showPrivacyOptionsForm((error) {
      if (error == null) {
        dismissed.complete();
      } else {
        dismissed.completeError(Exception(error.message));
      }
    });
    return dismissed.future;
  }

  @override
  Future<ConsentInfo> consentInfo() async {
    final info = ConsentInformation.instance;
    return (
      canRequestAds: await info.canRequestAds(),
      privacyOptionsRequired:
          await info.getPrivacyOptionsRequirementStatus() ==
          PrivacyOptionsRequirementStatus.required,
    );
  }

  @override
  Future<void> initialize() => MobileAds.instance.initialize();
}

final adsSdkProvider = Provider<AdsSdk?>(
  (ref) => Platform.isAndroid ? GoogleAdsSdk() : null,
);

class AdsState {
  const AdsState({this.ready = false, this.privacyOptionsRequired = false});
  final bool ready;
  final bool privacyOptionsRequired;

  AdsState copyWith({bool? ready, bool? privacyOptionsRequired}) => AdsState(
    ready: ready ?? this.ready,
    privacyOptionsRequired:
        privacyOptionsRequired ?? this.privacyOptionsRequired,
  );
}

/// Legacy `AdsProvider`. Nothing happens at launch: an eligible screen
/// calls [start]. Consent comes first, and a failure keeps ads off (never
/// inferred locally) until a later [start] retries.
class AdsController extends Notifier<AdsState> {
  Future<void>? _inFlight;
  var _initialized = false;

  @override
  AdsState build() => const AdsState();

  Future<void> start() {
    final sdk = ref.read(adsSdkProvider);
    if (sdk == null) return Future.value();
    return _inFlight ??= () async {
      try {
        final info = await sdk.gatherConsent();
        state = state.copyWith(
          privacyOptionsRequired: info.privacyOptionsRequired,
        );
        if (!info.canRequestAds) {
          state = state.copyWith(ready: false);
          return;
        }
        if (!_initialized) {
          await sdk.initialize();
          _initialized = true;
        }
        state = state.copyWith(ready: true);
      } catch (_) {
        state = state.copyWith(ready: false);
        _inFlight = null;
      }
    }();
  }

  /// Reopens the consent choices, then rechecks permission: a withdrawal
  /// removes ads; a late grant enables them.
  Future<void> showPrivacyOptions() async {
    final sdk = ref.read(adsSdkProvider);
    if (sdk == null) return;
    state = state.copyWith(ready: false);
    try {
      await sdk.showPrivacyOptionsForm();
      final info = await sdk.consentInfo();
      state = state.copyWith(
        privacyOptionsRequired: info.privacyOptionsRequired,
      );
      if (info.canRequestAds && !_initialized) {
        await sdk.initialize();
        _initialized = true;
      }
      state = state.copyWith(ready: info.canRequestAds);
    } catch (_) {
      // Keep ads hidden if the choices could not be read back.
    }
  }
}

final adsProvider = NotifierProvider<AdsController, AdsState>(
  AdsController.new,
);
