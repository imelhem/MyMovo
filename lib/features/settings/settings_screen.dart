// Port of legacy-rn/src/app/(tabs)/settings.tsx: the Settings tab, a list of
// sections that open the settings, vehicle, data and about screens.
import '../../core/platform/ads/ads.dart';
import '../../core/platform/ads/ad_widgets.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/ionicons.dart';
import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/platform/purchases/provider.dart';
import '../../core/utils/device_media.dart';
import '../../data/users/users.dart';
import '../../l10n/gen/app_localizations.dart';
import '../reports/ui/budget_card.dart';
import '../../shared/hooks/dynamic_type.dart';
import '../../shared/widgets/main_tabs_header.dart';
import '../../shared/widgets/language_selector.dart' show languageNames;
import '../../shared/widgets/tw.dart';

/// Legacy `APP_STORE_URL`.
const appStoreUrl = 'https://play.google.com/store/apps/details?id=mymovo.mypp';

String userRoleLabel(AppLocalizations l, UserRole role) => switch (role) {
  UserRole.owner => l.maintenanceUsersRoleOwner,
  UserRole.manager => l.maintenanceUsersRoleManager,
  UserRole.driver => l.maintenanceUsersRoleDriver,
  UserRole.viewer => l.maintenanceUsersRoleViewer,
};

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsState();
}

class _SettingsState extends ConsumerState<SettingsScreen> {
  var _shareNotice = '';
  var _sharing = false;

