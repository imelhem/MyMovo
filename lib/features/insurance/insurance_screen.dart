// Port of legacy-rn/src/app/insurance.tsx: the policy list, scoped to one
// vehicle or (with the "All vehicles" chip) the fleet. Chips, sort and
// countdowns all use the derived status, never the stored one.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/ionicons.dart';
import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import '../../data/insurance/insurance.dart';
import '../../data/users/users.dart' show UserAction;
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/alert.dart';
import '../../shared/focus_task.dart';
import '../../shared/widgets/app_footer.dart';
import '../../shared/widgets/empty_screen.dart';
import '../../shared/widgets/fab.dart';
import '../../shared/widgets/screen_header.dart';
import '../../shared/widgets/swipeable_row.dart';
import '../../shared/widgets/tw.dart';
import 'insurance_labels.dart';

/// Matches the data layer's summary window.
const _soonDays = defaultSoonDays;

/// Shown in place of a money figure that does not exist yet.
const _dash = '—';

bool _expiringSoon(InsurancePolicy p) {
  final remaining = daysUntilExpiry(p.endDate);
  return remaining != null && remaining >= 0 && remaining <= _soonDays;
}

/// Chip colour and label. An active policy inside the warning window is
/// amber (the state to act on); cancelled is muted, not danger.
({Color color, String label}) _statusView(
  InsurancePolicy policy,
  AppPalette p,
  AppLocalizations l,
) => switch (policy.effective()) {
  PolicyStatus.cancelled => (
    color: p.foregroundMuted,
    label: l.insuranceStatusCancelled,
  ),
  PolicyStatus.expired => (color: p.danger, label: l.insuranceStatusExpired),
  PolicyStatus.pending => (color: p.teal, label: l.insuranceStatusPending),
  PolicyStatus.active when _expiringSoon(policy) => (
    color: p.amber,
    label: l.insuranceStatusExpiringSoon,
  ),
  PolicyStatus.active => (color: p.live, label: l.insuranceStatusActive),
};

/// Most urgent first: expiring soon, live, pending, expired, cancelled.
int _sortRank(InsurancePolicy policy) => switch (policy.effective()) {
  PolicyStatus.cancelled => 4,
  PolicyStatus.expired => 3,
  PolicyStatus.pending => 2,
  PolicyStatus.active => _expiringSoon(policy) ? 0 : 1,
};

/// Legacy sort: rank, then days left (open-ended last), then newest id.
List<InsurancePolicy> sortPolicies(List<InsurancePolicy> policies) {
  const far = 1 << 53;
  int remaining(InsurancePolicy p) => daysUntilExpiry(p.endDate) ?? far;
  return [...policies]..sort((a, b) {
    final rank = _sortRank(a) - _sortRank(b);
    if (rank != 0) return rank;
    final days = remaining(a) - remaining(b);
    if (days != 0) return days;
    return b.id - a.id;
  });
}

class InsuranceScreen extends ConsumerStatefulWidget {
  const InsuranceScreen({super.key, this.vehicleParam});

  final String? vehicleParam;

  @override
  ConsumerState<InsuranceScreen> createState() => _InsuranceScreenState();
}

enum _PolicyAction { cancel, delete }

