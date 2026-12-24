// Legacy `t('insurance.type.<type>', { defaultValue: type })` and
// `t('insurance.status.<status>')`.
import '../../data/insurance/insurance.dart';
import '../../l10n/gen/app_localizations.dart';

/// Free-text types the app does not know show as stored.
String policyTypeLabel(AppLocalizations l, String type) => switch (type) {
  'Comprehensive' => l.insuranceTypeComprehensive,
  'ThirdParty' => l.insuranceTypeThirdParty,
  'Liability' => l.insuranceTypeLiability,
  'Collision' => l.insuranceTypeCollision,
  'Other' => l.insuranceTypeOther,
  _ => type,
};

String policyStatusLabel(AppLocalizations l, PolicyStatus status) =>
    switch (status) {
      PolicyStatus.active => l.insuranceStatusActive,
      PolicyStatus.pending => l.insuranceStatusPending,
      PolicyStatus.expired => l.insuranceStatusExpired,
      PolicyStatus.cancelled => l.insuranceStatusCancelled,
    };