  Future<void> _share(AppLocalizations l) async {
    if (_sharing) return;
    setState(() {
      _sharing = true;
      _shareNotice = '';
    });
    try {
      await ref
          .read(deviceMediaProvider)
          .shareText(
            '${l.settingsRowsShareMessage}\n$appStoreUrl',
            title: 'myMovo',
          );
    } catch (_) {
      if (mounted) setState(() => _shareNotice = l.settingsRowsShareFailed);
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final purchases = ref.watch(purchasesProvider);
    final session = ref.watch(sessionProvider);
    final language = ref.watch(languageProvider).languageCode;
    final user = session.user;
    final settings = ref.watch(settingsProvider);
    final currency = settings.currency == 'custom'
        ? settings.customCurrencyCode
        : settings.currency;
    final formats = [
      settings.odometerUnit,
      currency,
    ].where((x) => x.isNotEmpty).join(' · ');
    void open(String location) => context.openLegacy(location);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MainTabsHeader(title: l.settingsTitle, showVehicleSelector: false),
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(sp(4), sp(4), sp(4), sp(16)),
            children: [
              for (final section in <Widget>[
                if (ref.watch(adsProvider).privacyOptionsRequired)
                  const AdPrivacyOptions(),
                SettingsSection(
                  title: l.settingsGeneral,
                  children: [
                    SettingsRow(
                      icon: Ionicons.optionsIcon,
                      // App UI design: not "Settings" again inside Settings.
                      label: l.settingsRowsFormats,
                      sublabel: l.settingsRowsSettingsHint,
                      // App UI design: the current unit and currency.
                      value: formats,
                      onTap: () => open('/app-settings'),
                    ),
                    // App UI design: the Reports overview's budget.
                    SettingsRow(
                      icon: Ionicons.walletOutline,
                      label: l.reportsBudgetMonthly,
                      value: switch (ref.watch(budgetProvider)) {
                        final b? => ref.watch(appFormatProvider).money(b),
                        null => l.reportsBudgetNotSet,
                      },
                      onTap: () => editBudget(context, ref),
                    ),
                    SettingsRow(
                      icon: Ionicons.languageOutline,
                      label: l.settingsLanguageLabel,
                      value: languageNames[language],
                      onTap: () => open('/language'),
                    ),
                    if (user != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 16,
                        ),
                        child: Row(
                          spacing: sp(3),
                          children: [
                            Expanded(
                              child: Text(
                                user.name,
                                style: tw(
                                  TwSize.base,
                                  TwWeight.regular,
                                  p.foreground,
                                ).copyWith(fontSize: 16),
                              ),
                            ),
                            if (user.role != null)
                              Text(
                                userRoleLabel(l, user.role!),
                                style: tw(
                                  TwSize.base,
                                  TwWeight.regular,
                                  p.foregroundMuted,
                                ).copyWith(fontSize: 15),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
                SettingsSection(
                  title: l.settingsVehicle,
                  children: [
                    SettingsRow(
                      icon: Ionicons.shieldCheckmarkOutline,
                      label: l.maintenanceSafetyTitle,
                      sublabel: l.maintenanceSafetySettingsHint,
                      onTap: () => open('/safety-checks'),
                    ),
                    SettingsRow(
                      icon: Ionicons.bus,
                      label: l.vehiclesDetailGarage,
                      sublabel: l.maintenanceFleetSubtitle,
                      onTap: () => open('/garage'),
                    ),
                    SettingsRow(
                      icon: Ionicons.people,
                      label: l.maintenanceDriversTitle,
                      sublabel: l.maintenanceDriversSubtitle,
                      onTap: () => open('/maintenance/drivers'),
                    ),
                    SettingsRow(
                      icon: Ionicons.construct,
                      label: l.settingsRowsServiceHistory,
                      sublabel: l.settingsRowsServiceHistoryHint,
                      onTap: () => open('/maintenance'),
                    ),
                    SettingsRow(
                      icon: Ionicons.notifications,
                      label: l.maintenanceUnifiedDashboardTitle,
                      sublabel: l.maintenanceUnifiedScopeHint,
                      onTap: () => open('/maintenance/reminders'),
                    ),
                    SettingsRow(
                      icon: Ionicons.shieldCheckmarkOutline,
                      label: l.insuranceTitle,
                      sublabel: l.insuranceListEntryHint,
                      onTap: () => open('/insurance'),
                    ),
                  ],
                ),
                SettingsSection(
                  title: l.settingsManage,
                  children: [
                    if (session.can(UserAction.manageUsers))
                      SettingsRow(
                        icon: Ionicons.lockClosedOutline,
                        label: l.maintenanceUsersAppLock,
                        sublabel: l.maintenanceUsersAppLockHint,
                        onTap: () => open('/users'),
                      ),
                    SettingsRow(
                      icon: Ionicons.libraryOutline,
                      label: l.settingsRowsAppAssets,
                      sublabel: l.settingsRowsAppAssetsHint,
                      onTap: () => open('/manage-data'),
                    ),
                    SettingsRow(
                      icon: Ionicons.checkboxOutline,
                      label: l.settingsRowsChecklists,
                      sublabel: l.settingsRowsChecklistsHint,
                      onTap: () => open('/checklists'),
                    ),
                  ],
                ),
                // One row: export and restore share a screen (legacy).
                SettingsSection(
                  title: l.settingsData,
                  children: [
                    if (session.can(UserAction.manageSettings))
                      SettingsRow(
                        icon: Ionicons.cloudUploadOutline,
                        label: l.settingsRowsExportData,
                        sublabel: l.settingsRowsExportDataHint,
                        onTap: () => open('/backup'),
                      ),
                  ],
                ),
                // App UI design: Pro is a filled card after the data, not
                // the first thing on the tab.
                if (purchases.supported)
                  _ProCard(
                    title: purchases.hasPro
                        ? l.settingsProActive
                        : l.settingsProUpgrade,
                    features: l.settingsProFeatures,
                    onTap: () => open('/pro'),
                  ),
                SettingsSection(
                  title: l.settingsAbout,
                  children: [
                    SettingsRow(
                      icon: Ionicons.shareSocialOutline,
                      label: l.settingsRowsShareApp,
                      sublabel: l.settingsRowsShareAppHint,
                      note: _shareNotice.isNotEmpty ? _shareNotice : null,
                      onTap: () => _share(l),
                    ),
                    SettingsRow(
                      icon: Ionicons.informationCircleOutline,
                      label: l.settingsRowsAboutVehico,
                      sublabel: l.commonAppSlogan,
                      onTap: () => open('/about'),
                    ),
                    SettingsRow(
                      icon: Ionicons.documentTextOutline,
                      label: l.aboutRowsPrivacyPolicy,
                      sublabel: l.aboutRowsPrivacyPolicyHint,
                      onTap: () => open('/privacy'),
                    ),
                  ],
                ),
              ].indexed)
                Padding(
                  padding: EdgeInsets.only(top: section.$1 == 0 ? 0 : sp(5)),
                  child: section.$2,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Legacy `Section`: an uppercase caption over a card of rows.
class SettingsSection extends StatelessWidget {
  const SettingsSection({
    super.key,
    required this.title,
    required this.children,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: sp(1),
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(sp(2), 0, sp(2), sp(1)),
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: tw(
                TwSize.sm,
                TwWeight.semibold,
                p.foregroundMuted,
              ).copyWith(fontSize: scaledFontSize(context, 15, max: 18)),
            ),
          ),
        ),
        // App UI design: borderless card, rows split by hairlines.
        Container(
          clipBehavior: Clip.antiAlias,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, child) in children.indexed) ...[
                if (i > 0)
                  Container(
                    height: 1,
                    margin: const EdgeInsets.symmetric(horizontal: 12),
                    color: p.background,
                  ),
                child,
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Legacy `SettingsRow`.
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.sublabel,
    this.value,
    this.note,
  });

  /// Kept for callers; the App UI rows show no icon.
  final IconData icon;
  final String label;

  /// What the row leads to; read to screen readers, not shown.
  final String? sublabel;

  /// The current setting, at the row's end ("English").
  final String? value;

  /// A visible line under the label, for a notice such as a failed share.
  final String? note;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Semantics(
      button: true,
      hint: sublabel,
      child: Pressed(
        opacity: 0.7,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          child: Row(
            spacing: sp(3),
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: scaledFontSize(context, 16, max: 20),
                        fontWeight: FontWeight.w400,
                        color: p.foreground,
                      ),
                    ),
                    if ((note ?? '').isNotEmpty)
                      Text(
                        note!,
                        style: TextStyle(
                          fontSize: scaledFontSize(context, 13, max: 16),
                          color: p.foregroundMuted,
                        ),
                      ),
                  ],
                ),
              ),
              if ((value ?? '').isNotEmpty)
                Text(
                  value!,
                  style: TextStyle(
                    fontSize: scaledFontSize(context, 15, max: 18),
                    color: p.foregroundMuted,
                  ),
                ),
              Icon(
                rtl ? Ionicons.chevronBack : Ionicons.chevronForward,
                size: 18,
                color: p.foregroundMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProCard extends StatelessWidget {
  const _ProCard({
    required this.title,
    required this.features,
    required this.onTap,
  });

  final String title;
  final String features;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    const onHero = Color(0xFFFFFFFF);
    return Pressed(
      key: const Key('settings-pro-card'),
      semanticLabel: 'myMovo Pro. $title',
      opacity: 0.85,
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: sp(4), vertical: sp(3.5)),
        decoration: BoxDecoration(
          color: p.hero,
          borderRadius: BorderRadius.circular(20),
        ),
        child: ExcludeSemantics(
          child: Row(
            spacing: sp(3),
            children: [
              const Icon(Ionicons.sparklesOutline, size: 22, color: onHero),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(title, style: tw(TwSize.base, TwWeight.bold, onHero)),
                    Text(
                      features,
                      style: tw(TwSize.sm, TwWeight.regular, onHero),
                    ),
                  ],
                ),
              ),
              Icon(
                Directionality.of(context) == TextDirection.rtl
                    ? Ionicons.chevronBack
                    : Ionicons.chevronForward,
                size: 16,
                color: onHero,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