class _InsuranceScreenState extends ConsumerState<InsuranceScreen>
    with FocusTask<InsuranceScreen> {
  var _vehicles = <Vehicle>[];

  /// Legacy `appliedRoute`; [_routeApplied] stands in for "not undefined".
  String? _appliedRoute;
  var _routeApplied = false;

  /// Legacy `scopeId`: unresolved until the first load, null is the fleet.
  var _scopeResolved = false;
  int? _scopeId;
  var _policies = <InsurancePolicy>[];
  InsuranceSummary? _summary;

  @override
  String get focusPath => '/insurance';

  @override
  Future<void> load(bool Function() isCurrent) async {
    final db = ref.read(databaseProvider);
    final settings = ref.read(settingsRepositoryProvider);
    final list = await VehicleRepository(db).all();
    final last = await settings.lastVehicleId();
    final param = widget.vehicleParam;
    final requested = param != null ? int.tryParse(param) : last;
    final routeChanged = _routeApplied ? param != _appliedRoute : param != null;
    final wanted = routeChanged || !_scopeResolved ? requested : _scopeId;
    final int? resolved = !routeChanged && _scopeResolved && _scopeId == null
        ? null
        : list.any((v) => v.id == wanted)
        ? wanted
        : list.firstOrNull?.id;
    final rows = await InsuranceRepository(db).list(resolved);
    final totals = summarizeInsurancePolicies(rows);
    if (!isCurrent()) return;
    setState(() {
      _appliedRoute = param;
      _routeApplied = true;
      _vehicles = list;
      _scopeResolved = true;
      _scopeId = resolved;
      _policies = sortPolicies(rows);
      _summary = totals;
    });
  }

  void _setScope(int? id) {
    setState(() => _scopeId = id);
    unawaited(refresh());
  }

  void _selectVehicle(int id) {
    _setScope(id);
    ref
        .read(settingsRepositoryProvider)
        .setLastVehicleId(id)
        .catchError((_) {});
  }

  /// The fleet scope; the last vehicle is remembered so toggling back
  /// restores it.
  Future<void> _toggleAllVehicles() async {
    final settings = ref.read(settingsRepositoryProvider);
    final scope = _scopeId;
    if (scope != null) {
      await settings.setLastVehicleId(scope);
      _setScope(null);
      return;
    }
    final last = await settings.lastVehicleId();
    final restored = last != null && _vehicles.any((v) => v.id == last)
        ? last
        : _vehicles.firstOrNull?.id;
    _setScope(restored);
    if (restored != null) {
      settings.setLastVehicleId(restored).catchError((_) {});
    }
  }

  void _openForm([int? id]) => context.openLegacy(
    id != null
        ? '/insurance-form?id=$id'
        : _scopeId != null
        ? '/insurance-form?vehicleId=$_scopeId'
        : '/insurance-form',
  );

  Future<void> _confirmCancel(InsurancePolicy policy) async {
    final l = AppLocalizations.of(context);
    final ok = await showAlertButtons<bool>(
      context,
      l.insuranceListCancelTitle,
      l.insuranceListCancelMessage(policy.provider),
      [
        AlertButton(l.commonCancel, false, style: AlertButtonStyle.cancel),
        AlertButton(l.insuranceListCancelPolicy, true),
      ],
    );
    if (ok != true) return;
    await InsuranceRepository(ref.read(databaseProvider)).cancel(policy.id);
    await refresh();
  }

  Future<void> _confirmDelete(InsurancePolicy policy) async {
    final l = AppLocalizations.of(context);
    final ok = await showAlertButtons<bool>(
      context,
      l.insuranceListDeleteTitle,
      l.insuranceListDeleteMessage(policy.provider),
      [
        AlertButton(l.commonCancel, false, style: AlertButtonStyle.cancel),
        AlertButton(l.commonDelete, true, style: AlertButtonStyle.destructive),
      ],
    );
    if (ok != true) return;
    await InsuranceRepository(ref.read(databaseProvider)).delete(policy.id);
    await refresh();
  }

  /// Long-press menu: cancelling first (it keeps the renewal history), a
  /// hard delete after it for mis-entries.
  Future<void> _promptActions(InsurancePolicy policy) async {
    final l = AppLocalizations.of(context);
    final session = ref.read(sessionProvider);
    final status = policy.effective();
    final cancellable =
        session.can(UserAction.edit) &&
        (status == PolicyStatus.active || status == PolicyStatus.pending);
    final canDelete = session.can(UserAction.delete);
    if (!cancellable && !canDelete) return;
    final action = await showAlertButtons<_PolicyAction?>(
      context,
      policy.provider,
      null,
      [
        if (cancellable)
          AlertButton(l.insuranceListCancelPolicy, _PolicyAction.cancel),
        if (canDelete)
          AlertButton(
            l.commonDelete,
            _PolicyAction.delete,
            style: AlertButtonStyle.destructive,
          ),
        AlertButton(l.commonCancel, null, style: AlertButtonStyle.cancel),
      ],
    );
    if (!mounted) return;
    switch (action) {
      case _PolicyAction.cancel:
        await _confirmCancel(policy);
      case _PolicyAction.delete:
        await _confirmDelete(policy);
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final canCreate = ref.watch(
      sessionProvider.select((s) => s.can(UserAction.create)),
    );
    return Scaffold(
      backgroundColor: p.background,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: sp(4)),
                  child: ScreenHeader(
                    title: l.insuranceTitle,
                    vehicles: _vehicles,
                    selectedId: _scopeId,
                    onSelectVehicle: _selectVehicle,
                    backTo: '/settings',
                    actions: [_allVehiclesChip(p, l)],
                  ),
                ),
                Expanded(child: _body(p, l)),
                const AppFooter(),
              ],
            ),
            if (canCreate)
              Fab(onTap: _openForm, icon: Ionicons.shieldCheckmarkOutline),
          ],
        ),
      ),
    );
  }

  Widget _body(AppPalette p, AppLocalizations l) {
    if (failed) return LoadError(onRetry: retry);
    if (loading) {
      return Center(child: CircularProgressIndicator(color: p.brand));
    }
    if (_vehicles.isEmpty) {
      return EmptyScreen(
        title: l.insuranceListNoVehiclesTitle,
        description: l.insuranceListNoVehiclesHint,
      );
    }
    if (_policies.isEmpty) {
      return EmptyScreen(
        title: l.insuranceListEmptyTitle,
        description: l.insuranceListEmptyHint,
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
      itemCount: _policies.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, i) => i == 0
          ? _summaryTiles(p, l)
          : _PolicyCard(
              policy: _policies[i - 1],
              onOpen: () => _openForm(_policies[i - 1].id),
              onLongPress: () => _promptActions(_policies[i - 1]),
              onDelete: () => _confirmDelete(_policies[i - 1]),
            ),
    );
  }

  /// A zero total means "no active policy", not free cover, so the money
  /// tiles show a dash until a policy is in force.
  Widget _summaryTiles(AppPalette p, AppLocalizations l) {
    final f = ref.watch(appFormatProvider);
    final s = _summary;
    final hasActive = (s?.activeCount ?? 0) > 0;
    final moneyTone = hasActive ? p.foreground : p.foregroundMuted;
    final cheapest = s?.cheapestActivePremium;
    return Padding(
      padding: EdgeInsets.only(bottom: sp(2)),
      child: Column(
        spacing: sp(3),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: sp(3),
            children: [
              _Tile(
                label: l.insuranceListActivePolicies,
                value: '${s?.activeCount ?? 0}',
                tone: p.live,
              ),
              _Tile(
                label: l.insuranceListExpiringSoon,
                value: '${s?.expiringSoonCount ?? 0}',
                tone: p.amber,
              ),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: sp(3),
            children: [
              _Tile(
                label: l.insuranceListAnnualPremium,
                value: hasActive ? f.money(s?.activeAnnualPremium ?? 0) : _dash,
                tone: moneyTone,
              ),
              _Tile(
                label: l.insuranceListCheapestPremium,
                value: cheapest != null ? f.money(cheapest) : _dash,
                tone: moneyTone,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _allVehiclesChip(AppPalette p, AppLocalizations l) {
    final on = _scopeResolved && _scopeId == null;
    return Semantics(
      selected: on,
      child: Pressed(
        opacity: 0.8,
        semanticLabel: l.insuranceListAllVehicles,
        onTap: _toggleAllVehicles,
        child: Container(
          padding: EdgeInsetsDirectional.fromSTEB(sp(3), sp(2), sp(2.5), sp(2)),
          decoration: BoxDecoration(
            color: on ? p.brand : p.card,
            border: Border.all(color: on ? p.brand : p.border),
            borderRadius: BorderRadius.circular(999),
          ),
          child: ExcludeSemantics(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: sp(1.5),
              children: [
                Icon(
                  Ionicons.albumsOutline,
                  size: 16,
                  color: on ? p.onBrand : p.foregroundMuted,
                ),
                Text(
                  l.insuranceListAllVehicles,
                  maxLines: 1,
                  style: tw(
                    TwSize.sm,
                    TwWeight.semibold,
                    on ? p.onBrand : p.foreground,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.label, required this.value, required this.tone});
  final String label;
  final String value;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final labelStyle = tw(TwSize.px11, TwWeight.medium, p.foregroundMuted);
    return Expanded(
      child: Container(
        padding: EdgeInsets.all(sp(3)),
        decoration: BoxDecoration(
          color: p.card,
          border: Border.all(color: p.border),
          borderRadius: BorderRadius.circular(radius2xl),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: sp(0.5),
          children: [
            Text(
              label.toUpperCase(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              // `tracking-wide`: 0.025em.
              style: labelStyle.copyWith(letterSpacing: 11 * 0.025),
            ),
            // `adjustsFontSizeToFit` with `minimumFontScale` 0.7.
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                value,
                maxLines: 1,
                style: tw(TwSize.lg, TwWeight.semibold, tone, mono: true),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PolicyCard extends ConsumerWidget {
  const _PolicyCard({
    required this.policy,
    required this.onOpen,
    required this.onLongPress,
    required this.onDelete,
  });

  final InsurancePolicy policy;
  final VoidCallback onOpen;
  final VoidCallback onLongPress;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final f = ref.watch(appFormatProvider);
    final tone = _statusView(policy, p, l);
    final status = policy.effective();
    final remaining = daysUntilExpiry(policy.endDate);
    final dateRange = ltrIsolate(
      '${policy.startDate} – ${policy.endDate ?? l.insuranceListOpenEnded}',
    );
    // An expired policy says how long ago it lapsed, an in-force one how
    // long is left; cancelled gets neither.
    final countdownDays = status == PolicyStatus.expired
        ? remaining
        : status == PolicyStatus.active && _expiringSoon(policy)
        ? remaining
        : null;
    final tint = tone.color.withAlpha(0x1F);
    final subtitle = ltrIsolate(
      [
        policy.policyNumber,
        policyTypeLabel(l, policy.policyType),
      ].whereType<String>().where((s) => s.isNotEmpty).join(' · '),
    );
    final small = tw(TwSize.px11, TwWeight.semibold, tone.color, mono: true);

    return SwipeableRow(
      onDelete: onDelete,
      child: Pressed(
        opacity: 0.8,
        semanticLabel: policy.provider,
        onTap: onOpen,
        onLongPress: onLongPress,
        child: Container(
          padding: EdgeInsets.all(sp(4)),
          decoration: BoxDecoration(
            color: p.card,
            border: Border.all(color: p.border),
            borderRadius: BorderRadius.circular(radius2xl),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: sp(2),
            children: [
              Row(
                spacing: sp(3),
                children: [
                  Container(
                    width: sp(11),
                    height: sp(11),
                    decoration: BoxDecoration(
                      color: tint,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Ionicons.shieldCheckmarkOutline,
                      size: 20,
                      color: tone.color,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: sp(0.5),
                      children: [
                        Text(
                          policy.provider,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: tw(
                            TwSize.base,
                            TwWeight.semibold,
                            p.foreground,
                          ),
                        ),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: tw(
                            TwSize.xs,
                            TwWeight.regular,
                            p.foregroundMuted,
                            mono: true,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    f.money(policy.premium),
                    style: tw(
                      TwSize.lg,
                      TwWeight.semibold,
                      p.foreground,
                      mono: true,
                    ),
                  ),
                ],
              ),
              Row(
                spacing: sp(2),
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: sp(2),
                    children: [
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: sp(2),
                          vertical: sp(0.5),
                        ),
                        decoration: BoxDecoration(
                          color: tint,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(tone.label, style: small),
                      ),
                      if (countdownDays != null)
                        Text(
                          countdownDays >= 0
                              ? l.insuranceListDaysLeft(countdownDays)
                              : l.insuranceListDaysAgo(countdownDays.abs()),
                          style: small.copyWith(
                            color: status == PolicyStatus.expired
                                ? p.danger
                                : p.amber,
                          ),
                        ),
                    ],
                  ),
                  Expanded(
                    child: Text(
                      dateRange,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tw(
                        TwSize.xs,
                        TwWeight.regular,
                        p.foregroundMuted,
                        mono: true,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
